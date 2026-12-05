#!/usr/bin/env bash
set -euo pipefail

RDS_HOST=$(aws rds describe-db-instances \
  --db-instance-identifier "$RDS_IDENTIFIER" \
  --query 'DBInstances[0].Endpoint.Address' \
  --output text)

RDS_PORT=$(aws rds describe-db-instances \
  --db-instance-identifier "$RDS_IDENTIFIER" \
  --query 'DBInstances[0].Endpoint.Port' \
  --output text)

if [ -z "$RDS_HOST" ] || [ "$RDS_HOST" = "None" ] || \
   [ -z "$RDS_PORT" ] || [ "$RDS_PORT" = "None" ]; then
  echo "RDS todavía no tiene un endpoint disponible."
  exit 1
fi

kubectl -n tero create configmap admin-db-config \
  --from-literal=host="$RDS_HOST" \
  --from-literal=port="$RDS_PORT" \
  --dry-run=client -o yaml | kubectl apply -f -

kubectl -n tero create secret generic admin-auth-secret \
  --from-literal=username="$ADMIN_USERNAME" \
  --from-literal=password="$ADMIN_PASSWORD" \
  --from-literal=jwt_secret="$ADMIN_JWT_SECRET" \
  --dry-run=client -o yaml | kubectl apply -f -