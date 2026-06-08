variable "aws_region" {
  description = "AWS region to deploy resources in"
  type        = string
  default     = "us-east-1"
}

variable "minecraft_version" {
  description = "Minecraft server version (LATEST or specific version e.g. 26.1.2)"
  type        = string
  default     = "LATEST"
}

variable "max_players" {
  description = "Maximum number of players allowed on the server"
  type        = string
  default     = "20"
}

variable "difficulty" {
  description = "Game difficulty (peaceful, easy, normal, hard)"
  type        = string
  default     = "normal"
}

variable "motd" {
  description = "Message of the day shown in the server list"
  type        = string
  default     = "Acme Corp Minecraft Server"
}
