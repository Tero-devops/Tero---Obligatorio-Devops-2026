#!/usr/bin/env bash
set -euo pipefail

# 1. Validar dependencias del Job.
echo "Validating database initialization dependencies..."

kubectl get namespace tero
kubectl get configmap rds-db-config -n tero
kubectl get secret rds-db-secret -n tero

# Validar que el ConfigMap contiene el host de RDS.
RDS_HOST=$(kubectl get configmap rds-db-config \
    -n tero \
    -o jsonpath='{.data.host}')

if [ -z "$RDS_HOST" ]; then
    echo "ERROR: Missing host in rds-db-config"
    exit 1
fi

# Validar las claves del Secret sin mostrar sus valores.
for key in username password; do
    if [ -z "$(kubectl get secret rds-db-secret \
        -n tero \
        -o "jsonpath={.data.$key}")" ]; then
        echo "ERROR: Missing $key in rds-db-secret"
        exit 1
    fi
done

echo "Database initialization dependencies validated."

# 2. Crear ConfigMap con el script SQL.
kubectl create configmap init-db-script -n tero \
    --from-file=init-db.sql=./init-db.sql \
    --dry-run=client -o yaml | kubectl apply -f -

# 3. Eliminar el Job de un despliegue anterior.
kubectl delete job init-rds-db -n tero --ignore-not-found=true --wait=true

# 4. Ejecutar el Job de inicialización.
kubectl apply -f k8s/00-init-db-job.yaml

# Esperar la finalización del Job.
if ! kubectl wait -n tero --for=condition=complete \
    job/init-rds-db \
    --timeout=660s; then
    echo "ERROR: Database initialization failed"

    kubectl describe job init-rds-db -n tero || true
    kubectl describe pods -n tero -l job-name=init-rds-db || true
    kubectl logs -n tero -l job-name=init-rds-db \
        --all-containers=true --tail=-1 || true

    echo "===== Pod logs ====="
    kubectl logs -n tero \
        -l job-name=init-rds-db \
        --all-containers=true --tail=-1 || true

    echo "===== Kubernetes events ====="
    kubectl get events -n tero \
        --sort-by=.lastTimestamp || true

    exit 1
fi

# Mostrar resultado de la inicialización.
kubectl logs job/init-rds-db -n tero || true

echo "Database initialization completed successfully."