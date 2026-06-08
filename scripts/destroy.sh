#!/bin/bash
# destroy.sh - Destroy the infrastructure using Terraform
# Your Minecraft world data on EFS will also be deleted.

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TERRAFORM_DIR ="$SCRIPT_DIR/../terraform"

echo "WARNING: This will destroy all infrastructure including your"
echo "Minecraft world data stored on EFS."
echo ""
read -p "Are you sure you want to proceed? (yes/no): " CONFIRM

if [[ "$CONFIRM" != "yes" ]]; then
    echo "Aborting destruction."
    exit 0
fi

echo ""
echo "==> Destroying infrastructure with Terraform..."
cd "$TERRAFORM_DIR"
terraform destroy -auto-approve

echo ""
echo "All resources have been destroyed."