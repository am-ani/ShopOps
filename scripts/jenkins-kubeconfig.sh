#!/bin/bash
cd "$(dirname "$0")/.."   # repo root
# Run from YOUR PC (you are cluster admin there). Creates a namespace-limited service account for Jenkins
# and writes its kubeconfig to ~/jenkins-kubeconfig.yaml (OUTSIDE the repo: it contains a secret token,
# never commit it). You upload that file once to Jenkins as a "Secret file" credential.
set -e
aws eks update-kubeconfig --name eks-shopops --region us-east-1 >/dev/null

kubectl create serviceaccount jenkins-deployer -n retail --dry-run=client -o yaml | kubectl apply -f -
kubectl create rolebinding jenkins-deployer-edit -n retail --clusterrole=edit \
  --serviceaccount=retail:jenkins-deployer --dry-run=client -o yaml | kubectl apply -f -
kubectl apply -f - <<'YAML'
apiVersion: v1
kind: Secret
metadata:
  name: jenkins-deployer-token
  namespace: retail
  annotations:
    kubernetes.io/service-account.name: jenkins-deployer
type: kubernetes.io/service-account-token
YAML
sleep 5

TOKEN=$(kubectl get secret jenkins-deployer-token -n retail -o jsonpath='{.data.token}' | base64 -d)
SERVER=$(aws eks describe-cluster --name eks-shopops --region us-east-1 --query cluster.endpoint --output text)
CA=$(aws eks describe-cluster --name eks-shopops --region us-east-1 --query cluster.certificateAuthority.data --output text)

cat > "$HOME/jenkins-kubeconfig.yaml" <<KCFG
apiVersion: v1
kind: Config
clusters:
- name: eks-shopops
  cluster:
    server: $SERVER
    certificate-authority-data: $CA
users:
- name: jenkins-deployer
  user:
    token: $TOKEN
contexts:
- name: jenkins
  context:
    cluster: eks-shopops
    user: jenkins-deployer
    namespace: retail
current-context: jenkins
KCFG
echo "Written: $HOME/jenkins-kubeconfig.yaml"
KUBECONFIG="$HOME/jenkins-kubeconfig.yaml" kubectl auth can-i patch deployment/ui -n retail
