#!/usr/bin/env bash
set -euo pipefail

if [ -z "${RDS_IDENTIFIER:-}" ]; then
  echo "Error: Falta configurar la variable RDS_IDENTIFIER."
  exit 1
fi

echo "Obteniendo endpoint y secreto de RDS para: $RDS_IDENTIFIER..."

# 1. Consultar dirección, puerto y ARN del secreto en una sola llamada (más rápido)
read -r RDS_HOST RDS_PORT SECRET_ARN < <(aws rds describe-db-instances \
  --db-instance-identifier "$RDS_IDENTIFIER" \
  --query 'DBInstances[0].[Endpoint.Address, Endpoint.Port, MasterUserSecret.SecretArn]' \
  --output text)

if [ -z "$RDS_HOST" ] || [ "$RDS_HOST" = "None" ] || [ -z "$RDS_PORT" ] || [ "$RDS_PORT" = "None" ]; then
  echo "Error: RDS todavía no tiene un endpoint disponible."
  exit 1
fi

if [ -z "$SECRET_ARN" ] || [ "$SECRET_ARN" = "None" ]; then
  echo "Error: RDS no tiene un secreto administrado disponible."
  exit 1
fi

# 2. Crear o actualizar ConfigMap de Catalog.
kubectl -n tero create configmap catalog-db-config \
  --from-literal=endpoint="$RDS_HOST:$RDS_PORT" \
  --dry-run=client -o yaml | kubectl apply -f -

# ConfigMap compartido para Orders y el Job de inicialización.
kubectl -n tero create configmap rds-db-config \
  --from-literal=host="$RDS_HOST" \
  --from-literal=port="$RDS_PORT" \
  --from-literal=endpoint="$RDS_HOST:$RDS_PORT" \
  --dry-run=client -o yaml | kubectl apply -f -

# 3. Extraer credenciales en directorio temporal seguro
umask 077
DIR_SECRETO=$(mktemp -d)
trap 'rm -rf "$DIR_SECRETO"' EXIT

aws secretsmanager get-secret-value \
  --secret-id "$SECRET_ARN" \
  --query SecretString \
  --output text > "$DIR_SECRETO/credenciales.json"

jq -erj '.username | select(type == "string" and length > 0)' \
  "$DIR_SECRETO/credenciales.json" > "$DIR_SECRETO/username"

jq -erj '.password | select(type == "string" and length > 0)' \
  "$DIR_SECRETO/credenciales.json" > "$DIR_SECRETO/password"

# 4. Crear o actualizar Secret en Kubernetes
kubectl -n tero create secret generic rds-db-secret \
  --from-file=username="$DIR_SECRETO/username" \
  --from-file=password="$DIR_SECRETO/password" \
  --dry-run=client -o yaml | kubectl apply -f -

echo "ConfigMap y Secret de Catalog configurados correctamente."