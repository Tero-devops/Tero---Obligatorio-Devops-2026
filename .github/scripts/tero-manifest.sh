#!/usr/bin/env bash
set -euo pipefail

# UI
sed "s|image: .*|image: $UI_IMAGE|" \
    k8s/01-deployment.yaml | kubectl apply -f -

kubectl apply -f k8s/02-service.yaml -f k8s/03-ingress.yaml

# Catalog
sed "s|image: .*|image: $CATALOG_IMAGE|" \
    k8s/04-catalog.yaml | kubectl apply -f -

# Redis
kubectl apply -f k8s/05-redis.yaml
kubectl rollout status deployment/redis -n tero --timeout=300s

# Orders
sed "s|image: .*|image: $ORDERS_IMAGE|" \
    k8s/08-orders.yaml | kubectl apply -f -

kubectl rollout status deployment/orders \
    -n tero --timeout=300s

# Checkout
sed "s|image: .*|image: $CHECKOUT_IMAGE|" \
    k8s/06-checkout.yaml | kubectl apply -f -

# Cart
sed "s|image: .*|image: $CART_IMAGE|" \
    k8s/07-cart.yaml | kubectl apply -f -

# Admin
sed "s|image: .*|image: $ADMIN_IMAGE|" \
    k8s/09-admin.yaml | kubectl apply -f -

kubectl rollout restart deployment/catalog -n tero
kubectl rollout restart deployment/cart -n tero

# Verificamos los despliegues.
kubectl rollout status deployment/ui -n tero --timeout=300s
kubectl rollout restart deployment/catalog -n tero
kubectl rollout restart deployment/cart -n tero
kubectl rollout restart deployment/orders -n tero
kubectl rollout restart deployment/admin -n tero