variable "project_name" {
  type = string
}

variable "environment" {
  type = string
}

variable "vpc_id" {
  type = string
}

variable "aws_region" {
  description = "AWS region, passed in explicitly so this module never needs to call the AWS API to detect it"
  type        = string
}

variable "public_subnet_ids" {
  description = "Public subnets for the ALB"
  type        = list(string)
}

variable "private_subnet_ids" {
  description = "Private subnets for ECS tasks"
  type        = list(string)
}

variable "alb_security_group_id" {
  type = string
}

variable "ecs_security_group_id" {
  type = string
}

variable "container_image" {
  description = "Docker image for the application container. A placeholder Nginx image works fine since actual deployment is not required."
  type        = string
  default     = "public.ecr.aws/nginx/nginx:latest"
}

variable "container_port" {
  type    = number
  default = 80
}

variable "task_cpu" {
  description = "Fargate task CPU units, differs between dev and prod"
  type        = string
}

variable "task_memory" {
  description = "Fargate task memory in MB, differs between dev and prod"
  type        = string
}

variable "desired_count" {
  description = "Number of running tasks"
  type        = number
}

variable "log_retention_days" {
  description = "How long to keep CloudWatch logs"
  type        = number
  default     = 14
}

variable "tags" {
  type    = map(string)
  default = {}
}
