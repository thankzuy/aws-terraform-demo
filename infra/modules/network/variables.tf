variable "name" {
  description = "Prefix for resource names, e.g. tfdemo-staging."
  type        = string
}

variable "cidr_block" {
  description = "IP range of the VPC, e.g. 10.10.0.0/16."
  type        = string
}

variable "az_count" {
  description = "How many availability zones to spread across."
  type        = number
  default     = 2
}
