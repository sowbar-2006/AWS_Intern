# -----------------------------------------------------------------------------
# provider.tf - Terraform & AWS Provider Configuration
# -----------------------------------------------------------------------------
# This file tells Terraform which cloud provider plugin to download (AWS) and
# which AWS region to deploy resources into (default: ap-southeast-2, Sydney).
# Credentials are NEVER written here. Configure them via `aws configure` or
# environment variables.
# -----------------------------------------------------------------------------

terraform {
  required_version = ">= 1.5.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

provider "aws" {
  region = var.aws_region

  default_tags {
    tags = {
      Project     = var.project_name
      Environment = "MiniProject"
      ManagedBy   = "Terraform"
    }
  }
}
