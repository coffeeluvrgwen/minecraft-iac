terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

provider "aws" {
  region = var.aws_region
}

# ------------------------------------------------------------------
# ECS Cluster
# ------------------------------------------------------------------
resource "aws_ecs_cluster" "minecraft" {
  name = "minecraft-cluster"
}

# ------------------------------------------------------------------
# CloudWatch log group (so we can see server logs)
# ------------------------------------------------------------------
resource "aws_cloudwatch_log_group" "minecraft" {
  name              = "/ecs/minecraft"
  retention_in_days = 7
}

# ------------------------------------------------------------------
# ECS Task Definition
# Uses the official itzg/minecraft-server Docker image.
# /data is mounted to EFS so world data persists across restarts.
# stopTimeout gives Minecraft 2 minutes to save and shut down
# gracefully, fixing the improper shutdown issue from the manual setup.
# ------------------------------------------------------------------
resource "aws_ecs_task_definition" "minecraft" {
  family                   = "minecraft"
  network_mode             = "awsvpc"
  requires_compatibilities = ["FARGATE"]
  cpu                      = "1024"  # 1 vCPU
  memory                   = "2048"  # 2 GB RAM
  execution_role_arn       = data.aws_iam_role.lab_role.arn
  task_role_arn            = data.aws_iam_role.lab_role.arn

  container_definitions = jsonencode([
    {
      name      = "minecraft"
      image     = "itzg/minecraft-server:latest"
      essential = true

      # stopTimeout: how long ECS waits for the container to stop
      # gracefully before force-killing it. The itzg image sends
      # the Minecraft "stop" command on SIGTERM, which saves the
      # world. 120 seconds is enough for large worlds to save.
      stopTimeout = 120

    environment = [
    { name = "EULA",                      value = "TRUE" },
    { name = "VERSION",                   value = var.minecraft_version },
    { name = "MEMORY",                    value = "1536M" },
    { name = "MAX_PLAYERS",               value = var.max_players },
    { name = "DIFFICULTY",                value = var.difficulty },
    { name = "MODE",                      value = "survival" },
    { name = "MOTD",                      value = var.motd },
    { name = "PAUSE_WHEN_EMPTY_SECONDS",  value = "-1" }
    ]

      portMappings = [
        {
          containerPort = 25565
          hostPort      = 25565
          protocol      = "tcp"
        }
      ]

      # Mount EFS at /data — this is where Minecraft stores world
      # data, server.properties, plugins, etc.
      mountPoints = [
        {
          sourceVolume  = "minecraft-data"
          containerPath = "/data"
          readOnly      = false
        }
      ]

      logConfiguration = {
        logDriver = "awslogs"
        options = {
          "awslogs-group"         = aws_cloudwatch_log_group.minecraft.name
          "awslogs-region"        = var.aws_region
          "awslogs-stream-prefix" = "ecs"
        }
      }
    }
  ])

  volume {
    name = "minecraft-data"

    efs_volume_configuration {
      file_system_id     = aws_efs_file_system.minecraft_data.id
      transit_encryption = "ENABLED"

      authorization_config {
        access_point_id = aws_efs_access_point.minecraft_data.id
        iam             = "ENABLED"
      }
    }
  }
}

# ------------------------------------------------------------------
# ECS Service
# desired_count = 1 means ECS will always keep exactly one task
# running, automatically restarting it if it stops or the
# underlying infrastructure reboots. This replaces systemd from
# the manual setup.
# ------------------------------------------------------------------
resource "aws_ecs_service" "minecraft" {
  name            = "minecraft-service"
  cluster         = aws_ecs_cluster.minecraft.id
  task_definition = aws_ecs_task_definition.minecraft.arn
  desired_count   = 1
  launch_type     = "FARGATE"

  network_configuration {
    subnets          = data.aws_subnets.default.ids
    security_groups  = [aws_security_group.minecraft.id]
    assign_public_ip = true
  }

  force_new_deployment = true

  depends_on = [aws_efs_mount_target.minecraft_data]
}
