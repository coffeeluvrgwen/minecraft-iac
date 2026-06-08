#!/bin/bash
# deploy.sh — Provisions all AWS infrastructure and starts the
# Minecraft server. Run this after setting your AWS credentials.

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TERRAFORM_DIR="$SCRIPT_DIR/../terraform"
REGION="${AWS_DEFAULT_REGION:-us-east-1}"

# ------------------------------------------------------------------
# Step 1: Terraform init + apply
# ------------------------------------------------------------------
echo "==> Initializing Terraform..."
cd "$TERRAFORM_DIR"
terraform init

echo ""
echo "==> Provisioning AWS infrastructure..."
terraform apply -auto-approve

CLUSTER=$(terraform output -raw ecs_cluster_name)
SERVICE=$(terraform output -raw ecs_service_name)

# ------------------------------------------------------------------
# Step 2: Wait for the ECS task to reach RUNNING state
# ------------------------------------------------------------------
echo ""
echo "==> Waiting for ECS task to reach RUNNING state (up to 3 minutes)..."

for i in $(seq 1 18); do
  TASK_ARN=$(aws ecs list-tasks \
    --cluster "$CLUSTER" \
    --service-name "$SERVICE" \
    --region "$REGION" \
    --query "taskArns[0]" \
    --output text 2>/dev/null)

  if [ "$TASK_ARN" != "None" ] && [ -n "$TASK_ARN" ]; then
    STATUS=$(aws ecs describe-tasks \
      --cluster "$CLUSTER" \
      --tasks "$TASK_ARN" \
      --region "$REGION" \
      --query "tasks[0].lastStatus" \
      --output text 2>/dev/null)

    echo "    Task status: $STATUS"

    if [ "$STATUS" == "RUNNING" ]; then
      break
    fi
  fi

  sleep 10
done

# ------------------------------------------------------------------
# Step 3: Retrieve the public IP from the task's network interface
# ------------------------------------------------------------------
echo ""
echo "==> Retrieving server public IP..."

TASK_ARN=$(aws ecs list-tasks \
  --cluster "$CLUSTER" \
  --service-name "$SERVICE" \
  --region "$REGION" \
  --query "taskArns[0]" \
  --output text)

ENI=$(aws ecs describe-tasks \
  --cluster "$CLUSTER" \
  --tasks "$TASK_ARN" \
  --region "$REGION" \
  --query "tasks[0].attachments[0].details[?name=='networkInterfaceId'].value" \
  --output text)

PUBLIC_IP=$(aws ec2 describe-network-interfaces \
  --network-interface-ids "$ENI" \
  --region "$REGION" \
  --query "NetworkInterfaces[0].Association.PublicIp" \
  --output text)

# ------------------------------------------------------------------
# Done
# ------------------------------------------------------------------
echo ""
echo "=================================================="
echo "  Minecraft server is starting up!"
echo "  Public IP: $PUBLIC_IP"
echo "=================================================="
echo ""
echo "The Minecraft server takes ~60 seconds to fully boot."
echo "Once ready, verify with:"
echo ""
echo "  nmap -sV -Pn -p T:25565 $PUBLIC_IP"
echo ""
