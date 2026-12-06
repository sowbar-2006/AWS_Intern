# Problem Statement

## Background
When organizations deploy multiple applications or environments in Amazon Web Services (AWS), they place them inside separate **Amazon Virtual Private Clouds (VPCs)** to enforce network boundaries. By default, EC2 instances inside one VPC cannot communicate with EC2 instances inside another VPC.

## Core Challenges
1. **Default Network Isolation:** Servers in `ewb-vpc-a` (`10.10.0.0/16`) cannot reach servers in `ewb-vpc-b` (`10.20.0.0/16`) unless a private interconnect and explicit routes are configured.
2. **Public Internet Exposure Risk:** Giving private application servers (`App-A` and `App-B`) public IP addresses or exposing SSH (`0.0.0.0/0`) directly to the internet creates a major attack surface.
3. **Private Key Leakage Risk:** Beginners often upload their `.pem` private key onto a Bastion Host using `scp` to hop into private instances. If the Bastion Host is ever compromised, the attacker steals the private key.
4. **Cost Control for Students:** Using expensive components such as NAT Gateways or leaving EC2 instances running manually after testing causes unnecessary AWS charges.

## Problem Definition
Design and implement an automated, beginner-friendly AWS networking architecture in `ap-southeast-2` that:
- Connects **VPC A (`10.10.0.0/16`)** and **VPC B (`10.20.0.0/16`)** privately using **AWS VPC Peering**.
- Keeps both application servers (**App-A `10.10.2.10`** and **App-B `10.20.1.10`**) completely private without public IPs and without a NAT Gateway.
- Uses a single hardened **Bastion Host (`10.10.1.10`)** in VPC A for SSH administration via **SSH ProxyJump** (keeping the `.pem` key strictly on the user's Windows computer).
- Uses **Terraform** for reproducible setup and one-command cleanup (`terraform destroy`).
