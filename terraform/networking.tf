# ------------------------------------------------------------------
# Use the default VPC and its subnets so we don't need to build
# custom networking from scratch.
# ------------------------------------------------------------------
data "aws_vpc" "default" {
  default = true
}

data "aws_subnets" "default" {
  filter {
    name   = "vpc-id"
    values = [data.aws_vpc.default.id]
  }
}

# ------------------------------------------------------------------
# Security group for the Minecraft ECS task
# Inbound:  port 25565 (Minecraft Java Edition) from anywhere
# Outbound: all traffic (needed to pull Docker image, reach EFS)
# ------------------------------------------------------------------
resource "aws_security_group" "minecraft" {
  name        = "minecraft-ecs-sg"
  description = "Allow Minecraft Java Edition traffic"
  vpc_id      = data.aws_vpc.default.id

  ingress {
    description = "Minecraft Java Edition"
    from_port   = 25565
    to_port     = 25565
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    description = "Allow all outbound traffic"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "minecraft-ecs-sg"
  }
}

# ------------------------------------------------------------------
# Security group for EFS mount targets
# Only allows NFS (port 2049) from the Minecraft task SG.
# ------------------------------------------------------------------
resource "aws_security_group" "efs" {
  name        = "minecraft-efs-sg"
  description = "Allow NFS traffic from Minecraft ECS task"
  vpc_id      = data.aws_vpc.default.id

  ingress {
    description     = "NFS from Minecraft task"
    from_port       = 2049
    to_port         = 2049
    protocol        = "tcp"
    security_groups = [aws_security_group.minecraft.id]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "minecraft-efs-sg"
  }
}
