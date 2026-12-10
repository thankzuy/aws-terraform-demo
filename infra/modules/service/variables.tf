variable "name" {
  description = "Prefix for resource names, e.g. tfdemo-staging. At most 32 characters."
  type        = string
}

variable "vpc_id" {
  type = string
}

variable "vpc_cidr" {
  description = "IP range of the VPC; the app may reach the database inside it."
  type        = string
}

variable "public_subnet_ids" {
  type = list(string)
}

variable "image" {
  description = "Full image reference, e.g. 123456789012.dkr.ecr.us-east-1.amazonaws.com/tfdemo:sha-1a2b3c4."
  type        = string
}

variable "container_port" {
  type    = number
  default = 8000
}

variable "cpu" {
  description = "CPU units per task (1024 = one vCPU)."
  type        = number
  default     = 256
}

variable "memory" {
  description = "Memory per task, in MiB."
  type        = number
  default     = 512
}

variable "desired_count" {
  description = "Tasks to run normally; also the auto scaling minimum."
  type        = number
  default     = 1
}

variable "max_count" {
  description = "Most tasks auto scaling may run."
  type        = number
  default     = 2
}

variable "environment" {
  description = "Plain environment variables for the app."
  type        = map(string)
  default     = {}
}

variable "secrets" {
  description = "Environment variables filled from Secrets Manager: name => secret ARN."
  type        = map(string)
  default     = {}
}

variable "secret_arns" {
  description = "Secrets the tasks may read. Must cover everything in var.secrets."
  type        = list(string)
  default     = []
}

variable "log_retention_days" {
  type    = number
  default = 7
}

variable "domain_name" {
  description = "Optional domain for HTTPS, e.g. app.example.com. Empty means plain HTTP on the load balancer's address."
  type        = string
  default     = ""
}

variable "route53_zone_name" {
  description = "Route 53 hosted zone that contains domain_name, e.g. example.com."
  type        = string
  default     = ""
}

variable "permissions_boundary_arn" {
  description = "Permissions boundary for the roles created here (from the bootstrap)."
  type        = string
}
