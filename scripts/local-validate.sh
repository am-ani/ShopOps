#!/bin/bash
cd "$(dirname "$0")/.."   # repo root
# Free check, no AWS account needed.
set -e
cd terraform
terraform init -backend=false -input=false
terraform fmt -recursive
terraform validate
