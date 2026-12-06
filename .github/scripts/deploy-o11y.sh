


#!/usr/bin/env bash
set -euo pipefail

# Grafana comparte el ALB de Tero mediante IngressGroup.
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(cd "$SCRIPT_DIR/../.." && pwd)"
AWS_REGION="${AWS_REGION:-us-east-1}"
CLUSTER_NAME="${CLUSTER_NAME:-tero-eks}"
NS="observability"

aws eks update-kubeconfig --region "$AWS_REGION" --name "$CLUSTER_NAME" >/dev/null

# El pipeline de aplicación ya espera que el ALB esté disponible.
INGRESS_HOST="$(kubectl get ingress ui-ingress -n tero \
  -o jsonpath='{.status.loadBalancer.ingress[0].hostname}')"
if [[ -z "$INGRESS_HOST" ]]; then
  echo "ERROR: ui-ingress todavía no tiene hostname." >&2
  exit 1
fi
API_URL="http://${INGRESS_HOST}"

# Aplicar también la etiqueta de inyección del readiness gate.
kubectl apply -f "$ROOT_DIR/k8s/o11y/namespace.yaml"

if [[ -n "${GRAFANA_ADMIN_PASSWORD:-}" ]]; then
  kubectl -n "$NS" create secret generic grafana-admin \
    --from-literal=password="$GRAFANA_ADMIN_PASSWORD" --dry-run=client -o yaml | kubectl apply -f -
elif ! kubectl -n "$NS" get secret grafana-admin >/dev/null 2>&1; then
  kubectl -n "$NS" create secret generic grafana-admin \
    --from-literal=password="$(openssl rand -base64 18 | tr -d '/+=')"
  echo "Contraseña de Grafana generada y almacenada en grafana-admin."
fi

# Solo reiniciar si ya existía un Deployment (para recargar ConfigMaps).
EXISTING_DEPLOYMENT="$(kubectl -n "$NS" get deployment grafana --ignore-not-found -o name)"

kubectl kustomize "$ROOT_DIR/k8s/o11y" \
  | sed -e "s|__API_URL__|${API_URL}|g" \
  | kubectl apply -f -

if [[ -n "$EXISTING_DEPLOYMENT" ]]; then
  kubectl -n "$NS" rollout restart deployment/grafana
fi

kubectl -n "$NS" rollout status deployment/grafana --timeout=300s

# Comprobar el ALB compartido y la respuesta real de Grafana, no solo el Pod.
for attempt in $(seq 1 30); do
  GRAFANA_HOST="$(kubectl -n "$NS" get ingress grafana-ingress \
    -o jsonpath='{.status.loadBalancer.ingress[0].hostname}')"
  if [[ "$GRAFANA_HOST" == "$INGRESS_HOST" ]] && \
    curl --fail --silent --max-time 10 "${API_URL}/grafana/api/health" \
      | python3 -c 'import json,sys; sys.exit(0 if json.load(sys.stdin).get("database") == "ok" else 1)' 2>/dev/null; then
    echo "Grafana saludable: ${API_URL}/grafana/"
    exit 0
  fi
  echo "Esperando ruta de Grafana ($attempt/30)..."
  sleep 10
done

kubectl -n "$NS" describe ingress grafana-ingress
kubectl -n "$NS" get pods,service,targetgroupbindings
echo "ERROR: Grafana no está saludable a través del ALB." >&2
exit 1