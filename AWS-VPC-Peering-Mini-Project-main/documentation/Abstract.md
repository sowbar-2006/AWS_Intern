# Abstract

**Project Title:** Connecting Two Amazon Virtual Private Clouds Using VPC Peering

Modern cloud applications often isolate workloads into separate Virtual Private Clouds (VPCs) for better security, team separation, or compliance. However, isolated VPCs cannot communicate with each other by default. Routing traffic between them over the public internet introduces security risks, latency, and unnecessary data transfer exposure.

This mini project designs and implements a secure, low-cost cloud networking architecture in Amazon Web Services (AWS) using the **Asia Pacific (Sydney) (`ap-southeast-2`)** region. Two separate VPCs—**VPC A (`ewb-vpc-a`, `10.10.0.0/16`)** and **VPC B (`ewb-vpc-b`, `10.20.0.0/16`)**—are connected privately using an **AWS VPC Peering Connection**. VPC A contains a Public Subnet (`10.10.1.0/24`) hosting a **Bastion Host (`10.10.1.10`)** behind an Internet Gateway and a Private Subnet (`10.10.2.0/24`) hosting **App-A (`10.10.2.10`)**. VPC B contains a Private Subnet (`10.20.1.0/24`) hosting **App-B (`10.20.1.10`)** with no Internet Gateway.

All infrastructure is defined as code using **Terraform**, allowing repeatable provisioning and clean deletion to prevent unintended student billing. Administrative access is strictly restricted via **Security Groups** (allowing SSH only from the administrator's `/32` public IP to the Bastion Host) and **OpenSSH ProxyJump (`ssh -J`)** on Windows PowerShell, ensuring the private `.pem` key never leaves the administrator's laptop. Cross-VPC private connectivity is verified through structured connectivity tests (SSH ProxyJump and ICMP `ping` before peering, after peering, and during a temporary firewall block).
