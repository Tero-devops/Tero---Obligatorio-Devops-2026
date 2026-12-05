#!/usr/bin/env bash
set -euo pipefail

# Crear ConfigMap con el script SQL.
kubectl create configmap init-db-script -n tero \
    --from-file=init-db.sql=./init-db.sql \
    --dry-run=client -o yaml | kubectl apply -f -

# Eliminar el Job de un despliegue anterior.
kubectl delete job init-rds-db -n tero --ignore-not-found=true --wait=true

# Ejecutar el Job de inicialización.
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

    exit 1
fi

# Mostrar resultado de la inicialización.
kubectl logs job/init-rds-db -n tero || true
