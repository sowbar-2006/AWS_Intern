# Beginner-Friendly Step-by-Step Implementation Guide (Windows PowerShell)

Welcome! This guide assumes you have **never** used AWS, Terraform, Linux, or SSH before. Every concept and command is explained in plain English.

---

## 1. Key Concepts in Simple Language

- **AWS Region (`ap-southeast-2`):** The physical data center location where your cloud servers live (`ap-southeast-2` is Sydney, Australia).
- **Amazon VPC (Virtual Private Cloud):** Your own private, isolated virtual network inside AWS—like having your own private office building.
  - `ewb-vpc-a` (`10.10.0.0/16`) and `ewb-vpc-b` (`10.20.0.0/16`) are two separate buildings.
- **Subnet:** A smaller room inside a VPC.
  - **Public Subnet (`10.10.1.0/24`):** Connected to the Internet Gateway so you can enter from the outside.
  - **Private Subnet (`10.10.2.0/24` and `10.20.1.0/24`):** Has no door to the public internet.
- **Internet Gateway (IGW):** The front door between VPC A and the public internet. VPC B has **no** Internet Gateway.
- **Route Table:** A GPS map attached to each subnet telling network traffic where to go (e.g., send `0.0.0.0/0` to IGW, or send `10.20.0.0/16` across VPC Peering).
- **Security Group:** A virtual firewall guarding each EC2 server (checks allowed ports like SSH `22` and `ICMP` ping).
- **Bastion Host (`10.10.1.10`):** A secure "jump box" inside the public subnet. You SSH into Bastion first, and from there jump into private servers (`App-A` and `App-B`).
- **VPC Peering:** A private AWS network cable directly linking VPC A and VPC B so `App-A` and `App-B` talk using private IPs without touching the public internet.
- **Terraform:** A tool that reads `.tf` text files and builds (and later deletes) your AWS setup automatically.

---

## 2. Cost Warning (Read Before Deploying!)

This project is designed to be **as close to Free Tier / zero cost as possible**, with **no NAT Gateway** (which alone costs ~$32/month). However, you should still understand possible AWS charges:
- **EC2 (`t3.micro`):** Eligible for the AWS Free Tier in `ap-southeast-2` (up to 750 hours/month in eligible accounts). Outside Free Tier in `ap-southeast-2`, a `t3.micro` costs roughly ~$0.0132/hour per instance (~$0.040/hour for 3 instances).
- **EBS Storage:** Each Amazon Linux 2023 instance attaches a small root EBS volume (~30 GB gp3 if default). Within Free Tier, 30 GB EBS is covered; outside Free Tier, 3 x 30 GB costs roughly ~$0.096/GB-month pro-rated by the hour.
- **VPC, Subnets, Route Tables, Internet Gateway, Security Groups, VPC Peering setup:** Free to create. Same-AZ private traffic over VPC Peering has no extra per-GB charge; cross-AZ traffic would cost $0.01/GB (our Terraform puts all subnets in `ap-southeast-2a`).
- **Golden Rule:** Run `terraform destroy` right after finishing your tests and screenshots so your bill stays near zero!

---

## 3. Windows Setup (PowerShell)

> Always use **Windows PowerShell**, not `cmd.exe`.

### Step 3.1: Install Terraform and AWS CLI
Open **Windows PowerShell** and run:

```powershell
winget install Hashicorp.Terraform
winget install Amazon.AWSCLI
```

**Close and reopen PowerShell**, then verify installations:

```powershell
terraform version
aws --version
```

### Step 3.2: Configure AWS Credentials Securely
1. Log in to your **AWS Console** -> **IAM** -> **Users** -> create/select a user with programmatic access (Access Key ID & Secret Access Key).
2. In PowerShell, run:
   ```powershell
   aws configure
   ```
   Enter:
   - **AWS Access Key ID:** *(paste yours)*
   - **AWS Secret Access Key:** *(paste yours)*
   - **Default region name:** `ap-southeast-2`
   - **Default output format:** `json`
3. Verify your login works:
   ```powershell
   aws sts get-caller-identity
   ```
   > **Security Rule:** Never paste your AWS keys inside `.tf` files or upload them anywhere.

### Step 3.3: Create, Download, and Secure Your EC2 Key Pair (`.pem`)
1. Open **AWS Console** -> select region **Asia Pacific (Sydney) `ap-southeast-2`** (top-right).
2. Go to **EC2** -> **Network & Security** -> **Key Pairs** -> **Create key pair**.
3. Name: e.g. `vpc-peering-key`, Key pair type: **RSA**, Private key file format: **`.pem`**.
4. Move the downloaded `.pem` file into `C:\Users\<YourUsername>\.ssh\` using PowerShell:
   ```powershell
   New-Item -ItemType Directory -Force -Path "$env:USERPROFILE\.ssh"
   Move-Item "$env:USERPROFILE\Downloads\vpc-peering-key.pem" "$env:USERPROFILE\.ssh\vpc-peering-key.pem"
   ```
5. Lock file permissions (Windows OpenSSH rejects `.pem` files readable by other users):
   ```powershell
   $pem = "$env:USERPROFILE\.ssh\vpc-peering-key.pem"
   icacls $pem /inheritance:r
   icacls $pem /grant:r "$($env:USERNAME):(R)"
   ```

---

## 4. Open and Use the Project in Google Antigravity

1. Open **Google Antigravity** (either **Antigravity 2.0** desktop app or **Antigravity IDE**).
2. Select **Open Folder / Workspace** (in Antigravity 2.0, go to **Projects** in the left sidebar and add/select the folder) and choose:
   `AWS-VPC-PEERING-MINI-PROJECT`
3. You can browse all Terraform files (`terraform/`), docs (`documentation/`), and scripts (`scripts/`) in one place.
4. Use the chat panel or integrated terminal to inspect files, ask questions about any Terraform block, or run `terraform validate` and `terraform plan`.
5. **Safety Habit:** Never auto-approve `terraform apply` or `terraform destroy` without carefully reviewing the Terraform plan first.

---

## 5. Prepare Terraform Variables (`terraform.tfvars`)

Navigate to the `terraform` folder in PowerShell:

```powershell
cd path\to\AWS-VPC-PEERING-MINI-PROJECT\terraform
Copy-Item terraform.tfvars.example terraform.tfvars
```

Find your current public IPv4 address:

```powershell
(Invoke-RestMethod -Uri "https://checkip.amazonaws.com").Trim() + "/32"
```

Open `terraform/terraform.tfvars` and set:
- `key_name = "vpc-peering-key"` *(without `.pem`)*
- `my_public_ip = "<YOUR_PUBLIC_IP>/32"` *(never `0.0.0.0/0`)*

*(Optional)* Run our prerequisites check script:

```powershell
..\scripts\check-prerequisites.ps1 -PemKeyPath "$env:USERPROFILE\.ssh\vpc-peering-key.pem"
```

---

## 6. Initialize, Validate, Plan, and Apply Terraform

1. **Initialize Terraform** (downloads the AWS provider plugin):
   ```powershell
   terraform init
   ```
2. **Validate syntax and configuration**:
   ```powershell
   terraform validate
   ```
   Expected output: `Success! The configuration is valid.`
3. **Preview what Terraform will create** (makes zero changes in AWS):
   ```powershell
   terraform plan
   ```
4. **Provision the infrastructure** (only when you are ready and approve the plan):
   - **Tip for Test 3 (Pre-Peering Isolation Test):** If you want to observe Test 3 *before* peering routes exist, deploy first with peering routes disabled:
     ```powershell
     terraform apply -var="enable_peering_routes=false"
     ```
     Type `yes` when prompted. After completing Tests 1, 2, and 3, run:
     ```powershell
     terraform apply -var="enable_peering_routes=true"
     ```
     (Or simply run `terraform apply` directly to create everything at once!)
5. **View created IPs and ready-to-use SSH commands**:
   ```powershell
   terraform output
   ```

---

## 7. Windows SSH & ProxyJump Configuration (Without Copying `.pem` to Bastion!)

> **CRITICAL SECURITY RULE:** **Never** copy your `.pem` key onto the Bastion Host. If someone compromises Bastion, they would steal your key. Instead, **SSH ProxyJump (`-J`)** keeps the `.pem` key on your Windows laptop and forwards the authentication securely through the Bastion tunnel.

### Option A: Direct Command-Line ProxyJump
- Connect to Bastion:
  ```powershell
  ssh -i "$env:USERPROFILE\.ssh\vpc-peering-key.pem" ec2-user@<BASTION_PUBLIC_IP>
  ```
- Connect directly to **App-A (`10.10.2.10`)** through Bastion:
  ```powershell
  ssh -i "$env:USERPROFILE\.ssh\vpc-peering-key.pem" -J ec2-user@<BASTION_PUBLIC_IP> ec2-user@10.10.2.10
  ```
- Connect directly to **App-B (`10.20.1.10`)** through Bastion:
  ```powershell
  ssh -i "$env:USERPROFILE\.ssh\vpc-peering-key.pem" -J ec2-user@<BASTION_PUBLIC_IP> ec2-user@10.20.1.10
  ```

### Option B: Clean Windows `~/.ssh/config` File
Copy `scripts/ssh_config.example` to `C:\Users\<YourUsername>\.ssh\config` (no file extension) and replace `<BASTION_PUBLIC_IP>` and `<YOUR_PEM_FILE_NAME>`. Then you can simply type:
```powershell
ssh bastion
ssh app-a
ssh app-b
```

---

## 8. Step-by-Step Connectivity Testing (Tests 1 through 8)

> Wait 60 seconds after `terraform apply` so EC2 instances finish booting.

### Test 1: Check SSH Connectivity from Windows to Bastion
**Command (PowerShell):**
```powershell
ssh -i "$env:USERPROFILE\.ssh\vpc-peering-key.pem" ec2-user@<BASTION_PUBLIC_IP>
```
**Expected Output:**
```text
   ,     #_
   ~\_  ####_        Amazon Linux 2023
  ~~  \_#####\
  ~~     \###|
  ~~       \#/ ___   https://aws.amazon.com/linux/amazon-linux-2023
   ~~       V~' '->
    ~~~         /
      ~~._.   _/
         _/ _/
       _/m/'
[ec2-user@ip-10-10-1-10 ~]$
```
Verify private IP on Bastion: `hostname -I` -> `10.10.1.10`.
**Why it works:** VPC A has an Internet Gateway, `ewb-public-rt-a` routes `0.0.0.0/0` to it, and `ewb-bastion-sg` allows TCP 22 from your `/32` public IP.
Type `exit` to return to Windows PowerShell.

---

### Test 2: Connect from Windows to App-A Through Bastion (ProxyJump)
**Command (PowerShell):**
```powershell
ssh -i "$env:USERPROFILE\.ssh\vpc-peering-key.pem" -J ec2-user@<BASTION_PUBLIC_IP> ec2-user@10.10.2.10
```
**Expected Output:**
You land on `[ec2-user@ip-10-10-2-10 ~]$`. Run `hostname -I` -> `10.10.2.10`.
**Why it works:** Your Windows SSH client opens an encrypted tunnel to Bastion (`10.10.1.10`), then forwards the connection inside VPC A (`10.10.0.0/16` local route) to App-A (`10.10.2.10`), whose Security Group allows TCP 22 from `10.10.1.10/32`.

---

### Test 3: Test Communication from App-A to App-B BEFORE Peering Routes
*(Run while `enable_peering_routes = false`, or before peering routes are added in AWS Console.)*

**Command (inside App-A SSH session):**
```bash
ping -c 4 10.20.1.10
```
**Expected Output:**
```text
PING 10.20.1.10 (10.20.1.10) 56(84) bytes of data.

--- 10.20.1.10 ping statistics ---
4 packets transmitted, 0 received, 100% packet loss, time 3076ms
```
**Why it fails (Expected):** Without a route for `10.20.0.0/16` pointing to the VPC Peering Connection in `ewb-private-rt-a` (and return route in `ewb-private-rt-b`), VPC A does not know how to reach VPC B's IP range, so packets are dropped.

Type `exit` to return to PowerShell.

---

### Test 4: Establish VPC Peering and Configure Routes
**Command (PowerShell inside `terraform/`):**
```powershell
terraform apply -var="enable_peering_routes=true"
```
Verify in AWS Console (**VPC -> Peering connections** -> status `Active`; **VPC -> Route Tables** -> `10.20.0.0/16 -> pcx-...` in VPC A route tables and `10.10.0.0/16 -> pcx-...` in VPC B route table).

---

### Test 5: Ping App-B from App-A (After Peering)
Reconnect to App-A:
```powershell
ssh -i "$env:USERPROFILE\.ssh\vpc-peering-key.pem" -J ec2-user@<BASTION_PUBLIC_IP> ec2-user@10.10.2.10
```
**Command (inside App-A):**
```bash
ping -c 4 10.20.1.10
```
**Expected Output:**
```text
PING 10.20.1.10 (10.20.1.10) 56(84) bytes of data.
64 bytes from 10.20.1.10: icmp_seq=1 ttl=127 time=0.612 ms
64 bytes from 10.20.1.10: icmp_seq=2 ttl=127 time=0.580 ms
64 bytes from 10.20.1.10: icmp_seq=3 ttl=127 time=0.594 ms
64 bytes from 10.20.1.10: icmp_seq=4 ttl=127 time=0.589 ms

--- 10.20.1.10 ping statistics ---
4 packets transmitted, 4 received, 0% packet loss, time 3051ms
```
**Why it works:** `ewb-private-rt-a` sends `10.20.1.10` across `pcx-...`, `ewb-app-b-sg` allows ICMP Echo Request from `10.10.2.10/32`, and `ewb-private-rt-b` sends the reply back across `pcx-...`.

Type `exit` to return to PowerShell.

---

### Test 6 & Test 7: SSH Access to App-B Through Bastion & Ping App-A from App-B
**Test 7 Command (PowerShell):**
```powershell
ssh -i "$env:USERPROFILE\.ssh\vpc-peering-key.pem" -J ec2-user@<BASTION_PUBLIC_IP> ec2-user@10.20.1.10
```
**Expected Output (Test 7):**
Prompt shows `[ec2-user@ip-10-20-1-10 ~]$` (confirm with `hostname -I` -> `10.20.1.10`).
**Why Test 7 works:** `ewb-public-rt-a` has a peering route for `10.20.0.0/16 -> pcx-...`, `ewb-app-b-sg` permits TCP 22 from Bastion (`10.10.1.10/32`), and `ewb-private-rt-b` routes return traffic back to `10.10.0.0/16 -> pcx-...`.

**Test 6 Command (inside App-B):**
```bash
ping -c 4 10.10.2.10
```
**Expected Output (Test 6):**
```text
4 packets transmitted, 4 received, 0% packet loss
```
**Why Test 6 works:** `ewb-private-rt-b` sends packets for `10.10.2.10` across VPC Peering, and `ewb-app-a-sg` permits ICMP Echo Request from `10.20.1.10/32`.

---

### Test 8: Temporarily Remove ICMP Security Rule, Observe Block, Then Restore
This proves Security Groups actively enforce least-privilege firewall rules even when VPC Peering routes are working.

1. In **AWS Console** -> **EC2** -> **Security Groups** -> select **`ewb-app-b-sg`** -> **Inbound rules** -> **Edit inbound rules**.
2. **Delete** the rule: `Custom ICMP - IPv4 | Echo Request | 10.10.2.10/32` -> **Save rules**.
3. On **App-A** (`10.10.2.10`), run:
   ```bash
   ping -c 4 10.20.1.10
   ```
   **Expected Output (Blocked):**
   `4 packets transmitted, 0 received, 100% packet loss`
   **Why:** Routing is still intact, but `ewb-app-b-sg` drops incoming ICMP Echo Requests from `10.10.2.10/32`.
4. **Restore the rule:** Re-add `Custom ICMP - IPv4 | Echo Request | 10.10.2.10/32` to `ewb-app-b-sg` -> **Save rules** (or run `terraform apply` to let Terraform restore the exact rule!).
5. On **App-A**, run `ping -c 4 10.20.1.10` again.
   **Expected Output (Restored):**
   `4 packets transmitted, 4 received, 0% packet loss`.

*(Tip: You can also run `..\scripts\test-connectivity.ps1` from PowerShell to automate Tests 1, 2, 5, 6, and 7 in one run!)*

---

## 9. Safe Resource Cleanup (Avoid Ongoing Charges!)

Once you finish all tests and save your screenshots:

```powershell
cd path\to\AWS-VPC-PEERING-MINI-PROJECT\terraform
terraform destroy
```

Review the list of resources to be destroyed and type `yes`. Verify in the AWS Console (`ap-southeast-2`) that **0 running EC2 instances** remain.
