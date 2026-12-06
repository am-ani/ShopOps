#!/bin/bash
cd "$(dirname "$0")/.."   # repo root
# Run ONCE per account (fresh lab credentials needed). Creates the Terraform state bucket + lock table
# and writes terraform/backend.hcl (git-ignored).
set -e
REGION=us-east-1
ACCOUNT=$(aws sts get-caller-identity --query Account --output text)
BUCKET="shopops-tfstate-$ACCOUNT"

aws s3api head-bucket --bucket "$BUCKET" 2>/dev/null || aws s3api create-bucket --bucket "$BUCKET" --region $REGION
aws s3api put-bucket-versioning --bucket "$BUCKET" --versioning-configuration Status=Enabled
aws dynamodb describe-table --table-name shopops-tflock --region $REGION >/dev/null 2>&1 || \
  aws dynamodb create-table --table-name shopops-tflock \
    --attribute-definitions AttributeName=LockID,AttributeType=S \
    --key-schema AttributeName=LockID,KeyType=HASH \
    --billing-mode PAY_PER_REQUEST --region $REGION

# Incident reports bucket (kept out of Terraform on purpose, see terraform/main.tf)
REPORTS="shopops-incident-reports-$ACCOUNT"
aws s3api head-bucket --bucket "$REPORTS" 2>/dev/null || aws s3api create-bucket --bucket "$REPORTS" --region $REGION
aws s3api put-public-access-block --bucket "$REPORTS" \
  --public-access-block-configuration BlockPublicAcls=true,IgnorePublicAcls=true,BlockPublicPolicy=true,RestrictPublicBuckets=true || true

cat > terraform/backend.hcl <<HCL
bucket         = "$BUCKET"
key            = "shopops/terraform.tfstate"
region         = "$REGION"
dynamodb_table = "shopops-tflock"
HCL
echo "Done. State bucket: $BUCKET"
