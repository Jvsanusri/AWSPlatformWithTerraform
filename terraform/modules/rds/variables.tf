variable "project_name" {
  type = string
}

variable "environment" {
  type = string
}

variable "private_subnet_ids" {
  description = "Private subnet IDs the DB subnet group should span"
  type        = list(string)
}

variable "security_group_id" {
  description = "Security group that controls access to this RDS instance"
  type        = string
}

variable "engine" {
  description = "Database engine, e.g. postgres"
  type        = string
  default     = "postgres"
}

variable "engine_version" {
  description = "Database engine version"
  type        = string
  default     = "16.4"
}

variable "instance_class" {
  description = "RDS instance size, differs between dev and prod"
  type        = string
}

variable "allocated_storage" {
  description = "Storage size in GB"
  type        = number
}

variable "db_name" {
  type    = string
  default = "hotel_bookings"
}

variable "db_username" {
  type      = string
  sensitive = true
}

variable "db_password" {
  type      = string
  sensitive = true
}

variable "db_port" {
  type    = number
  default = 5432
}

variable "backup_retention_period" {
  description = "Number of days to retain automated backups. Shorter for dev, longer for prod."
  type        = number
}

variable "deletion_protection" {
  description = "Whether to block accidental deletion of the DB instance. False for dev, true for prod."
  type        = bool
}

variable "multi_az" {
  description = "Whether to run a standby replica in a second AZ. Typically false for dev, true for prod."
  type        = bool
  default     = false
}

variable "skip_final_snapshot" {
  description = "Whether to skip taking a final snapshot on destroy. True for dev, false for prod."
  type        = bool
}

variable "tags" {
  type    = map(string)
  default = {}
}
