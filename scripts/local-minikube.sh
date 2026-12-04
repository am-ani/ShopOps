#!/bin/bash
cd "$(dirname "$0")/.."   # always run from the shopops/ folder
# FREE rehearsal on your PC before spending lab credit.
set -e
minikube start --cpus=4 --memory=6g
kubectl create namespace retail --dry-run=client -o yaml | kubectl apply -f -
curl -L -o k8s/retail-store.yaml \
  https://github.com/aws-containers/retail-store-sample-app/releases/latest/download/kubernetes.yaml
kubectl apply -n retail -f k8s/retail-store.yaml
kubectl get pods -n retail -w
# then: minikube service ui -n retail
