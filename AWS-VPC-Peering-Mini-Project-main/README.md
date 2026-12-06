# Connecting Two Amazon Virtual Private Clouds Using VPC Peering

A beginner-friendly, cost-conscious **AWS Networking Mini Project** built with **Terraform** for **Windows PowerShell** in the **Asia Pacific (Sydney) — `ap-southeast-2`** region.

> **Region Note:** While the initial college workbook planned for `ap-south-1` (Mumbai), the target AWS account (`349319989962`) enforces an Organization Service Control Policy (`p-7eubunmz`) that restricts EC2/VPC operations to **`ap-southeast-2` (Sydney)**. All Terraform files, diagrams, live tests, and documentation in this repository consistently use **`ap-southeast-2`**.

---

## Project Overview

This project builds two isolated Virtual Private Clouds (**VPC A** and **VPC B**) and connects them privately using **AWS VPC Peering**:

- **VPC A (`ewb-vpc-a` — `10.10.0.0/16`):**
  - **Public Subnet A (`10.10.1.0/24`):** Hosts **Bastion Host (`10.10.1.10`)** connected to an **Internet Gateway**.
  - **Private Subnet A (`10.10.2.0/24`):** Hosts **App-A (`10.10.2.10`)** with **no public IP**.
- **VPC B (`ewb-vpc-b` — `10.20.0.0/16`):**
  - **No Internet Gateway** (fully isolated from the internet).
  - **Private Subnet B (`10.20.1.0/24`):** Hosts **App-B (`10.20.1.10`)** with **no public IP**.
- **Security & Access:**
  - Bastion accepts SSH (TCP `22`) **only** from your current public IPv4 (`/32`).
  - `App-A` and `App-B` accept SSH only from Bastion (`10.10.1.10/32`) and ICMP Echo Request (`ping`) only from each other's static private IP.
  - Uses **Windows OpenSSH ProxyJump (`ssh -J`)** so your private `.pem` key stays safely on your Windows laptop and is **never** copied to the Bastion Host.

---

## Folder Structure

```text
AWS-VPC-PEERING-MINI-PROJECT/
├── terraform/
│   ├── main.tf                    # Common locals and AWS caller identity check
│   ├── provider.tf                # Terraform & AWS provider configuration
│   ├── variables.tf               # Configurable inputs with CIDR/IP validations
│   ├── networking.tf              # VPCs, subnets, IGW, route tables, VPC peering
│   ├── security-groups.tf         # Least-privilege Security Groups
│   ├── ec2.tf                     # Bastion, App-A, and App-B EC2 instances
│   ├── outputs.tf                 # Resource IDs, IPs, and ready-to-run SSH commands
│   └── terraform.tfvars.example   # Template for your personal settings
├── documentation/
│   ├── Project_Report.md          # Complete 21-section college mini-project report
│   ├── Abstract.md                # Standalone project abstract
│   ├── Problem_Statement.md       # Standalone problem statement
│   ├── Implementation_Guide.md    # Beginner step-by-step setup & Tests 1-8
│   └── Troubleshooting.md         # Windows PowerShell & AWS troubleshooting guide
├── diagrams/
│   ├── AWS_Architecture_Diagram.svg  # High-resolution vector architecture diagram
│   └── AWS_Architecture_Diagram.md   # Mermaid diagram & traffic legend
├── screenshots/
│   └── README.md                  # Checklist of real AWS screenshots to capture
├── scripts/
│   ├── check-prerequisites.ps1    # Verifies PowerShell, SSH, Terraform, AWS CLI, IP
│   ├── test-connectivity.ps1      # Automated SSH ProxyJump & cross-VPC ping tests
│   └── ssh_config.example         # Windows OpenSSH (~/.ssh/config) template
├── .gitignore                     # Prevents committing keys, tfvars, or state files
└── README.md
```

---

## Prerequisites (Windows)

1. **AWS Account** (with IAM credentials configured locally; never put credentials in code).
2. **Windows PowerShell** (built into Windows 10/11).
3. **Windows OpenSSH Client** (built into Windows 10/11; check with `ssh -V`).
4. **Terraform** (`>= 1.5.0`) and **AWS CLI v2**.
5. **EC2 Key Pair (`.pem`)** created in region **`ap-southeast-2` (Sydney)**.

---

## Quick Start (Windows PowerShell)

### 1. Install Terraform & AWS CLI
```powershell
winget install Hashicorp.Terraform
winget install Amazon.AWSCLI
```
Restart PowerShell and verify:
```powershell
terraform version
aws --version
```

### 2. Configure AWS Credentials Securely
```powershell
aws configure
# Region: ap-southeast-2 | Output: json
aws sts get-caller-identity
```

### 3. Secure Your `.pem` Private Key Locally
```powershell
New-Item -ItemType Directory -Force -Path "$env:USERPROFILE\.ssh"
Move-Item "$env:USERPROFILE\Downloads\your-key.pem" "$env:USERPROFILE\.ssh\your-key.pem"
icacls "$env:USERPROFILE\.ssh\your-key.pem" /inheritance:r
icacls "$env:USERPROFILE\.ssh\your-key.pem" /grant:r "$($env:USERNAME):(R)"
```

### 4. Configure Variables
```powershell
cd terraform
Copy-Item terraform.tfvars.example terraform.tfvars
(Invoke-RestMethod -Uri "https://checkip.amazonaws.com").Trim() + "/32"
```
Edit `terraform/terraform.tfvars` with your `key_name` and `my_public_ip` (`<YOUR_IP>/32`).

### 5. Initialize, Validate, and Review Plan
```powershell
terraform init
terraform validate
terraform plan
```

### 6. Cost Awareness & Controlled Deployment
> **Important:** Do **not** deploy without reviewing the plan and understanding possible AWS costs (`t3.micro` Free Tier hours vs hourly EC2/EBS rates outside Free Tier). No NAT Gateway is created, saving ~$32/month.

To deploy when ready:
```powershell
# Optional: use -var="enable_peering_routes=false" first to observe Test 3 (pre-peering isolation)
terraform apply
```
Inspect outputs:
```powershell
terraform output
```

---

## Testing & Verification

Follow the complete step-by-step commands and expected outputs for **Tests 1 through 8** in [documentation/Implementation_Guide.md](./documentation/Implementation_Guide.md), or run the PowerShell test script:

```powershell
cd ..\scripts
.\test-connectivity.ps1 -BastionPublicIp "<BASTION_PUBLIC_IP>" -PemKeyPath "$env:USERPROFILE\.ssh\your-key.pem"
```

---

## Opening This Project in Google Antigravity

1. Open **Google Antigravity** (Antigravity 2.0 or Antigravity IDE).
2. Open/add the folder **`AWS-VPC-PEERING-MINI-PROJECT`** as your active workspace/project.
3. Inspect the Terraform files, diagrams, and documentation directly in the editor/chat, and use the terminal to run `terraform validate` and `terraform plan` safely before approving `terraform apply`.

---

## Cleanup (Mandatory After Testing!)

To avoid ongoing AWS charges after completing your lab and capturing screenshots:

```powershell
cd terraform
terraform destroy
```

Type `yes` after reviewing the destruction plan, and verify in the AWS Console (`ap-southeast-2`) that no EC2 instances remain running.

> **Security Reminder:** Never upload `.pem` keys, `.aws` credentials, `terraform.tfvars`, or `terraform.tfstate` files into any shared ZIP or public Git repository.
