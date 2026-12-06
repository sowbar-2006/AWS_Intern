# -----------------------------------------------------------------------------
# main.tf - Entry Point, Common Locals & Account Context
# -----------------------------------------------------------------------------
# In Terraform, every `.tf` file inside the same directory is loaded together
# automatically. We split the project into logical files so beginners can easily
# find each part of the architecture:
#   - provider.tf        -> Terraform & AWS region setup
#   - variables.tf       -> Configurable inputs (IPs, key pair, CIDRs)
#   - networking.tf      -> VPCs, Subnets, Internet Gateway, Route Tables, Peering
#   - security-groups.tf -> Firewall rules for Bastion, App-A, and App-B
#   - ec2.tf             -> Bastion Host, App-A, and App-B virtual servers
#   - outputs.tf         -> Summary of created IDs, IPs, and SSH commands
# -----------------------------------------------------------------------------

# Fetches details about the currently authenticated AWS account (read-only).
# This confirms which AWS account Terraform will use without storing secrets.
data "aws_caller_identity" "current" {}

locals {
  common_tags = {
    Project   = var.project_name
    Workbook  = "AWS-VPC-Peering-Mini-Project"
    ManagedBy = "Terraform"
  }
}
