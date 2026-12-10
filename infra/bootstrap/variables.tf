variable "project" {
  description = "Short name used in resource names. Lowercase letters, digits and hyphens."
  type        = string
  default     = "tfdemo"

  validation {
    condition     = can(regex("^[a-z][a-z0-9-]{1,20}$", var.project))
    error_message = "Use 2-21 lowercase letters, digits or hyphens, starting with a letter."
  }
}

variable "region" {
  description = "AWS region for the state bucket, registry and environments."
  type        = string
}

variable "github_repository" {
  description = "The GitHub repository allowed to deploy, as owner/name."
  type        = string

  validation {
    condition     = can(regex("^[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+$", var.github_repository))
    error_message = "Use the form owner/name, for example octocat/aws-terraform-demo."
  }
}

variable "alert_email" {
  description = "Where budget alerts and the environments' alarms are sent."
  type        = string
  sensitive   = true

  validation {
    condition     = can(regex("^[^@\\s]+@[^@\\s]+\\.[^@\\s]+$", var.alert_email))
    error_message = "Give an email address."
  }
}

variable "monthly_budget_usd" {
  description = "Monthly budget for the whole AWS account, in US dollars."
  type        = number
  default     = 20
}

variable "create_github_oidc_provider" {
  description = "Set to false if this AWS account already has the GitHub OIDC provider (one per account)."
  type        = bool
  default     = true
}
