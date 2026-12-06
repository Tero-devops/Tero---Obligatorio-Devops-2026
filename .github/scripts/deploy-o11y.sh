#!/usr/bin/env bash
set -euo pipefail

# Etapa 1 de observabilidad para Tero: despliega únicamente Grafana en el
# namespace observability y enlaza su TargetGroupBinding al ALB.
#
# Contraseña de admin de Grafana:
#   - GRAFANA_ADMIN_PASSWORD definida -> se usa (y se actualiza el Secret)
#   - no definida y el Secret ya existe -> se conserva
#   - no definida y no existe -> se genera una aleatoria

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(cd "$SCRIPT_DIR/../.." && pwd)"
INFRA_DIR="$ROOT_DIR/infra"
AWS_REGION="${AWS_REGION:-us-east-1}"
CLUSTER_NAME="${CLUSTER_NAME:-tero-eks}"
NS="observability"

tf_out() {
  terraform -chdir="$INFRA_DIR" output -raw "$1" 2>/dev/null || true
}

API_URL="${API_URL:-$(tf_out grafana_base_url)}"
[[ -n "$API_URL" ]] || API_URL="$(tf_out api_url)"
GRAFANA_TG="${GRAFANA_TG_ARN:-$(tf_out grafana_tg_arn)}"
JAEGER_TG="${JAEGER_TG_ARN:-$(tf_out jaeger_tg_arn)}"

# Fallback a la URL del Ingress si no viene por env ni por output de Terraform
if [[ -z "$API_URL" ]]; then
  INGRESS_HOST="$(kubectl get ingress -A -o jsonpath='{.items[0].status.loadBalancer.ingress[0].hostname}' 2>/dev/null || true)"
  if [[ -n "$INGRESS_HOST" ]]; then
    API_URL="http://${INGRESS_HOST}"
  fi
fi

for var_name in API_URL GRAFANA_TG; do
  if [[ -z "${!var_name}" ]]; then
    echo "ERROR: Falta definir $var_name (pasala por entorno o exponela en infra/outputs.tf)." >&2
    exit 1
  fi
done

if ! kubectl cluster-info >/dev/null 2>&1; then
  aws eks update-kubeconfig --region "$AWS_REGION" --name "$CLUSTER_NAME" >/dev/null
fi

kubectl create namespace "$NS" --dry-run=client -o yaml | kubectl apply -f - >/dev/null

if [[ -n "${GRAFANA_ADMIN_PASSWORD:-}" ]]; then
  kubectl -n "$NS" create secret generic grafana-admin \
    --from-literal=password="$GRAFANA_ADMIN_PASSWORD" --dry-run=client -o yaml | kubectl apply -f -
elif ! kubectl -n "$NS" get secret grafana-admin >/dev/null 2>&1; then
  kubectl -n "$NS" create secret generic grafana-admin \
    --from-literal=password="$(openssl rand -base64 18 | tr -d '/+=')"
  echo "Contraseña de Grafana generada (ver comando al final)."
fi

kubectl kustomize "$ROOT_DIR/k8s/o11y" \
  | sed -e "s|__GRAFANA_TG_ARN__|${GRAFANA_TG}|g" \
        -e "s|__API_URL__|${API_URL}|g" \
        -e "s|__JAEGER_TG_ARN__|${JAEGER_TG:-unused-jaeger-tg}|g" \
  | kubectl apply -f -

kubectl -n "$NS" rollout restart deploy/grafana >/dev/null
kubectl -n "$NS" rollout status deploy/grafana --timeout=3m

echo
echo "Grafana: ${API_URL}/grafana/   (usuario: admin)"
echo "  contraseña: kubectl -n $NS get secret grafana-admin -o jsonpath='{.data.password}' | base64 -d; echo"