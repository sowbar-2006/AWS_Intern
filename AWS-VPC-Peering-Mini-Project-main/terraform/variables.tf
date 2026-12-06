# -----------------------------------------------------------------------------
# variables.tf - Input Variables for the AWS VPC Peering Mini Project
# -----------------------------------------------------------------------------
# Keep sensitive or environment-specific values (like your public IP and key
# pair name) in `terraform.tfvars` instead of hardcoding them in `.tf` files.
# -----------------------------------------------------------------------------

variable "project_name" {
  description = "Project tag applied to all AWS resources."
  type        = string
  default     = "aws-vpc-peering-mini-project"
}

variable "aws_region" {
  description = "AWS Region where resources will be created (Sydney by default)."
  type        = string
  default     = "ap-southeast-2"
}

variable "availability_zone" {
  description = "Availability Zone in the chosen region where subnets will be placed."
  type        = string
  default     = "ap-southeast-2a"
}

variable "key_name" {
  description = "Name of an existing EC2 Key Pair in AWS (ap-southeast-2) used for SSH access."
  type        = string

  validation {
    condition     = length(trimspace(var.key_name)) > 0 && var.key_name != "REPLACE_WITH_YOUR_KEY_PAIR_NAME"
    error_message = "Please set `key_name` in terraform.tfvars to your actual AWS EC2 Key Pair name."
  }
}

variable "my_public_ip" {
  description = "Your current public IPv4 address in /32 CIDR format (e.g., 203.0.113.25/32). Never use 0.0.0.0/0."
  type        = string

  validation {
    condition = (
      can(cidrhost(var.my_public_ip, 0)) &&
      endswith(var.my_public_ip, "/32") &&
      var.my_public_ip != "0.0.0.0/0"
    )
    error_message = "my_public_ip must be a single IPv4 address with /32 suffix (for example: 203.0.113.25/32). Do not use 0.0.0.0/0."
  }
}

variable "instance_type" {
  description = "EC2 instance type for Bastion, App-A, and App-B (t3.micro or t2.micro depending on Free Tier eligibility)."
  type        = string
  default     = "t3.micro"
}

# -----------------------------------------------------------------------------
# Network CIDR & Private IP Variables (Matches Project Workbook Specification)
# -----------------------------------------------------------------------------

variable "vpc_a_cidr" {
  description = "CIDR block for VPC A (ewb-vpc-a)."
  type        = string
  default     = "10.10.0.0/16"
}

variable "public_subnet_a_cidr" {
  description = "CIDR block for Public Subnet A inside VPC A."
  type        = string
  default     = "10.10.1.0/24"
}

variable "private_subnet_a_cidr" {
  description = "CIDR block for Private Subnet A inside VPC A."
  type        = string
  default     = "10.10.2.0/24"
}

variable "vpc_b_cidr" {
  description = "CIDR block for VPC B (ewb-vpc-b)."
  type        = string
  default     = "10.20.0.0/16"
}

variable "private_subnet_b_cidr" {
  description = "CIDR block for Private Subnet B inside VPC B."
  type        = string
  default     = "10.20.1.0/24"
}

variable "bastion_private_ip" {
  description = "Static private IPv4 address for the Bastion Host in Public Subnet A."
  type        = string
  default     = "10.10.1.10"
}

variable "app_a_private_ip" {
  description = "Static private IPv4 address for App-A in Private Subnet A."
  type        = string
  default     = "10.10.2.10"
}

variable "app_b_private_ip" {
  description = "Static private IPv4 address for App-B in Private Subnet B."
  type        = string
  default     = "10.20.1.10"
}

variable "enable_peering_routes" {
  description = "Controls whether VPC peering routes are added to route tables. Set to false temporarily to demonstrate Test 3 (pre-peering isolation), then true for Test 4+."
  type        = bool
  default     = true
}
