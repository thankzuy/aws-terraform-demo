variable "project" {
  description = "Must match the project name used in the bootstrap."
  type        = string
  default     = "tfdemo"
}

variable "environment" {
  description = "staging or production."
  type        = string

  validation {
    condition     = contains(["staging", "production"], var.environment)
    error_message = "Use staging or production."
  }
}

variable "region" {
  type = string
}

variable "image_tag" {
  description = "Which app image to run, e.g. sha-1a2b3c4. Set by the deploy pipeline."
  type        = string
}

variable "alert_email" {
  description = "Where alarm emails go. Empty: no emails."
  type        = string
  default     = ""
}

variable "vpc_cidr" {
  type = string
}

variable "availability_zones" {
  description = "Zones for the subnets. Empty: the region's zones a and b."
  type        = list(string)
  default     = []
}

variable "app_cpu" {
  type    = number
  default = 256
}

variable "app_memory" {
  type    = number
  default = 512
}

variable "app_desired_count" {
  type    = number
  default = 1
}

variable "app_max_count" {
  type    = number
  default = 2
}

variable "db_instance_class" {
  type    = string
  default = "db.t4g.micro"
}

variable "db_allocated_storage" {
  type    = number
  default = 20
}

variable "db_backup_retention_days" {
  type    = number
  default = 1
}

variable "db_multi_az" {
  type    = bool
  default = false
}

variable "db_deletion_protection" {
  type    = bool
  default = false
}

variable "log_retention_days" {
  type    = number
  default = 7
}

variable "domain_name" {
  description = "Optional: serve the app over HTTPS on this domain."
  type        = string
  default     = ""
}

variable "route53_zone_name" {
  description = "Route 53 hosted zone that contains domain_name."
  type        = string
  default     = ""
}
