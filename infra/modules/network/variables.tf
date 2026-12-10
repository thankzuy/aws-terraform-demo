variable "name" {
  description = "Prefix for resource names, e.g. tfdemo-staging."
  type        = string
}

variable "cidr_block" {
  description = "IP range of the VPC, e.g. 10.10.0.0/16."
  type        = string
}

variable "availability_zones" {
  description = "Zones for the subnets, e.g. [\"us-east-1a\", \"us-east-1b\"]. RDS needs at least two."
  type        = list(string)

  validation {
    condition     = length(var.availability_zones) >= 2 && length(distinct(var.availability_zones)) == length(var.availability_zones)
    error_message = "Give at least two different availability zones."
  }
}
