output "ecs_cluster_name" {
  description = "Name of the ECS cluster"
  value       = aws_ecs_cluster.minecraft.name
}

output "ecs_service_name" {
  description = "Name of the ECS service"
  value       = aws_ecs_service.minecraft.name
}

output "efs_id" {
  description = "ID of the EFS file system storing Minecraft world data"
  value       = aws_efs_file_system.minecraft_data.id
}
