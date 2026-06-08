# ------------------------------------------------------------------
# EFS File System
# Stores Minecraft world data, server.properties, and other
# persistent files. Data survives container restarts and
# redeployments because it lives outside the container.
# ------------------------------------------------------------------
resource "aws_efs_file_system" "minecraft_data" {
  creation_token = "minecraft-data"

  tags = {
    Name = "minecraft-data"
  }
}

# ------------------------------------------------------------------
# EFS Mount Targets — one per subnet in the default VPC.
# This ensures the Fargate task can reach EFS regardless of which
# availability zone it lands in.
# ------------------------------------------------------------------
resource "aws_efs_mount_target" "minecraft_data" {
  for_each = toset(data.aws_subnets.default.ids)

  file_system_id  = aws_efs_file_system.minecraft_data.id
  subnet_id       = each.value
  security_groups = [aws_security_group.efs.id]
}

# ------------------------------------------------------------------
# EFS Access Point
# Scopes the container's access to /minecraft inside the EFS volume
# and sets consistent file ownership (UID/GID 1000 matches the
# user inside the itzg/minecraft-server container).
# ------------------------------------------------------------------
resource "aws_efs_access_point" "minecraft_data" {
  file_system_id = aws_efs_file_system.minecraft_data.id

  posix_user {
    gid = 1000
    uid = 1000
  }

  root_directory {
    path = "/minecraft"
    creation_info {
      owner_gid   = 1000
      owner_uid   = 1000
      permissions = "755"
    }
  }

  tags = {
    Name = "minecraft-access-point"
  }
}
