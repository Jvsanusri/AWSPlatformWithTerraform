variable "aws_region" {
  type    = string
  default = "ap-south-1"
}

variable "project_name" {
  type    = string
  default = "hotel-booking"
}

variable "environment" {
  type    = string
  default = "prod"
}

variable "vpc_cidr" {
  type    = string
  default = "10.20.0.0/16"
}

variable "public_subnet_cidrs" {
  type    = list(string)
  default = ["10.20.1.0/24", "10.20.2.0/24"]
}

variable "private_subnet_cidrs" {
  type    = list(string)
  default = ["10.20.11.0/24", "10.20.12.0/24"]
}

variable "availability_zones" {
  type    = list(string)
  default = ["ap-south-1a", "ap-south-1b"]
}

variable "container_port" {
  type    = number
  default = 80
}

variable "container_image" {
  type    = string
  default = "public.ecr.aws/nginx/nginx:latest"
}

# Larger task sizing than dev - production traffic needs more headroom.
variable "task_cpu" {
  type    = string
  default = "512"
}

variable "task_memory" {
  type    = string
  default = "1024"
}

# Two tasks minimum in prod, so a single task restart never causes downtime.
variable "desired_count" {
  type    = number
  default = 2
}

variable "db_engine" {
  type    = string
  default = "postgres"
}

variable "db_engine_version" {
  type    = string
  default = "16.4"
}

# Larger DB instance than dev.
variable "db_instance_class" {
  type    = string
  default = "db.t3.medium"
}

variable "db_allocated_storage" {
  type    = number
  default = 100
}

variable "db_name" {
  type    = string
  default = "hotel_bookings"
}

variable "db_username" {
  type      = string
  sensitive = true
  default   = "app_admin"
}

variable "db_password" {
  description = "Set via TF_VAR_db_password or a tfvars file that is not committed to git"
  type        = string
  sensitive   = true
}

# Longer retention than dev - production backups need to cover more ground.
variable "db_backup_retention_period" {
  type    = number
  default = 30
}

# Protected from accidental deletion, unlike dev.
variable "db_deletion_protection" {
  type    = bool
  default = true
}

# Standby replica in a second AZ for high availability.
variable "db_multi_az" {
  type    = bool
  default = true
}

# Always take a final snapshot before destroying prod.
variable "db_skip_final_snapshot" {
  type    = bool
  default = false
}
