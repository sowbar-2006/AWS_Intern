# -----------------------------------------------------------------------------
# networking.tf - VPCs, Subnets, Internet Gateway, Route Tables & VPC Peering
# -----------------------------------------------------------------------------
# Architecture Summary:
#   VPC A (ewb-vpc-a): 10.10.0.0/16  -> Has an Internet Gateway (for Bastion)
#     - Public Subnet A : 10.10.1.0/24 (Bastion Host @ 10.10.1.10)
#     - Private Subnet A: 10.10.2.0/24 (App-A       @ 10.10.2.10)
#
#   VPC B (ewb-vpc-b): 10.20.0.0/16  -> NO Internet Gateway (fully isolated)
#     - Private Subnet B: 10.20.1.0/24 (App-B       @ 10.20.1.10)
#
#   VPC Peering:
#     Connects VPC A and VPC B privately over the AWS backbone network.
#
#   Network ACLs:
#     AWS automatically creates a default allow-all Network ACL for each VPC.
#     Per the workbook, we keep those default Network ACLs unchanged.
# -----------------------------------------------------------------------------

# =========================
# 1. Virtual Private Clouds
# =========================

resource "aws_vpc" "vpc_a" {
  cidr_block           = var.vpc_a_cidr
  enable_dns_support   = true
  enable_dns_hostnames = true

  tags = merge(local.common_tags, {
    Name = "ewb-vpc-a"
  })
}

resource "aws_vpc" "vpc_b" {
  cidr_block           = var.vpc_b_cidr
  enable_dns_support   = true
  enable_dns_hostnames = true

  tags = merge(local.common_tags, {
    Name = "ewb-vpc-b"
  })
}

# =========================
# 2. Subnets
# =========================

# Public Subnet A (VPC A) - Hosts the Bastion Host
resource "aws_subnet" "public_subnet_a" {
  vpc_id                  = aws_vpc.vpc_a.id
  cidr_block              = var.public_subnet_a_cidr
  availability_zone       = var.availability_zone
  map_public_ip_on_launch = true

  tags = merge(local.common_tags, {
    Name = "ewb-public-subnet-a"
    Tier = "Public"
  })
}

# Private Subnet A (VPC A) - Hosts App-A (no public IPs)
resource "aws_subnet" "private_subnet_a" {
  vpc_id                  = aws_vpc.vpc_a.id
  cidr_block              = var.private_subnet_a_cidr
  availability_zone       = var.availability_zone
  map_public_ip_on_launch = false

  tags = merge(local.common_tags, {
    Name = "ewb-private-subnet-a"
    Tier = "Private"
  })
}

# Private Subnet B (VPC B) - Hosts App-B (no public IPs, no Internet Gateway)
resource "aws_subnet" "private_subnet_b" {
  vpc_id                  = aws_vpc.vpc_b.id
  cidr_block              = var.private_subnet_b_cidr
  availability_zone       = var.availability_zone
  map_public_ip_on_launch = false

  tags = merge(local.common_tags, {
    Name = "ewb-private-subnet-b"
    Tier = "Private"
  })
}

# =========================
# 3. Internet Gateway (VPC A Only)
# =========================

resource "aws_internet_gateway" "igw_a" {
  vpc_id = aws_vpc.vpc_a.id

  tags = merge(local.common_tags, {
    Name = "ewb-vpc-a-igw"
  })
}

# =========================
# 4. Route Tables & Subnet Associations
# =========================

# Public Route Table for VPC A (routes internet traffic via IGW)
resource "aws_route_table" "public_rt_a" {
  vpc_id = aws_vpc.vpc_a.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.igw_a.id
  }

  # Peering route (10.20.0.0/16) is managed separately by aws_route.public_a_to_vpc_b
  lifecycle {
    ignore_changes = [route]
  }

  tags = merge(local.common_tags, {
    Name = "ewb-public-rt-a"
  })
}

resource "aws_route_table_association" "public_a_assoc" {
  subnet_id      = aws_subnet.public_subnet_a.id
  route_table_id = aws_route_table.public_rt_a.id
}

# Private Route Table for VPC A (no 0.0.0.0/0 internet route)
resource "aws_route_table" "private_rt_a" {
  vpc_id = aws_vpc.vpc_a.id

  tags = merge(local.common_tags, {
    Name = "ewb-private-rt-a"
  })
}

resource "aws_route_table_association" "private_a_assoc" {
  subnet_id      = aws_subnet.private_subnet_a.id
  route_table_id = aws_route_table.private_rt_a.id
}

# Private Route Table for VPC B (no IGW, no 0.0.0.0/0 internet route)
resource "aws_route_table" "private_rt_b" {
  vpc_id = aws_vpc.vpc_b.id

  tags = merge(local.common_tags, {
    Name = "ewb-private-rt-b"
  })
}

resource "aws_route_table_association" "private_b_assoc" {
  subnet_id      = aws_subnet.private_subnet_b.id
  route_table_id = aws_route_table.private_rt_b.id
}

# =========================
# 5. VPC Peering Connection (VPC A <-> VPC B)
# =========================

resource "aws_vpc_peering_connection" "vpc_a_to_b" {
  vpc_id      = aws_vpc.vpc_a.id
  peer_vpc_id = aws_vpc.vpc_b.id
  auto_accept = true

  tags = merge(local.common_tags, {
    Name = "ewb-vpc-a-to-vpc-b-peering"
  })
}

# =========================
# 6. VPC Peering Routes
# =========================
# All three route tables need peering routes:
#   - public_rt_a  -> lets Bastion (10.10.1.10) SSH to App-B (10.20.1.10)
#   - private_rt_a -> lets App-A   (10.10.2.10) communicate with App-B (10.20.1.10)
#   - private_rt_b -> lets App-B   (10.20.1.10) reply to Bastion and App-A in VPC A

resource "aws_route" "public_a_to_vpc_b" {
  count = var.enable_peering_routes ? 1 : 0

  route_table_id            = aws_route_table.public_rt_a.id
  destination_cidr_block    = var.vpc_b_cidr
  vpc_peering_connection_id = aws_vpc_peering_connection.vpc_a_to_b.id
}

resource "aws_route" "private_a_to_vpc_b" {
  count = var.enable_peering_routes ? 1 : 0

  route_table_id            = aws_route_table.private_rt_a.id
  destination_cidr_block    = var.vpc_b_cidr
  vpc_peering_connection_id = aws_vpc_peering_connection.vpc_a_to_b.id
}

resource "aws_route" "private_b_to_vpc_a" {
  count = var.enable_peering_routes ? 1 : 0

  route_table_id            = aws_route_table.private_rt_b.id
  destination_cidr_block    = var.vpc_a_cidr
  vpc_peering_connection_id = aws_vpc_peering_connection.vpc_a_to_b.id
}
