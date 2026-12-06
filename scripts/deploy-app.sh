#!/bin/bash
cd "$(dirname "$0")/.."   # always run from the shopops/ folder
# Deploys the 5 microservices on EKS + connects the cart service to the real DynamoDB table.
set -e
aws eks update-kubeconfig --name eks-shopops --region us-east-1
kubectl apply -f k8s/namespace.yaml
kubectl apply -f k8s/gp3-storageclass.yaml

# Official all-in-one manifest (generated from src/app/chart in your fork)
curl -L -o k8s/retail-store.yaml \
  https://github.com/aws-containers/retail-store-sample-app/releases/latest/download/kubernetes.yaml
kubectl apply -n retail -f k8s/retail-store.yaml
kubectl wait --for=condition=available deployment --all -n retail --timeout=300s || true

# Cart -> real DynamoDB. The manifest points "carts" to a local test DynamoDB with fake keys:
# switch the provider/table, and remove the fake endpoint and keys (null = delete the key).
kubectl get configmap carts -n retail >/dev/null || { echo "ConfigMap carts not found: run kubectl get cm,deploy -n retail"; exit 1; }
kubectl patch configmap carts -n retail --type merge -p '{"data":{
  "RETAIL_CART_PERSISTENCE_PROVIDER":"dynamodb",
  "RETAIL_CART_PERSISTENCE_DYNAMODB_TABLE_NAME":"shopops-carts",
  "RETAIL_CART_PERSISTENCE_DYNAMODB_CREATE_TABLE":"false",
  "AWS_REGION":"us-east-1",
  "RETAIL_CART_PERSISTENCE_DYNAMODB_ENDPOINT":null,
  "AWS_ACCESS_KEY_ID":null,
  "AWS_SECRET_ACCESS_KEY":null}}'
kubectl rollout restart deployment/carts -n retail
kubectl scale deployment carts-dynamodb -n retail --replicas=0
# Public access for the UI (may already be a LoadBalancer)
kubectl patch svc ui -n retail -p '{"spec":{"type":"LoadBalancer"}}'

# HPA needs metrics-server + CPU requests on ui
kubectl apply -f https://github.com/kubernetes-sigs/metrics-server/releases/latest/download/components.yaml
kubectl set resources deployment/ui -n retail --requests=cpu=100m,memory=128Mi
kubectl apply -f k8s/hpa-ui.yaml

kubectl get pods -n retail
kubectl get svc ui -n retail
