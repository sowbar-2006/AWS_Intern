# -----------------------------------------------------------------------------
# security-groups.tf - Stateful Virtual Firewalls for EC2 Instances
# -----------------------------------------------------------------------------
# Security Groups control which inbound and outbound network traffic is allowed
# for each EC2 instance.
#
# Rules Implemented (per Project Workbook):
#   1. Bastion SG:
#        - Inbound: SSH (TCP 22) ONLY from your current public IPv4 (/32).
#        - Outbound: Allow all (default beginner lab setting).
#   2. App-A SG:
#        - Inbound: SSH (TCP 22) from Bastion private IP (10.10.1.10/32).
#        - Inbound: ICMP Echo Request (ping) from App-B private IP (10.20.1.10/32).
#        - Outbound: Allow all (default beginner lab setting).
#   3. App-B SG:
#        - Inbound: SSH (TCP 22) from Bastion private IP (10.10.1.10/32).
#        - Inbound: ICMP Echo Request (ping) from App-A private IP (10.10.2.10/32).
#        - Outbound: Allow all (default beginner lab setting).
# -----------------------------------------------------------------------------

# 1. Bastion Host Security Group (VPC A)
resource "aws_security_group" "bastion_sg" {
  name        = "ewb-bastion-sg"
  description = "Allow SSH only from student public IP (/32)"
  vpc_id      = aws_vpc.vpc_a.id

  ingress {
    description = "SSH from current user public IPv4 only"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = [var.my_public_ip]
  }

  egress {
    description = "Default outbound allow-all for beginner lab"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = merge(local.common_tags, {
    Name = "ewb-bastion-sg"
  })
}

# 2. App-A Security Group (VPC A)
resource "aws_security_group" "app_a_sg" {
  name        = "ewb-app-a-sg"
  description = "Allow SSH from Bastion and ICMP Echo Request from App-B"
  vpc_id      = aws_vpc.vpc_a.id

  ingress {
    description = "SSH from Bastion private IP"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["${var.bastion_private_ip}/32"]
  }

  ingress {
    description = "ICMP Echo Request (ping) from App-B private IP"
    from_port   = 8  # ICMP Type 8 = Echo Request
    to_port     = -1 # All ICMP codes for Type 8
    protocol    = "icmp"
    cidr_blocks = ["${var.app_b_private_ip}/32"]
  }

  egress {
    description = "Default outbound allow-all for beginner lab"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = merge(local.common_tags, {
    Name = "ewb-app-a-sg"
  })
}

# 3. App-B Security Group (VPC B)
resource "aws_security_group" "app_b_sg" {
  name        = "ewb-app-b-sg"
  description = "Allow SSH from Bastion and ICMP Echo Request from App-A"
  vpc_id      = aws_vpc.vpc_b.id

  ingress {
    description = "SSH from Bastion private IP"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["${var.bastion_private_ip}/32"]
  }

  ingress {
    description = "ICMP Echo Request (ping) from App-A private IP"
    from_port   = 8  # ICMP Type 8 = Echo Request
    to_port     = -1 # All ICMP codes for Type 8
    protocol    = "icmp"
    cidr_blocks = ["${var.app_a_private_ip}/32"]
  }

  egress {
    description = "Default outbound allow-all for beginner lab"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = merge(local.common_tags, {
    Name = "ewb-app-b-sg"
  })
}
