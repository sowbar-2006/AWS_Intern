# -----------------------------------------------------------------------------
# ec2.tf - Amazon Linux EC2 Instances (Bastion, App-A, and App-B)
# -----------------------------------------------------------------------------
# Each instance is assigned the exact static private IP address required by
# the project workbook:
#   - Bastion Host : 10.10.1.10 (Public Subnet A, gets a Public IP)
#   - App-A        : 10.10.2.10 (Private Subnet A, private IP only)
#   - App-B        : 10.20.1.10 (Private Subnet B, private IP only)
# -----------------------------------------------------------------------------

# Automatically finds the latest official Amazon Linux 2023 AMI in the selected region.
data "aws_ami" "amazon_linux" {
  most_recent = true
  owners      = ["amazon"]

  filter {
    name   = "name"
    values = ["al2023-ami-2023.*-x86_64"]
  }

  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }

  filter {
    name   = "root-device-type"
    values = ["ebs"]
  }
}

# 1. Bastion Host (Public Subnet A, VPC A)
resource "aws_instance" "bastion" {
  ami                         = data.aws_ami.amazon_linux.id
  instance_type               = var.instance_type
  subnet_id                   = aws_subnet.public_subnet_a.id
  private_ip                  = var.bastion_private_ip
  associate_public_ip_address = true
  vpc_security_group_ids      = [aws_security_group.bastion_sg.id]
  key_name                    = var.key_name

  metadata_options {
    http_endpoint = "enabled"
    http_tokens   = "required" # Enforces IMDSv2 security best practice
  }

  tags = merge(local.common_tags, {
    Name = "ewb-bastion-host"
    Role = "Bastion"
  })
}

# 2. App-A Server (Private Subnet A, VPC A)
resource "aws_instance" "app_a" {
  ami                         = data.aws_ami.amazon_linux.id
  instance_type               = var.instance_type
  subnet_id                   = aws_subnet.private_subnet_a.id
  private_ip                  = var.app_a_private_ip
  associate_public_ip_address = false
  vpc_security_group_ids      = [aws_security_group.app_a_sg.id]
  key_name                    = var.key_name

  metadata_options {
    http_endpoint = "enabled"
    http_tokens   = "required"
  }

  tags = merge(local.common_tags, {
    Name = "ewb-app-a"
    Role = "PrivateApplication"
  })
}

# 3. App-B Server (Private Subnet B, VPC B)
resource "aws_instance" "app_b" {
  ami                         = data.aws_ami.amazon_linux.id
  instance_type               = var.instance_type
  subnet_id                   = aws_subnet.private_subnet_b.id
  private_ip                  = var.app_b_private_ip
  associate_public_ip_address = false
  vpc_security_group_ids      = [aws_security_group.app_b_sg.id]
  key_name                    = var.key_name

  metadata_options {
    http_endpoint = "enabled"
    http_tokens   = "required"
  }

  tags = merge(local.common_tags, {
    Name = "ewb-app-b"
    Role = "PrivateApplication"
  })
}
