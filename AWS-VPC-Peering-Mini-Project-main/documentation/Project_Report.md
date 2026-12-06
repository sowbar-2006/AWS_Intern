# MINI-PROJECT REPORT

---

## 1. COVER PAGE

**Project Title:**  
**Connecting Two Amazon Virtual Private Clouds Using VPC Peering**

**Course / Program:** Cloud Computing & DevOps Mini Project  
**Cloud Platform:** Amazon Web Services (AWS) — Region: Asia Pacific (Sydney) (`ap-southeast-2`)  
**Infrastructure as Code Tool:** HashiCorp Terraform  
**Client Operating System:** Microsoft Windows (PowerShell & OpenSSH ProxyJump)

**Submitted By:**  
- **Student Name:** `[Enter Your Name]`  
- **Roll / Register Number:** `[Enter Your Roll Number]`  
- **Department:** `[Enter Your Department]`  
- **Institution Name:** `[Enter Your College Name]`  
- **Academic Year:** `[Enter Academic Year]`  

**Submitted To:**  
- **Project Guide / Faculty:** `[Enter Faculty Name]`

---

## 2. ABSTRACT

Virtual Private Clouds (VPCs) provide isolated network environments inside Amazon Web Services (AWS). While network isolation improves security, modern distributed applications frequently require private, low-latency communication across multiple VPCs without routing traffic over the public internet.

This mini project implements a secure multi-VPC architecture in the **AWS Asia Pacific (Sydney) (`ap-southeast-2`)** region by connecting **VPC A (`ewb-vpc-a`, `10.10.0.0/16`)** and **VPC B (`ewb-vpc-b`, `10.20.0.0/16`)** using an **AWS VPC Peering Connection**. *(Note: Although the workbook template originally suggested `ap-south-1`, the lab AWS account `349319989962` enforces an Organization SCP `p-7eubunmz` allowing EC2/VPC in `ap-southeast-2`, so `ap-southeast-2` is used consistently across all configuration, diagrams, testing, and documentation.)* VPC A hosts a Public Subnet (`10.10.1.0/24`) containing a **Bastion Host (`10.10.1.10`)** reachable via an Internet Gateway and a Private Subnet (`10.10.2.0/24`) containing **App-A (`10.10.2.10`)**. VPC B hosts a Private Subnet (`10.20.1.0/24`) containing **App-B (`10.20.1.10`)** and intentionally has no Internet Gateway.

The infrastructure is provisioned declaratively using **Terraform** to ensure repeatability, least-privilege **Security Group** enforcement, and rapid cleanup. Administrative SSH access uses **OpenSSH ProxyJump (`ssh -J`)** from Windows PowerShell so that the private `.pem` key never leaves the administrator's workstation. Structured tests (pre-peering isolation, post-peering bidirectional ICMP verification, ProxyJump SSH validation, and Security Group rule toggling) are documented for execution and academic evaluation.

---

## 3. INTRODUCTION

Cloud computing platforms enable organizations to provision isolated virtual networks on demand. In AWS, **Amazon VPC** lets engineers define private IP address ranges (CIDR blocks), subnets, route tables, and virtual firewalls.

When applications or departments operate in separate VPCs, traffic cannot cross VPC boundaries by default. Exposing private application servers to the public internet merely so they can exchange data creates serious security vulnerabilities and unnecessary exposure. **AWS VPC Peering** solves this problem by creating a direct, private, non-transitive networking link between two VPCs over the AWS global private backbone.

At the same time, administrators still need a secure way to manage private EC2 instances without assigning them public IP addresses. A **Bastion Host** (jump server) placed inside a single public subnet, combined with **SSH ProxyJump**, gives administrators controlled access to private workloads while keeping private keys strictly on the client machine.

---

## 4. PROBLEM STATEMENT

Organizations and student cloud deployments often face four practical networking challenges:
1. **Isolated VPC Workloads:** Two VPCs (`10.10.0.0/16` and `10.20.0.0/16`) cannot exchange traffic unless peered and routed explicitly.
2. **Internet Exposure Risk:** Assigning public IPs to backend application servers or opening SSH (`0.0.0.0/0`) to the entire internet leaves servers vulnerable to automated brute-force attacks.
3. **Insecure Key Handling:** Copying `.pem` private keys onto an intermediate Bastion Host creates a single point of key compromise.
4. **Manual Configuration Drift & Cost:** Creating cloud networks manually via the console is error-prone, and leaving NAT Gateways or EC2 instances running causes avoidable billing for students.

This project resolves all four issues using **AWS VPC Peering**, **strict Security Groups**, **SSH ProxyJump**, and **Terraform**.

---

## 5. OBJECTIVES

1. Design and build two separate AWS VPCs (`ewb-vpc-a` and `ewb-vpc-b`) with non-overlapping CIDR blocks in `ap-southeast-2`.
2. Deploy one public subnet and one private subnet in VPC A, and one private subnet in VPC B (with no Internet Gateway in VPC B).
3. Deploy three Amazon Linux EC2 instances with exact static private IPs: **Bastion (`10.10.1.10`)**, **App-A (`10.10.2.10`)**, and **App-B (`10.20.1.10`)**.
4. Establish an **AWS VPC Peering Connection** and configure bidirectional route table entries so private instances communicate exclusively over private IPs.
5. Enforce least-privilege **Security Group** rules (Bastion SSH restricted to `/32` administrator IP; private servers restricted to Bastion SSH and mutual ICMP Echo Request).
6. Automate provisioning and cleanup using **Terraform** without hardcoding AWS credentials or private keys.
7. Verify end-to-end connectivity and security enforcement through eight structured test cases.

---

## 6. EXISTING SYSTEM

In traditional or naive cloud setups without VPC Peering and Bastion hardening:
- Either applications are deployed in a single flat VPC/subnet (lacking workload isolation), **or**
- Separate VPCs communicate over public IP addresses via Internet Gateways (exposing internal traffic to internet routing and requiring public IPs on every server), **or**
- Administrators open SSH port `22` to `0.0.0.0/0` directly on application servers, or copy `.pem` keys onto jump boxes.

**Drawbacks of Existing Approaches:**
- Larger public attack surface.
- Complex manual setup with high chance of human error.
- Unnecessary cost if expensive NAT Gateways or VPN appliances are deployed for simple intra-region VPC-to-VPC communication.

---

## 7. PROPOSED SYSTEM

The proposed system implements a clean, cost-conscious, two-VPC architecture automated via **Terraform**:
- **Private Inter-VPC Link:** VPC A (`10.10.0.0/16`) and VPC B (`10.20.0.0/16`) communicate privately via **AWS VPC Peering** (`ewb-vpc-a-to-vpc-b-peering`).
- **Zero Public Exposure for App Servers:** `App-A` (`10.10.2.10`) and `App-B` (`10.20.1.10`) have **no** public IP addresses. VPC B has **no** Internet Gateway.
- **Single Hardened Entry Point:** Only `Bastion` (`10.10.1.10`) accepts SSH, restricted strictly to the student's current public IPv4 (`/32`).
- **Keyless Bastion Hopping:** Windows OpenSSH `ProxyJump` (`-J`) tunnels SSH sessions through Bastion while keeping the `.pem` key exclusively on the student's laptop.
- **Zero NAT Gateway Cost:** No NAT Gateway is provisioned, avoiding unnecessary hourly and per-GB charges.

---

## 8. SYSTEM ARCHITECTURE

Refer to the architecture diagram in `diagrams/AWS_Architecture_Diagram.svg` (and Mermaid version in `diagrams/AWS_Architecture_Diagram.md`).

### Architectural Flow
1. **SSH Administration Path:**
   - `User Laptop (Windows PowerShell, local .pem)` -> `Internet` -> `ewb-vpc-a-igw` -> `Bastion Host (10.10.1.10)`
   - `Bastion (10.10.1.10)` -> `App-A (10.10.2.10)` (local VPC A routing)
   - `Bastion (10.10.1.10)` -> `VPC Peering (pcx)` -> `App-B (10.20.1.10)` (peering route in `ewb-public-rt-a` and `ewb-private-rt-b`)
2. **Private Application / ICMP Path:**
   - `App-A (10.10.2.10)` <-> `VPC Peering (pcx)` <-> `App-B (10.20.1.10)` (completely isolated from the internet).

---

## 9. AWS SERVICES USED

| Service / Tool | Role in This Project |
|---|---|
| **Amazon VPC** | Creates isolated virtual networks (`ewb-vpc-a` and `ewb-vpc-b`) with subnets and route tables. |
| **AWS VPC Peering** | Provides private Layer-3 IP routing between VPC A and VPC B over the AWS backbone. |
| **Internet Gateway (IGW)** | Attached only to VPC A so the administrator can reach the Bastion Host from the internet. |
| **Route Tables** | Direct subnet traffic to `local`, the `IGW` (`0.0.0.0/0` in Public Subnet A), or the `VPC Peering` target. |
| **Security Groups** | Stateful instance-level firewalls controlling SSH (TCP 22) and ICMP Echo Request traffic. |
| **Network ACLs (Default)** | Stateless subnet-level default allow-all rules retained per the workbook. |
| **Amazon EC2 (Amazon Linux 2023)** | Virtual servers running the Bastion Host, App-A, and App-B. |
| **Terraform** | Infrastructure as Code (IaC) tool used to validate, plan, deploy, and destroy all resources cleanly. |

---

## 10. NETWORK DESIGN AND IP ADDRESS PLANNING

Non-overlapping CIDR blocks are mandatory for AWS VPC Peering:

| Component | Name | CIDR / IP Address | Public IP? | Notes |
|---|---|---|---|---|
| **VPC A** | `ewb-vpc-a` | `10.10.0.0/16` | N/A | Contains IGW, Public & Private Subnets |
| **Public Subnet A** | `ewb-public-subnet-a` | `10.10.1.0/24` | Auto-assigned | Hosts Bastion Host (`ap-southeast-2a`) |
| **Private Subnet A** | `ewb-private-subnet-a` | `10.10.2.0/24` | No | Hosts App-A (`ap-southeast-2a`) |
| **Bastion EC2** | `ewb-bastion-host` | `10.10.1.10` | Yes | SSH jump host only |
| **App-A EC2** | `ewb-app-a` | `10.10.2.10` | No | Private application server A |
| **VPC B** | `ewb-vpc-b` | `10.20.0.0/16` | N/A | **No Internet Gateway** |
| **Private Subnet B** | `ewb-private-subnet-b` | `10.20.1.0/24` | No | Hosts App-B (`ap-southeast-2a`) |
| **App-B EC2** | `ewb-app-b` | `10.20.1.10` | No | Private application server B |

---

## 11. IMPLEMENTATION METHODOLOGY

1. **Tooling Setup (Windows PowerShell):** Install Terraform and AWS CLI; configure IAM credentials locally via `aws configure`; generate an EC2 Key Pair (`.pem`) in `ap-southeast-2` and lock Windows file permissions using `icacls`.
2. **Infrastructure as Code Authoring:** Modularize Terraform into `provider.tf`, `variables.tf`, `main.tf`, `networking.tf`, `security-groups.tf`, `ec2.tf`, and `outputs.tf`.
3. **Validation & Planning:** Run `terraform init`, `terraform validate`, and `terraform plan` to inspect every resource before creation.
4. **Controlled Deployment:** Deploy with `terraform apply` after user review (optionally testing `enable_peering_routes = false` first for Test 3).
5. **Verification & Evidence Collection:** Execute Tests 1–8 via Windows PowerShell + SSH ProxyJump and capture AWS Console/terminal screenshots.
6. **Teardown:** Run `terraform destroy` to eliminate ongoing EC2/EBS charges.

---

## 12. VPC CONFIGURATION

- **VPC A (`ewb-vpc-a`):** `10.10.0.0/16` with DNS support and DNS hostnames enabled. Attached to `ewb-vpc-a-igw`.
  - `ewb-public-rt-a` (associated with `10.10.1.0/24`): routes `10.10.0.0/16 -> local`, `0.0.0.0/0 -> igw`, and `10.20.0.0/16 -> pcx`.
  - `ewb-private-rt-a` (associated with `10.10.2.0/24`): routes `10.10.0.0/16 -> local` and `10.20.0.0/16 -> pcx` (no internet route).
- **VPC B (`ewb-vpc-b`):** `10.20.0.0/16` with DNS support and DNS hostnames enabled. **No Internet Gateway**.
  - `ewb-private-rt-b` (associated with `10.20.1.0/24`): routes `10.20.0.0/16 -> local` and `10.10.0.0/16 -> pcx` (no internet route).

---

## 13. EC2 CONFIGURATION

All three EC2 instances use the latest official **Amazon Linux 2023 (x86_64)** AMI in `ap-southeast-2`, `t3.micro` instance type (configurable via `var.instance_type`), IMDSv2 enforced (`http_tokens = "required"`), and the student's EC2 Key Pair (`var.key_name`):
- `ewb-bastion-host`: Subnet `ewb-public-subnet-a`, private IP `10.10.1.10`, public IP enabled.
- `ewb-app-a`: Subnet `ewb-private-subnet-a`, private IP `10.10.2.10`, public IP disabled.
- `ewb-app-b`: Subnet `ewb-private-subnet-b`, private IP `10.20.1.10`, public IP disabled.

---

## 14. VPC PEERING CONFIGURATION

- **Resource:** `aws_vpc_peering_connection.vpc_a_to_b` (`ewb-vpc-a-to-vpc-b-peering`).
- **Requester VPC:** `ewb-vpc-a` (`10.10.0.0/16`).
- **Accepter VPC:** `ewb-vpc-b` (`10.20.0.0/16`).
- **Acceptance:** `auto_accept = true` (same AWS account and region).
- **Bidirectional Routing:** Peering alone does not forward packets; routes must exist on **both sides** (`public_rt_a` & `private_rt_a` -> `10.20.0.0/16`, and `private_rt_b` -> `10.10.0.0/16`).

---

## 15. SECURITY CONFIGURATION

| Security Group | VPC | Inbound Rules | Outbound Rules |
|---|---|---|---|
| `ewb-bastion-sg` | `ewb-vpc-a` | TCP `22` (SSH) from `<my_public_ip>/32` only (no `0.0.0.0/0`) | Allow All (`0.0.0.0/0`) |
| `ewb-app-a-sg` | `ewb-vpc-a` | TCP `22` (SSH) from `10.10.1.10/32` (Bastion)<br>ICMP Echo Request (`Type 8`) from `10.20.1.10/32` (App-B) | Allow All (`0.0.0.0/0`) |
| `ewb-app-b-sg` | `ewb-vpc-b` | TCP `22` (SSH) from `10.10.1.10/32` (Bastion)<br>ICMP Echo Request (`Type 8`) from `10.10.2.10/32` (App-A) | Allow All (`0.0.0.0/0`) |

- **Network ACLs:** Default allow-all VPC Network ACLs are retained per workbook instructions.
- **SSH Key Security:** Private `.pem` keys remain solely on the Windows workstation using OpenSSH `ProxyJump`.

---

## 16. TESTING AND RESULTS

> **Status Note:** Tests **1, 2, 4, 5, 6, and 7** were executed live on AWS Account `349319989962` (`ap-southeast-2` Sydney) with VPC Peering `pcx-0dbf5a2aa479aa2df` (`active`). Tests **3** and **8** (temporary route/firewall toggle demonstrations) remain **PENDING** until you run those two steps and capture their screenshots.

| Test # | Test Description | Command Used | Expected Result | Actual Result | Screenshot |
|---|---|---|---|---|---|
| **Test 1** | Windows -> Bastion SSH | `.\test-connectivity.ps1` / `ssh ec2-user@32.236.240.169` | SSH login succeeds; `hostname -I` returns `10.10.1.10` | **PASSED** (`ip-10-10-1-10.ap-southeast-2.compute.internal`, `10.10.1.10`) | `screenshots/05_test1_test2_ssh_bastion_app_a.png` |
| **Test 2** | Windows -> Bastion -> App-A SSH | `ssh -F <proxyjump-config> app-a` (`10.10.2.10`) | ProxyJump login succeeds; private IP `10.10.2.10` | **PASSED** (`ip-10-10-2-10.ap-southeast-2.compute.internal`, `10.10.2.10`) | `screenshots/05_test1_test2_ssh_bastion_app_a.png` |
| **Test 3** | App-A -> App-B Ping (Before Peering Routes) | `ping -c 4 10.20.1.10` (with `enable_peering_routes=false`) | `0 received, 100% packet loss` | **PENDING** (Run with `enable_peering_routes=false`) | `screenshots/06_test3_pre_peering_ping_fail.png` |
| **Test 4** | Establish VPC Peering & Routes | `terraform apply` (`pcx-0dbf5a2aa479aa2df`) | Peering status `Active`; routes added in all 3 tables | **PASSED** (`pcx-0dbf5a2aa479aa2df` status `active`; `vpc_a`: `vpc-0925d4f3a79c7f24e`, `vpc_b`: `vpc-03b49f8245c9b6f27`) | `screenshots/07_test4_vpc_peering_and_routes.png` |
| **Test 5** | App-A -> App-B Ping (After Peering) | `ping -c 4 10.20.1.10` | `4 transmitted, 4 received, 0% packet loss` | **PASSED** (`4 transmitted, 4 received, 0% packet loss`, `avg rtt = 0.310 ms`) | `screenshots/08_test5_ping_app_a_to_app_b.png` |
| **Test 6** | App-B -> App-A Ping (After Peering) | `ping -c 4 10.10.2.10` | `4 transmitted, 4 received, 0% packet loss` | **PASSED** (`4 transmitted, 4 received, 0% packet loss`, `avg rtt = 0.184 ms`) | `screenshots/09_test6_test7_ssh_app_b_ping_app_a.png` |
| **Test 7** | Windows -> Bastion -> App-B SSH | `ssh -F <proxyjump-config> app-b` (`10.20.1.10`) | ProxyJump login succeeds; private IP `10.20.1.10` | **PASSED** (`ip-10-20-1-10.ap-southeast-2.compute.internal`, `10.20.1.10`) | `screenshots/09_test6_test7_ssh_app_b_ping_app_a.png` |
| **Test 8** | Remove ICMP Rule, Verify Block, Restore Rule | Remove ICMP rule in `ewb-app-b-sg`, run `ping -c 4 10.20.1.10`, restore & re-ping | Blocked (`100% packet loss`) when removed; `0% packet loss` when restored | **PENDING** (Run manual SG rule toggle) | `screenshots/10_test8_icmp_blocked_and_restored.png` |

---

## 17. ADVANTAGES

1. **Private, Low-Latency Connectivity:** Traffic stays inside AWS's private backbone without internet exposure.
2. **Defense in Depth:** Combines isolated private subnets, `/32`-restricted Security Groups, and key-free Bastion ProxyJump.
3. **Cost Efficiency:** Avoids expensive NAT Gateways and VPN appliances.
4. **Automation & Repeatability:** Terraform builds and tears down the entire architecture consistently in minutes.

---

## 18. LIMITATIONS

1. **Non-Transitive Routing:** AWS VPC Peering is strictly point-to-point (if VPC C is added later and peered only to VPC B, VPC A cannot reach VPC C through VPC B).
2. **No Overlapping CIDRs:** Both VPCs must have distinct CIDR ranges (`10.10.0.0/16` and `10.20.0.0/16`).
3. **No Outbound Internet on Private Instances:** Because no NAT Gateway is used, `App-A` and `App-B` cannot run `dnf update` from the public internet.
4. **Dynamic Home IP Updates:** When the student's home/mobile IP changes, `my_public_ip` must be updated in `terraform.tfvars` and re-applied.

---

## 19. FUTURE ENHANCEMENTS

1. **AWS Systems Manager (SSM) Session Manager:** Replace the Bastion Host entirely with IAM-based keyless browser/CLI sessions.
2. **AWS Transit Gateway:** Use a hub-and-spoke Transit Gateway when scaling beyond 3–5 interconnected VPCs.
3. **VPC Flow Logs:** Capture network accept/reject logs in Amazon CloudWatch for auditing.
4. **Application Load Balancer & Auto Scaling:** Host multi-tier web applications across multiple Availability Zones (`ap-southeast-2a` and `ap-southeast-2b`).

---

## 20. CONCLUSION

This mini project demonstrates how two isolated Amazon Virtual Private Clouds (`ewb-vpc-a` and `ewb-vpc-b`) can be securely interconnected using **AWS VPC Peering** and managed safely from Windows using a **Bastion Host with OpenSSH ProxyJump**. By automating the entire topology with **Terraform**, enforcing strict `/32` **Security Group** rules, and avoiding unnecessary components such as NAT Gateways, the design achieves enterprise-grade network isolation while remaining practical and cost-conscious for student cloud implementation.

---

## 21. REFERENCES

1. Amazon Web Services, *What is VPC Peering?* — AWS VPC Documentation: https://docs.aws.amazon.com/vpc/latest/peering/what-is-vpc-peering.html
2. Amazon Web Services, *Amazon VPC User Guide* — Subnets, Route Tables, and Internet Gateways: https://docs.aws.amazon.com/vpc/latest/userguide/
3. Amazon Web Services, *Security Groups for Your VPC*: https://docs.aws.amazon.com/vpc/latest/userguide/vpc-security-groups.html
4. HashiCorp Terraform, *AWS Provider Documentation (`aws_vpc_peering_connection`, `aws_vpc`, `aws_instance`)*: https://registry.terraform.io/providers/hashicorp/aws/latest/docs
5. OpenSSH Manual, *ProxyJump (`-J`) Option*: https://man.openbsd.org/ssh
