# AWS Implementation Proof & Evidence Ledger

**Project Title:** Connecting Two Amazon Virtual Private Clouds Using VPC Peering  
**AWS Account ID:** `349319989962`  
**AWS Region:** Asia Pacific (Sydney) — `ap-southeast-2` (Availability Zone: `ap-southeast-2a`)  
**AMI Used:** `ami-00661ea457b6438b0` (Amazon Linux 2023 x86_64)  
**Instance Type:** `t3.micro`  
**Key Pair:** `vpc-peering-key`  

---

## 1. Existing `screenshots/` Folder Inspection

- **Folder Checked:** `screenshots/`
- **Files Present:** `README.md`, `AWS_Implementation_Proof.md`, plus **`7` actual captured screenshots** (`01`–`07` below).
- **Recorded Live Deployments:**
  - **Run 1 (Verified & Cleaned Up):** `vpc-0925d4f3a79c7f24e` (`ewb-vpc-a`), `vpc-03b49f8245c9b6f27` (`ewb-vpc-b`), `pcx-0dbf5a2aa479aa2df` (`active` during tests, later `Deleted`), `igw-0f1dcc48904aa912f`, `i-0d0b9fcdc0e03714f` (`10.10.1.10`, public `32.236.240.169`), `i-09c7701f2f427600a` (`10.10.2.10`), `i-04cd35c6737d771aa` (`10.20.1.10`) — verified via `test-connectivity.ps1` (`[Test 1]`, `[Test 2]`, `[Test 5]`, `[Test 6]`, `[Test 7]` all `PASSED`), then destroyed cleanly (`04`, `05`, `07`).
  - **Run 2 (Current Active Deployment Shown in `02_terraform_apply_outputs_active.png`):** `vpc-05198c554980e47bf` (`ewb-vpc-a`), `vpc-0798e7cd46c2b1277` (`ewb-vpc-b`), `subnet-0662fd3f8c44556a2` (Public A), `subnet-0a481e229e03e9523` (Private A), `subnet-05c103fd1e519ac10` (Private B), `igw-038ffb5332e515a6e`, `pcx-05d7d054c1e1bde38` (`active`), Bastion public IP `54.252.145.223` (`10.10.1.10`), App-A `10.10.2.10`, App-B `10.20.1.10`.

---

## 2. Saved Screenshots Currently in `screenshots/`

| Screenshot Name | What the Screenshot Demonstrates | AWS Resource / Instance Involved | Test Purpose | Actual Result (Observed) | Status |
|---|---|---|---|---|---|
| `01_terraform_plan_pre_peering_apply.png` | PowerShell checking current public IP (`157.51.26.36/32`) and starting `terraform apply -var="enable_peering_routes=false"` with AMI `ami-00661ea457b6438b0` and `t3.micro` | Account `349319989962`, `aws_instance.app_a` (`10.10.2.10`, `vpc-peering-key`) | Pre-peering deployment setup for Test 3 | Command executed cleanly; `aws_caller_identity` (`349319989962`) & `aws_ami` (`ami-00661ea457b6438b0`) resolved | **PASS** *(Saved)* |
| `02_terraform_apply_outputs_active.png` | `Apply complete! Resources: 3 added, 0 changed, 0 destroyed.` and full `terraform output` with `peering_routes_enabled = true` | `vpc-05198c554980e47bf`, `vpc-0798e7cd46c2b1277`, `subnet-0662fd3f8c44556a2`, `subnet-0a481e229e03e9523`, `subnet-05c103fd1e519ac10`, `igw-038ffb5332e515a6e`, `pcx-05d7d054c1e1bde38` (`active`), Bastion `54.252.145.223` / `10.10.1.10`, App-A `10.10.2.10`, App-B `10.20.1.10` | **Test 4 & Provisioning Proof:** Confirm active VPCs, subnets, IGW, active peering, and exact private IPs | All outputs verified (`vpc_peering_status = "active"`, `peering_routes_enabled = true`) | **PASS** *(Saved)* |
| `03_aws_console_vpcs_overview.png` | AWS Console **VPC -> Your VPCs** view in `ap-southeast-2` (captured after Run 1 destroy; shows `VPC-A` `vpc-0fb0de8fa6ca7af93`, `VPC-B` `vpc-0c3ffb3e362be260f`, default `vpc-09bdf673784bb0787`) | `ap-southeast-2` VPC Console | Confirm `ewb-vpc-a` / `ewb-vpc-b` from Run 1 were removed cleanly on destroy *(active `ewb-vpc-a`/`ewb-vpc-b` console shot still needed during Run 2)* | Shows post-destroy VPC list without `ewb-vpc-a`/`ewb-vpc-b` | **PASS** *(Post-destroy Console view saved; active `ewb-*` VPC/Subnet/RT shots `PENDING`)* |
| `04_cleanup_ec2_instances_terminated.jpg` | AWS Console **EC2 -> Instances** showing all 3 Run 1 Terraform instances (`ewb-app-b` `i-04cd35c6737d771aa`, `ewb-bastion-host` `i-0d0b9fcdc0e03714f`, `ewb-app-a` `i-09c7701f2f427600a`) in `Terminated` state | `i-0d0b9fcdc0e03714f`, `i-09c7701f2f427600a`, `i-04cd35c6737d771aa` | **Cleanup Proof (EC2):** Verify Terraform EC2 instances terminated after `terraform destroy` | All 3 `ewb-*` instances show **`Terminated`** *(note: older manual `App-B` `i-0452922bbbce2235b` shown `Running`)* | **PASS** *(Cleanup EC2 proof saved)* |
| `05_cleanup_vpc_peering_deleted.jpg` | AWS Console **VPC -> Peering connections** showing Run 1 `ewb-vpc-a-to-vpc-b-peering` (`pcx-0dbf5a2aa479aa2df`) in `Deleted` state | `pcx-0dbf5a2aa479aa2df` (`vpc-0925d4f3a79c7f24e` <-> `vpc-03b49f8245c9b6f27`) | **Cleanup Proof (Peering):** Verify Run 1 VPC peering deleted on destroy | Status shows **`Deleted`** *(active `pcx-05d7d054c1e1bde38` Console shot still `PENDING`)* | **PASS** *(Cleanup Peering proof saved)* |
| `06_aws_console_security_groups_overview.jpg` | AWS Console **EC2 -> Security Groups** view in `ap-southeast-2` (captured after Run 1 destroy; shows `SG-Bastion`, `SG-App-A`, `SG-App-B`) | `ap-southeast-2` Security Groups Console | Confirm Run 1 `ewb-*-sg` groups removed on destroy *(active `ewb-bastion-sg`, `ewb-app-a-sg`, `ewb-app-b-sg` inbound rules shot still needed)* | Post-destroy SG list verified | **PASS** *(Post-destroy SG view saved; active inbound rules shot `PENDING`)* |
| `07_cleanup_terraform_destroy_output.png` | PowerShell `terraform destroy` completion (`Destroy complete!`) destroying Run 1 IGW, EC2 instances, subnets, SGs, and VPCs | `igw-0f1dcc48904aa912f`, `i-09c7701f2f427600a`, `i-0d0b9fcdc0e03714f`, `i-04cd35c6737d771aa`, `vpc-0925d4f3a79c7f24e`, `vpc-03b49f8245c9b6f27`, `subnet-082aad0ff04e01831`, `subnet-051f425f83feb1943`, `subnet-05225550a1bbaeec3`, `sg-0f360bf4c55fd39b5`, `sg-0547180e79016e5c1`, `sg-0f7696834af9bde1e` | **Cleanup Proof (CLI):** Verify full Terraform teardown per workbook cost protection | **`Destroy complete!`** confirmed in PowerShell | **PASS** *(Saved)* |

---

## 3. Remaining Pending Evidence to Capture (While Run 2 `54.252.145.223` Is Active)

| Screenshot Name | What the Screenshot Demonstrates | AWS Resource / Instance Involved | Test Purpose | Actual Result (Observed So Far) | Status |
|---|---|---|---|---|---|
| `08_active_aws_console_vpcs_subnets_igw_rt_sgs_peering.png` *(or separate Console shots)* | Active Run 2 AWS Console views (`ewb-vpc-a` `vpc-05198c554980e47bf`, `ewb-vpc-b` `vpc-0798e7cd46c2b1277`, 3 subnets, `igw-038ffb5332e515a6e`, 3 route tables + associations, 3 `Running` EC2 instances, `pcx-05d7d054c1e1bde38` `Active`, and inbound rules of `ewb-*-sg`) | Run 2 resources (`vpc-05198c554980e47bf`, `vpc-0798e7cd46c2b1277`, `pcx-05d7d054c1e1bde38`, etc.) | Visual AWS Console proof of active `ewb-*` resources & Security Group inbound rules | Resources active in `02_terraform_apply_outputs_active.png`; Console screenshots not yet saved | **PENDING** |
| `09_test_pre_peering_fail.png` | `ssh app-a "ping -c 4 10.20.1.10"` while `enable_peering_routes = false` showing `100% packet loss` | `ewb-app-a` (`10.10.2.10`) -> `ewb-app-b` (`10.20.1.10`) | **Test 3:** Confirm no replies before peering routes exist | Failure ping screenshot not yet captured | **PENDING** |
| `10_test_connectivity_all_passed.png` | `.\test-connectivity.ps1 -BastionPublicIp "54.252.145.223" -PemKeyPath "$env:USERPROFILE\.ssh\vpc-peering-key.pem"` showing `[Test 1]`, `[Test 2]`, `[Test 5]`, `[Test 7]`, and `[Test 6]` all `PASSED` | Bastion `54.252.145.223` / `10.10.1.10`, App-A `10.10.2.10`, App-B `10.20.1.10`, `pcx-05d7d054c1e1bde38` | **Tests 1, 2, 5, 6, 7:** Prove Bastion SSH, ProxyJump to App-A & App-B, and bidirectional private ping (`0%` loss) | Observed live in Run 1 (`0%` loss, `avg 0.310 ms` / `0.184 ms`); Run 2 terminal screenshot not yet saved | **PENDING** *(Run 1 PASSED; screenshot missing)* |
| `11_test_controlled_icmp_block_and_restore.png` | `ping -c 4 10.20.1.10` blocked (`100% packet loss`) after removing ICMP rule from `ewb-app-b-sg`, followed by `0% packet loss` after restoring via `terraform apply` | `ewb-app-a` (`10.10.2.10`) -> `ewb-app-b-sg` -> `ewb-app-b` (`10.20.1.10`) | **Test 8:** Prove Security Group ICMP enforcement & recovery | Controlled block + restore screenshot not yet captured | **PENDING** |
