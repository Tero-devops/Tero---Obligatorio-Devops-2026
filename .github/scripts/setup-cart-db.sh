#!/usr/bin/env bash
set -euo pipefail

if [ -z "${RDS_IDENTIFIER:-}" ]; then
  echo "Error: Falta configurar la variable RDS_IDENTIFIER."
  exit 1
fi

echo "Obteniendo endpoint de RDS para Cart ($RDS_IDENTIFIER)..."

RDS_HOST=$(aws rds describe-db-instances \
  --db-instance-identifier "$RDS_IDENTIFIER" \
  --query 'DBInstances[0].Endpoint.Address' \
  --output text)

if [ -z "$RDS_HOST" ] || [ "$RDS_HOST" = "None" ]; then
  echo "Error: No se encontró el endpoint de RDS para Cart."
  exit 1
fi

kubectl -n tero create configmap cart-db-config \
  --from-literal=host="$RDS_HOST" \
  --dry-run=client -o yaml | kubectl apply -f -

echo "ConfigMap de Cart configurado correctamente."