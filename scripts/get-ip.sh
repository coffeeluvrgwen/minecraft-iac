#!/bin/bash
# get-ip.sh — Prints the current public IP of the Minecraft server.
# Run this any time after deploy.sh if you need the IP again.

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TERRAFORM_DIR="$SCRIPT_DIR/../terraform"
REGION="${AWS_DEFAULT_REGION:-us-east-1}"

cd "$TERRAFORM_DIR"

CLUSTER=$(terraform output -raw ecs_cluster_name)
SERVICE=$(terraform output -raw ecs_service_name)

TASK_ARN=$(aws ecs list-tasks \
  --cluster "$CLUSTER" \
  --service-name "$SERVICE" \
  --region "$REGION" \
  --query "taskArns[0]" \
  --output text)

if [ "$TASK_ARN" == "None" ] || [ -z "$TASK_ARN" ]; then
  echo "No running task found. Is the service deployed?"
  exit 1
fi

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

echo "Minecraft server IP: $PUBLIC_IP"
echo ""
echo "nmap -sV -Pn -p T:25565 $PUBLIC_IP"
