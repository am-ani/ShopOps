# ShopOps runbook (1 session = max 4 h)
Run all commands from the **repo root**, scripts in **Git Bash**
(from PowerShell: `& "C:\Program Files\Git\bin\bash.exe" scripts/NAME.sh`).

## Every session start
1. Canvas -> Launch AWS Academy Learner Lab -> Start Lab (green dot).
2. AWS Details -> AWS CLI -> Show -> paste the values into `%USERPROFILE%\.aws\credentials` (they change every session).
3. `aws sts get-caller-identity` must work.

## Session 1 - Terraform foundation (Steps 1-2), about 1 h
```
aws iam get-role --role-name LabRole
aws eks describe-cluster-versions --region us-east-1 --query "clusterVersions[?status=='STANDARD_SUPPORT'].[clusterVersion,endOfStandardSupportDate]" --output table
bash scripts/create-budget.sh you@example.com          # may be denied: fine
bash scripts/bootstrap-state.sh                        # only the first time
cd terraform
copy example.tfvars terraform.tfvars                   # edit my_ip_cidr and eks_version (newest STANDARD_SUPPORT)
terraform init -backend-config=backend.hcl
terraform plan                                         # check: 2 t3.medium, 1 t3.small, no NAT gateway
terraform apply
cd ..
aws eks update-kubeconfig --name eks-shopops --region us-east-1
kubectl get nodes
bash scripts/cleanup.sh
```

## Session 2 - app + Jenkins (Steps 3-4)
`terraform apply`, then `bash scripts/deploy-app.sh`; open the ui LoadBalancer URL, add an item to the cart, check `shopops-carts` in DynamoDB.
Jenkins (needs about 5 min after creation):
1. `bash scripts/jenkins-kubeconfig.sh` (creates ~/jenkins-kubeconfig.yaml, never commit it).
2. Open `terraform output jenkins_url`. Admin password: AWS console -> EC2 -> shopops-jenkins -> Connect -> **Session Manager**,
   then `sudo cat /var/lib/jenkins/secrets/initialAdminPassword` (browser SSH does not work: port 22 is limited to your IP).
3. Install suggested plugins, create an admin user.
4. Manage Jenkins -> Credentials -> Global -> Add -> Kind "Secret file", file = ~/jenkins-kubeconfig.yaml, ID = `kubeconfig-eks`.
5. New Item -> Pipeline `shopops-ui` -> Pipeline script from SCM -> Git -> your fork URL, branch `*/main`, Script Path `Jenkinsfile` -> Build Now.
Webhook: GitHub -> Settings -> Webhooks -> `http://<jenkins-ip>:8080/github-webhook/` (8080 is open to your IP only; use "Poll SCM" if GitHub cannot reach it).

## Session 3 - monitoring + serverless (Steps 5-6)
```
helm repo add prometheus-community https://prometheus-community.github.io/helm-charts
helm repo update
helm install monitoring prometheus-community/kube-prometheus-stack -n monitoring -f k8s/prometheus-values.yaml
kubectl apply -f k8s/prometheus-rule.yaml
kubectl apply -f k8s/crashloop-test.yaml
aws cloudwatch set-alarm-state --alarm-name shopops-node-cpu-high --state-value ALARM --state-reason "test"
```
Check `shopops-incidents` (DynamoDB) and the S3 bucket (`terraform output reports_bucket`).

## Session 4 - HPA, rollback, demo (Step 7)
Load: `kubectl run load --rm -it --image=busybox -n retail -- sh -c "while true; do wget -q -O- http://ui; done"`
Rollback: `kubectl rollout undo deployment/ui -n retail`

## Every session end (never skip)
`bash scripts/cleanup.sh`, then read the leftover check, then look at the AWS console and the credit in the lab panel.
