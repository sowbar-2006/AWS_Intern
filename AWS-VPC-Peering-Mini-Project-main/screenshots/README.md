# Screenshots Capture Guide (For College Report Submission)

> **Important:** Do **not** fabricate or use sample screenshots in your college submission. Capture these real screenshots from **your own AWS Management Console** (`ap-southeast-2` Sydney) and **Windows PowerShell** after running `terraform apply`.

Save each screenshot inside this `screenshots/` folder using the suggested filename below so you can embed them cleanly into `documentation/Project_Report.md` or your Word/PDF document.

---

## Required AWS Console & Terminal Screenshots

| # | Suggested Filename | What to Capture | Test / Section |
|---|---|---|---|
| 1 | `01_terraform_apply_output.png` | Windows PowerShell showing `terraform apply` completion and `terraform output` values (VPC IDs, Peering ID, Bastion Public IP). | Infrastructure Provisioning |
| 2 | `02_vpcs_and_subnets.png` | AWS Console -> **VPC** -> **Your VPCs** & **Subnets** showing `ewb-vpc-a` (`10.10.0.0/16`), `ewb-vpc-b` (`10.20.0.0/16`), `10.10.1.0/24`, `10.10.2.0/24`, and `10.20.1.0/24`. | VPC Configuration |
| 3 | `03_ec2_instances_private_ips.png` | AWS Console -> **EC2** -> **Instances** showing `ewb-bastion-host` (`10.10.1.10`), `ewb-app-a` (`10.10.2.10`), and `ewb-app-b` (`10.20.1.10`) in `Running` state (App-A and App-B must show `-` for Public IPv4). | EC2 Configuration |
| 4 | `04_security_groups.png` | AWS Console -> **Security Groups** inbound rules for `ewb-bastion-sg` (your IP `/32`), `ewb-app-a-sg`, and `ewb-app-b-sg`. | Security Configuration |
| 5 | `05_test1_test2_ssh_bastion_app_a.png` | PowerShell terminal showing **Test 1** (SSH to Bastion) and **Test 2** (ProxyJump SSH to App-A `10.10.2.10`). | Tests 1 & 2 |
| 6 | `06_test3_pre_peering_ping_fail.png` | PowerShell/SSH session on App-A running `ping -c 4 10.20.1.10` **before** peering routes are added (showing `100% packet loss`). | Test 3 |
| 7 | `07_test4_vpc_peering_and_routes.png` | AWS Console -> **VPC** -> **Peering connections** (`Active` status) and **Route Tables** showing `10.20.0.0/16 -> pcx-...` and `10.10.0.0/16 -> pcx-...`. | Test 4 |
| 8 | `08_test5_ping_app_a_to_app_b.png` | SSH session on App-A running `ping -c 4 10.20.1.10` showing `4 transmitted, 4 received, 0% packet loss`. | Test 5 |
| 9 | `09_test6_test7_ssh_app_b_ping_app_a.png` | PowerShell ProxyJump SSH to App-B (`10.20.1.10`) (**Test 7**) and running `ping -c 4 10.10.2.10` (**Test 6**). | Tests 6 & 7 |
| 10 | `10_test8_icmp_blocked_and_restored.png` | Screenshot showing ICMP rule temporarily removed (`ping` blocked / 100% packet loss), then restored (`ping` succeeds again). | Test 8 |
| 11 | `11_terraform_destroy_cleanup.png` | Windows PowerShell showing `terraform destroy` completing cleanly with `0` remaining billable resources. | Cleanup |
