#!/bin/bash
cd "$(dirname "$0")/.."   # repo root
# Mandatory FinOps protocol before closing each Learner Lab session (4h).
# Everything is destroyed (EKS, nodes, Jenkins, VPC, ECR, DynamoDB, S3): the next session rebuilds it.
set +e
aws eks update-kubeconfig --name eks-shopops --region us-east-1 >/dev/null 2>&1

kubectl delete svc --all -n retail          # releases the load balancers
helm uninstall monitoring -n monitoring     # releases the Grafana load balancer
kubectl delete pvc --all -n monitoring      # releases the EBS volumes
sleep 60                                    # let AWS delete the load balancers before the VPC

cd terraform/ && terraform destroy -auto-approve
cd ..

echo "---- LEFTOVER CHECK: every list below must be empty ----"
aws eks list-clusters --region us-east-1 --query "clusters"
aws ec2 describe-instances --region us-east-1 --filters Name=instance-state-name,Values=running,pending,stopped --query "Reservations[].Instances[].InstanceId"
aws elbv2 describe-load-balancers --region us-east-1 --query "LoadBalancers[].LoadBalancerName"
aws elb describe-load-balancers --region us-east-1 --query "LoadBalancerDescriptions[].LoadBalancerName"
aws ec2 describe-volumes --region us-east-1 --query "Volumes[].VolumeId"
aws ec2 describe-addresses --region us-east-1 --query "Addresses[].PublicIp"
aws ec2 describe-nat-gateways --region us-east-1 --filter Name=state,Values=available,pending --query "NatGateways[].NatGatewayId"
