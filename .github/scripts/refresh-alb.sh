#!/usr/bin/env bash
set -euo pipefail

kubectl -n kube-system create secret generic aws-lab-credentials \
    --from-literal=AWS_ACCESS_KEY_ID="$AWS_ACCESS_KEY_ID" \
    --from-literal=AWS_SECRET_ACCESS_KEY="$AWS_SECRET_ACCESS_KEY" \
    --from-literal=AWS_SESSION_TOKEN="$AWS_SESSION_TOKEN" \
    --dry-run=client -o yaml | kubectl apply -f -

kubectl -n kube-system rollout restart deployment/aws-load-balancer-controller

kubectl -n kube-system rollout status deployment/aws-load-balancer-controller --timeout=300s
