# -----------------------------------------------------------------------------
# outputs.tf - Useful Information Displayed After `terraform apply`
# -----------------------------------------------------------------------------

output "aws_account_id" {
  description = "AWS Account ID used for deployment."
  value       = data.aws_caller_identity.current.account_id
}

output "aws_region" {
  description = "AWS Region where resources are deployed."
  value       = var.aws_region
}

output "vpc_a_id" {
  description = "ID of VPC A (ewb-vpc-a)."
  value       = aws_vpc.vpc_a.id
}

output "vpc_b_id" {
  description = "ID of VPC B (ewb-vpc-b)."
  value       = aws_vpc.vpc_b.id
}

output "public_subnet_a_id" {
  description = "ID of Public Subnet A."
  value       = aws_subnet.public_subnet_a.id
}

output "private_subnet_a_id" {
  description = "ID of Private Subnet A."
  value       = aws_subnet.private_subnet_a.id
}

output "private_subnet_b_id" {
  description = "ID of Private Subnet B."
  value       = aws_subnet.private_subnet_b.id
}

output "internet_gateway_id" {
  description = "ID of VPC A Internet Gateway."
  value       = aws_internet_gateway.igw_a.id
}

output "vpc_peering_connection_id" {
  description = "ID of the VPC Peering Connection between VPC A and VPC B."
  value       = aws_vpc_peering_connection.vpc_a_to_b.id
}

output "vpc_peering_status" {
  description = "Accept status of the VPC Peering Connection."
  value       = aws_vpc_peering_connection.vpc_a_to_b.accept_status
}

output "peering_routes_enabled" {
  description = "Whether peering routes are currently active in the route tables."
  value       = var.enable_peering_routes
}

output "bastion_public_ip" {
  description = "Public IPv4 address of the Bastion Host (used from your Windows laptop)."
  value       = aws_instance.bastion.public_ip
}

output "bastion_private_ip" {
  description = "Private IPv4 address of the Bastion Host."
  value       = aws_instance.bastion.private_ip
}

output "app_a_private_ip" {
  description = "Private IPv4 address of App-A."
  value       = aws_instance.app_a.private_ip
}

output "app_b_private_ip" {
  description = "Private IPv4 address of App-B."
  value       = aws_instance.app_b.private_ip
}

output "ssh_command_bastion" {
  description = "Example Windows SSH command to connect to the Bastion Host (replace key path if needed)."
  value       = "ssh -i \"$env:USERPROFILE\\.ssh\\${var.key_name}.pem\" ec2-user@${aws_instance.bastion.public_ip}"
}

output "ssh_command_app_a_proxyjump" {
  description = "Example Windows SSH ProxyJump command to connect directly to App-A via Bastion."
  value       = "ssh -i \"$env:USERPROFILE\\.ssh\\${var.key_name}.pem\" -J ec2-user@${aws_instance.bastion.public_ip} ec2-user@${aws_instance.app_a.private_ip}"
}

output "ssh_command_app_b_proxyjump" {
  description = "Example Windows SSH ProxyJump command to connect directly to App-B via Bastion."
  value       = "ssh -i \"$env:USERPROFILE\\.ssh\\${var.key_name}.pem\" -J ec2-user@${aws_instance.bastion.public_ip} ec2-user@${aws_instance.app_b.private_ip}"
}
