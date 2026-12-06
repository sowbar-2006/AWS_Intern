# Troubleshooting Guide (Windows PowerShell & AWS VPC Peering)

This guide covers the most common errors beginners face during AWS VPC Peering labs on Windows, why they happen, and exact PowerShell / AWS fixes.

---

## 1. Difference Between Windows Command Prompt (`cmd.exe`) and Windows PowerShell

| Feature | Command Prompt (`cmd.exe`) | Windows PowerShell (`powershell.exe` / `pwsh`) |
|---|---|---|
| **Prompt Style** | `C:\Users\Name>` | `PS C:\Users\Name>` |
| **Environment Variables** | Uses `%USERPROFILE%` (e.g., `%USERPROFILE%\.ssh\key.pem`) | Uses `$env:USERPROFILE` (e.g., `"$env:USERPROFILE\.ssh\key.pem"`) |
| **Command Chaining** | `&&` works | In Windows PowerShell 5.1, `&&` is **invalid**; use `;` or separate lines! (PowerShell 7+ supports `&&`.) |
| **Web / IP Lookup** | Needs `curl` | Built-in `Invoke-RestMethod` |
| **Line Continuation** | Caret `^` | Backtick `` ` `` |

> **Rule for this project:** Always open **Windows PowerShell** (not Command Prompt) when running the commands in this guide.

---

## 2. Common SSH & Networking Errors

### Error 1: `ssh: connect to host <IP> port 22: Connection timed out`
**What it means:** Your laptop sent a TCP packet to port 22, and no response came back at all. A firewall or route is dropping the packet silently.

**Causes & Fixes:**
1. **Your public IP changed:** Home broadband / mobile hotspots change public IPs often.
   - Check your current IP in PowerShell:
     ```powershell
     (Invoke-RestMethod -Uri "https://checkip.amazonaws.com").Trim() + "/32"
     ```
   - Update `my_public_ip` in `terraform/terraform.tfvars` and run `terraform apply` (after reviewing the plan).
2. **Bastion Security Group missing your `/32` IP:** Confirm `ewb-bastion-sg` inbound rule allows TCP `22` from `<your-ip>/32`.
3. **Missing Internet Gateway or Public Route:** Verify `ewb-public-rt-a` has `0.0.0.0/0 -> ewb-vpc-a-igw` and is associated with `ewb-public-subnet-a`.
4. **College / Corporate Wi-Fi blocks port 22:** Some campus networks block outbound SSH port 22. Test using a mobile hotspot if needed (remember to update `my_public_ip`!).
5. **For App-A / App-B ProxyJump timeout:** Verify `ewb-app-a-sg` and `ewb-app-b-sg` allow TCP `22` from `10.10.1.10/32`, and verify peering routes exist in `ewb-public-rt-a` (`10.20.0.0/16 -> pcx-...`) and `ewb-private-rt-b` (`10.10.0.0/16 -> pcx-...`).

---

### Error 2: `ssh: connect to host <IP> port 22: Connection refused`
**What it means:** The packet reached the server, and the server actively rejected it.

**Causes & Fixes:**
1. **EC2 instance is still booting:** Wait 30–60 seconds after `terraform apply` and retry.
2. **Wrong IP address or username:** Make sure you used Bastion's **Public IP** (not `10.10.1.10` directly from Windows) and username `ec2-user`.
3. **SSHD stopped on the EC2 instance:** Reboot the instance from AWS EC2 Console.

---

### Error 3: `Permission denied (publickey)` or `WARNING: UNPROTECTED PRIVATE KEY FILE!`
**What it means:** Either Windows file permissions on your `.pem` key are too open (so OpenSSH refuses to use it), or you used the wrong key / wrong Linux username.

**Fix A — Lock down `.pem` permissions in PowerShell:**
```powershell
$pem = "$env:USERPROFILE\.ssh\your-key.pem"
icacls $pem /inheritance:r
icacls $pem /grant:r "$($env:USERNAME):(R)"
```
*(In `icacls`, `/inheritance:r` removes inherited permissions from other users, and `/grant:r "$($env:USERNAME):(R)"` grants read-only access solely to your Windows user.)*

**Fix B — Check username and key pair:**
- Amazon Linux uses username **`ec2-user`** (not `ubuntu` or `root`).
- Confirm `key_name` in `terraform.tfvars` matches the exact EC2 Key Pair attached to the instances.

---

### Error 4: `SCP connection failed` / `scp: ... Connection closed`
**Why this happens in beginner labs:**
1. Students try `scp file.txt ec2-user@10.10.2.10:/home/ec2-user/` directly from Windows—which fails because `10.10.2.10` is a **private IP** with no internet route.
2. Students try to copy `.pem` onto Bastion (which you must **never** do for security!).

**Correct Fix:** If you ever need to copy a non-secret file to a private server, use `scp -J` (ProxyJump) from Windows:
```powershell
scp -i "$env:USERPROFILE\.ssh\your-key.pem" -J ec2-user@<BASTION_PUBLIC_IP> .\sample.txt ec2-user@10.10.2.10:/tmp/
```

---

### Error 5: Incorrect Security Group Rules
**Symptoms:** SSH works to Bastion, or SSH works to App-A, but `ping` fails or SSH to App-B fails.

**Checklist:**
- **Bastion (`ewb-bastion-sg`):** Inbound TCP `22` from `<My_Public_IP>/32` (never `0.0.0.0/0`).
- **App-A (`ewb-app-a-sg`):**
  - Inbound TCP `22` from `10.10.1.10/32` (Bastion private IP).
  - Inbound ICMP **Echo Request** (Type `8`, Code `-1`) from `10.20.1.10/32` (App-B private IP).
- **App-B (`ewb-app-b-sg`):**
  - Inbound TCP `22` from `10.10.1.10/32` (Bastion private IP).
  - Inbound ICMP **Echo Request** (Type `8`, Code `-1`) from `10.10.2.10/32` (App-A private IP).
- **Common mistake:** Selecting `ICMP Echo Reply` instead of `ICMP Echo Request`, or entering `10.10.2.10/24` (invalid host CIDR) instead of `10.10.2.10/32`.

---

### Error 6: Incorrect Route Table Configuration
**Symptoms:** VPC Peering status is `Active`, Security Groups are correct, yet `ping` between App-A and App-B gets `100% packet loss`, or Bastion cannot SSH to App-B.

**Check all 3 Route Tables in AWS Console -> VPC -> Route Tables:**
1. `ewb-public-rt-a` (associated with Public Subnet A `10.10.1.0/24`):
   - `10.10.0.0/16` -> `local`
   - `10.20.0.0/16` -> `pcx-...` *(Forgot this? Bastion cannot SSH to App-B!)*
   - `0.0.0.0/0` -> `ewb-vpc-a-igw`
2. `ewb-private-rt-a` (associated with Private Subnet A `10.10.2.0/24`):
   - `10.10.0.0/16` -> `local`
   - `10.20.0.0/16` -> `pcx-...`
   - *(Must NOT have `0.0.0.0/0`)*
3. `ewb-private-rt-b` (associated with Private Subnet B `10.20.1.0/24`):
   - `10.20.0.0/16` -> `local`
   - `10.10.0.0/16` -> `pcx-...` *(Forgot this? Return traffic from App-B to VPC A drops!)*
   - *(Must NOT have `0.0.0.0/0`)*

---

### Error 7: VPC Peering Connection Stuck in `Pending Acceptance`
**Why it happens:** If created manually in the AWS Console (or across accounts), a VPC Peering connection starts in `Pending Acceptance` state until the accepter VPC accepts it.
- **In our Terraform code:** `auto_accept = true` is set because both VPCs are in the same AWS account and region.
- **If created manually in Console:** Go to **VPC -> Peering connections**, select the peering connection, click **Actions -> Accept request**. Traffic will NOT flow until the status turns **Active**.

---

### Error 8: Incorrect Private IP Addresses
**Symptoms:** Security Groups reference `10.10.1.10/32`, `10.10.2.10/32`, or `10.20.1.10/32`, but EC2 received a random IP like `10.10.2.47`.
- **Cause:** Launching an instance without specifying the static private IP (`private_ip` in Terraform or Network Interfaces -> Primary IP in AWS Console).
- **Fix:** Our `terraform/ec2.tf` explicitly assigns `10.10.1.10`, `10.10.2.10`, and `10.20.1.10`. Verify with `terraform output`.

---

### Error 9: Internet Gateway Configuration Problems
**Symptoms:** Cannot SSH to Bastion even with correct Security Group.
**Checklist:**
1. Confirm `ewb-vpc-a-igw` is **Attached** to `ewb-vpc-a` (not `Detached`).
2. Confirm `ewb-public-rt-a` has `0.0.0.0/0 -> ewb-vpc-a-igw`.
3. Confirm `ewb-public-subnet-a` is **explicitly associated** with `ewb-public-rt-a`.
4. Confirm `ewb-vpc-b` has **NO** Internet Gateway.

---

### Error 10: PowerShell Command Errors
1. **`&&` token error (`The token '&&' is not a valid statement separator`):**
   - Windows PowerShell 5.1 does not support `&&`. Run commands on separate lines or separate with `;`.
2. **Wrong path / quotes with spaces (e.g., `C:\Users\First Last\.ssh\key.pem`):**
   - Always wrap file paths in double quotes: `"$env:USERPROFILE\.ssh\my-key.pem"`.
3. **`Running scripts is disabled on this system` (`ExecutionPolicy` error):**
   - Temporarily allow the script in your current PowerShell window only:
     ```powershell
     Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass
     ```
4. **`terraform` or `aws` is not recognized as the name of a cmdlet:**
   - Close and reopen PowerShell after installing Terraform / AWS CLI so Windows reloads the `PATH` environment variable.
