variable "name" {
  description = "Prefix for resource names, e.g. tfdemo-staging."
  type        = string
}

variable "vpc_id" {
  type = string
}

variable "subnet_ids" {
  description = "Private subnets for the database (at least two availability zones)."
  type        = list(string)
}

variable "client_security_group_id" {
  description = "Security group of the app, the only thing allowed to connect."
  type        = string
}

variable "engine_version" {
  description = "PostgreSQL major version. RDS applies minor updates automatically."
  type        = string
  default     = "17"
}

variable "instance_class" {
  type    = string
  default = "db.t4g.micro"
}

variable "allocated_storage" {
  description = "Disk size in GB."
  type        = number
  default     = 20
}

variable "backup_retention_days" {
  type    = number
  default = 1
}

variable "multi_az" {
  description = "Keep a standby copy in a second availability zone (doubles the cost)."
  type        = bool
  default     = false
}

variable "deletion_protection" {
  description = "Block deletion, and keep a final snapshot when the database is deleted."
  type        = bool
  default     = false
}

variable "password_version" {
  description = "Increase by one to set a new password. App tasks pick it up when they are next replaced."
  type        = number
  default     = 1
}
