# AWS VPC Peering Architecture Diagram

The vector diagram is saved in [AWS_Architecture_Diagram.svg](./AWS_Architecture_Diagram.svg) (open it in any web browser, VS Code, or Google Antigravity, or insert it into Word/PDF reports).

Below is a Mermaid version of the exact same architecture showing **SSH Administration Traffic** separately from **Private Application / ICMP Peering Traffic**.

```mermaid
flowchart LR
    Laptop["User Laptop\n(Windows PowerShell)\nLocal .pem key only"]
    Internet(("Public Internet"))

    subgraph AWS["AWS Cloud (ap-southeast-2 - Sydney)"]
        subgraph VPCA["VPC A: ewb-vpc-a (10.10.0.0/16)"]
            IGW["Internet Gateway\newb-vpc-a-igw"]
            subgraph PubA["Public Subnet A (10.10.1.0/24)"]
                Bastion["Bastion Host\nPrivate IP: 10.10.1.10\nSG: ewb-bastion-sg\nSSH 22 from My IP/32"]
            end
            subgraph PrivA["Private Subnet A (10.10.2.0/24)"]
                AppA["App-A EC2\nPrivate IP: 10.10.2.10\nSG: ewb-app-a-sg\nSSH from 10.10.1.10/32\nICMP from 10.20.1.10/32"]
            end
        end

        PCX{{"VPC Peering Connection\newb-vpc-a-to-vpc-b-peering"}}

        subgraph VPCB["VPC B: ewb-vpc-b (10.20.0.0/16) — NO Internet Gateway"]
            subgraph PrivB["Private Subnet B (10.20.1.0/24)"]
                AppB["App-B EC2\nPrivate IP: 10.20.1.10\nSG: ewb-app-b-sg\nSSH from 10.10.1.10/32\nICMP from 10.10.2.10/32"]
            end
        end
    end

    %% SSH Administration Traffic (dashed)
    Laptop -. "1. SSH TCP 22 (My IP/32)" .-> Internet
    Internet -. "via IGW" .-> IGW
    IGW -. "Public Route" .-> Bastion
    Bastion -. "2. SSH ProxyJump (TCP 22)" .-> AppA
    Bastion -. "3. SSH ProxyJump via Peering (TCP 22)" .-> PCX
    PCX -. "Peering Route" .-> AppB

    %% Private Application / ICMP Peering Traffic (solid)
    AppA <== "Private ICMP Ping (10.10.2.10 <-> 10.20.1.10)" ==> PCX
    PCX <== "Private Route (10.10.0.0/16 <-> 10.20.0.0/16)" ==> AppB
```

## Traffic Flow Summary

1. **SSH Administration Path (Dashed Lines):**
   - Your Windows Laptop connects over the Internet through VPC A's Internet Gateway (`ewb-vpc-a-igw`) to the Bastion Host (`10.10.1.10`).
   - Using `ssh -J` (ProxyJump), your laptop's SSH client tunnels through Bastion to **App-A (`10.10.2.10`)** inside VPC A and to **App-B (`10.20.1.10`)** across the VPC Peering connection.
   - Your `.pem` private key never leaves your Windows laptop.
2. **Private Application / ICMP Path (Solid Lines):**
   - **App-A (`10.10.2.10`)** and **App-B (`10.20.1.10`)** communicate directly over AWS's private backbone via the VPC Peering connection without touching the public internet.
