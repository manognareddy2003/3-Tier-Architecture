variable "aws_region" {
  description = "AWS Region for the lab resources."
  type        = string
  default     = "us-east-1"
}

variable "project_name" {
  description = "Lowercase name used in AWS resource names."
  type        = string
  default     = "claims-app"

  validation {
    condition     = can(regex("^[a-z0-9-]+$", var.project_name))
    error_message = "project_name must use lowercase letters, numbers, and hyphens only."
  }
}

variable "environment" {
  description = "This exercise is limited to a lab environment."
  type        = string
  default     = "lab"

  validation {
    condition     = var.environment == "lab"
    error_message = "Only the lab environment is supported by this exercise."
  }
}

variable "vpc_cidr" {
  description = "IPv4 CIDR block for the lab VPC."
  type        = string
  default     = "10.42.0.0/16"

  validation {
    condition     = can(cidrnetmask(var.vpc_cidr)) && can(cidrsubnet(var.vpc_cidr, 8, 2))
    error_message = "vpc_cidr must be a valid IPv4 CIDR with room for two subnets."
  }
}
