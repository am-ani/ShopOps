# terraform/main.tf - AWS foundation adapted for Learner Lab (LabRole, no NAT gateway)
# ECR, DynamoDB (carts + incidents), EKS cluster + nodes with LabRole.
# Other files of this folder: versions.tf, variables.tf, network.tf, jenkins.tf, observability.tf, outputs.tf

data "aws_caller_identity" "me" {}
data "aws_availability_zones" "az" { state = "available" }
data "aws_iam_role" "lab_role" { name = "LabRole" }

locals {
  name     = "shopops"
  services = ["ui", "catalog", "cart", "orders", "checkout"]
  # Created by scripts/bootstrap-state.sh (CLI), NOT by Terraform: the Learner Lab security policy
  # denies s3:GetBucketObjectLockConfiguration, which the aws_s3_bucket resource calls.
  reports_bucket = "shopops-incident-reports-${data.aws_caller_identity.me.account_id}"
}

resource "aws_ecr_repository" "svc" {
  for_each     = toset(local.services)
  name         = "retail-${each.key}"
  force_delete = true
  image_scanning_configuration { scan_on_push = true }
}

# Cart table (schema expected by the retail-store cart service)
resource "aws_dynamodb_table" "carts" {
  name         = "shopops-carts"
  billing_mode = "PAY_PER_REQUEST"
  hash_key     = "id"

  attribute {
    name = "id"
    type = "S"
  }
  attribute {
    name = "customerId"
    type = "S"
  }
  global_secondary_index {
    name            = "idx_global_customerId"
    hash_key        = "customerId"
    projection_type = "ALL"
  }
}

resource "aws_dynamodb_table" "incidents" {
  name         = "shopops-incidents"
  billing_mode = "PAY_PER_REQUEST"
  hash_key     = "id"

  attribute {
    name = "id"
    type = "S"
  }
}

# ---------- EKS ----------
resource "aws_eks_cluster" "shopops" {
  name     = "eks-${local.name}"
  role_arn = data.aws_iam_role.lab_role.arn
  version  = var.eks_version

  vpc_config {
    subnet_ids              = aws_subnet.public[*].id
    endpoint_public_access  = true
    endpoint_private_access = false
  }

  access_config {
    authentication_mode                         = "API_AND_CONFIG_MAP"
    bootstrap_cluster_creator_admin_permissions = true
  }
}

# Pods have no IRSA in Learner Lab: they reach the node role (LabRole) through the
# instance metadata service, which needs hop limit 2 to be reachable from a pod.
resource "aws_launch_template" "nodes" {
  name_prefix = "${local.name}-nodes-"
  metadata_options {
    http_endpoint               = "enabled"
    http_tokens                 = "required"
    http_put_response_hop_limit = 2
  }
}

resource "aws_eks_node_group" "workers" {
  cluster_name    = aws_eks_cluster.shopops.name
  node_group_name = "${local.name}-workers"
  node_role_arn   = data.aws_iam_role.lab_role.arn
  subnet_ids      = aws_subnet.public[*].id
  instance_types  = ["t3.medium"]

  launch_template {
    id      = aws_launch_template.nodes.id
    version = aws_launch_template.nodes.latest_version
  }

  scaling_config {
    desired_size = 2
    max_size     = 3
    min_size     = 1
  }
}

resource "aws_eks_addon" "ebs_csi" {
  cluster_name = aws_eks_cluster.shopops.name
  addon_name   = "aws-ebs-csi-driver"
  depends_on   = [aws_eks_node_group.workers]
}

