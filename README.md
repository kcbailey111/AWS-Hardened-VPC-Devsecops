# Hardened AWS VPC & DevSecOps IaC Pipeline

A Zero-Trust, multi-tier AWS network and audit infrastructure defined in **Terraform**, validated locally against a containerized AWS emulator (**Floci**), and protected by an automated **Checkov** Policy-as-Code gate in **GitHub Actions**—engineered under a strict **$0 FinOps guardrail**.

---

## Architecture Overview

```text
┌──────────────────────────────────────────────────────────────────────────────┐
│                        GitHub Actions DevSecOps Gate                         │
│                                                                              │
│  git push / PR ──► Checkov Static Scan (.checkov.yaml) ──► Fail on Violation │
│                            │ (Passes)                                        │
│                            ▼                                                 │
│                    Floci AWS Emulator (Service Container :4566)              │
│                            │                                                 │
│                            ▼                                                 │
│                    terraform fmt ─► validate ─► plan                         │
└──────────────────────────────────────────────────────────────────────────────┘
                                       │
                                       ▼
┌──────────────────────────────────────────────────────────────────────────────┐
│                     AWS VPC: 10.0.0.0/16 (us-east-1)                         │
│                                                                              │
│  ┌──────────────────────────────────┐  ┌──────────────────────────────────┐  │
│  │ Availability Zone: us-east-1a    │  │ Availability Zone: us-east-1b    │  │
│  │                                  │  │                                  │  │
│  │  ┌────────────────────────────┐  │  │  ┌────────────────────────────┐  │  │
│  │  │ Public Subnet (10.0.1.0/24)│  │  │  │ Public Subnet (10.0.2.0/24)│  │  │
│  │  │  • Routes 0.0.0.0/0 -> IGW │  │  │  │  • Routes 0.0.0.0/0 -> IGW │  │  │
│  │  │  • Auto-assign Public IP:  │  │  │  │  • Auto-assign Public IP:  │  │  │
│  │  │    Disabled (CKV_AWS_130)  │  │  │  │    Disabled (CKV_AWS_130)  │  │  │
│  │  └────────────────────────────┘  │  │  └────────────────────────────┘  │  │
│  │                                  │  │                                  │  │
│  │  ┌────────────────────────────┐  │  │  ┌────────────────────────────┐  │  │
│  │  │ Private Subnet             │  │  │  │ Private Subnet             │  │  │
│  │  │ (10.0.10.0/24)             │  │  │  │ (10.0.20.0/24)             │  │  │
│  │  │  • No Internet Route       │  │  │  │  • No Internet Route       │  │  │
│  │  │  • [Private EC2 (t3.micro)]│  │  │  │  • Isolated Workload Tier  │  │  │
│  │  │    - Zero Inbound Rules    │  │  │  └────────────────────────────┘  │  │
│  │  │    - HTTPS 443 VPC Egress  │  │  │                                  │  │
│  │  │    - IMDSv2 Enforced       │  │  │                                  │  │
│  │  │    - Encrypted gp3 EBS     │  │  │                                  │  │
│  │  │    - SSM Least-Priv Role   │  │  │                                  │  │
│  │  └────────────────────────────┘  │  │                                  │  │
│  └──────────────────────────────────┘  └──────────────────────────────────┘  │
│                                                                              │
│  Governance & Audit Plane:                                                   │
│  [CloudTrail (Multi-Region + Log Validation)] ──► [S3 Bucket (AES256, TLS)]  │
│                                              └──► [CloudWatch Logs (7-Day)]  │
└──────────────────────────────────────────────────────────────────────────────┘
```

## What Is Going On in This Project?

Imagine you are building a high-security office building from scratch. Instead of bricks and mortar, this project builds a **secure cloud network inside Amazon Web Services (AWS)** using code.

Even better: instead of paying Amazon real money while practicing, this project runs a **fake AWS server right on your laptop** inside Docker. That way, you can build, test, break, and rebuild a real cloud setup for **$0.00**.

### The 4 Main Tools Used

* **Terraform (The Blueprint Builder):** Normally, people set up cloud servers by clicking buttons on a website. Terraform lets you write your entire cloud network as code files (`.tf`). With one command, Terraform reads your blueprints and builds every network, firewall, and server automatically.
* **Docker + Floci (The Practice Sandbox):** Docker runs a lightweight program called **Floci** on your computer that pretends to be AWS. When Terraform tries to build servers or storage buckets, Floci catches those requests locally so you never get charged a cent.
* **Checkov (The Robot Security Inspector):** Before any blueprint gets approved, Checkov scans your Terraform code for dangerous mistakes—like accidentally leaving a firewall door open to hackers or forgetting to encrypt stored files.
* **GitHub Actions (The Automatic Gatekeeper):** Every time code is uploaded to GitHub, GitHub Actions automatically wakes up, runs Checkov to inspect the blueprints, and tests whether Terraform can build the network without errors. If Checkov finds a security flaw, GitHub blocks the update.

---

## What Gets Built Inside the Cloud Network?

When Terraform runs, it builds 26 cloud pieces that work together like a layered security system:

1. **A Private Virtual Network (VPC — `10.0.0.0/16`):** Think of this as your own fenced-off neighborhood inside AWS, split across two separate data centers (`us-east-1a` and `us-east-1b`) so everything stays online even if one building loses power.
2. **Public vs. Private Neighborhoods (Subnets):**
   * **Public Subnets** have a door connected to the outside internet.
   * **Private Subnets** have **no door to the internet at all**. Our main server (`t3.micro` EC2 instance) lives here so hackers on the internet cannot scan or reach it directly.
3. **Zero-Trust Firewall Rules (Security Groups):** Most beginners open **Port 22 (SSH)** to log into their servers, which attracts constant automated password-guessing attacks. This setup blocks **100% of incoming traffic** and uses **AWS Systems Manager (SSM)** instead—letting administrators connect securely through AWS's private backbone without opening any firewall ports.
4. **Strict ID Badges (IAM Least Privilege):** Every server gets a digital ID badge (an IAM Role) that only grants the exact permissions needed to check in with AWS Systems Manager—nothing more.
5. **Security Cameras & Locked Filing Cabinets (CloudTrail, S3 & CloudWatch):**
   * **CloudTrail** acts like a security camera, recording every single change made inside the cloud account.
   * **S3 Storage Bucket** acts like a locked, encrypted filing cabinet where those camera logs are saved. Public access is completely blocked, and files can only be sent over encrypted (`HTTPS`) connections.
   * **CloudWatch Logs** streams those activity logs in real time and automatically deletes logs older than 7 days so storage never piles up.

---

## How This Project Stays 100% Free ($0 FinOps Decisions)

Cloud bills usually happen when expensive features are left running by accident. This architecture avoids every common trap:

* **Local AWS Emulator (`$0` vs. Live Cloud Spend):** All testing runs locally on Docker (`localhost:4566`) and inside GitHub Actions runners instead of live paid AWS accounts.
* **No NAT Gateway (`~$32/month` saved):** Connecting private servers to the outside internet usually requires an AWS NAT Gateway, which costs over $30 a month. Using AWS Systems Manager keeps private servers completely offline while still allowing safe admin access.
* **Free Built-In Encryption (`$1/month/key` saved):** Instead of paying $1/month for custom encryption keys (KMS CMKs), S3 and CloudWatch use AWS's free built-in AES-256 encryption. These cost-saving choices are documented in `.checkov.yaml` so the security scanner knows they were intentional.

---

## Step-by-Step: How to Run This Project Yourself

### What You Need Installed First

1. **[Docker Desktop](https://www.docker.com/products/docker-desktop/)** (must be open and running)
2. **[Terraform](https://developer.hashicorp.com/terraform/install)** (`v1.5.0` or newer)
3. **Git** (to download the repository)

### Step 1: Download the Code

Open your terminal (PowerShell on Windows or Terminal on Mac/Linux) and download the project:

```powershell
git clone https://github.com/kcbailey111/aws-hardened-vpc-devsecops.git
cd aws-hardened-vpc-devsecops
```
# PowerShell Command Cheat Sheet

A step-by-step reference of every Windows PowerShell command used to run, test, scan, and clean up the **Hardened AWS VPC & DevSecOps IaC Pipeline**.

---

## 1. Start the Local AWS Sandbox (Docker)

Run these commands from the root `AWS-Hardened-VPC-Devsecops` folder to turn on the local AWS practice server (**Floci**) on `localhost:4566`.

```powershell
# Start the local AWS emulator container in the background
docker compose up -d

# Check that the container is running (look for status "Up")
docker ps

$env:AWS_ACCESS_KEY_ID="test"
$env:AWS_SECRET_ACCESS_KEY="test"
$env:AWS_DEFAULT_REGION="us-east-1"
$env:AWS_ENDPOINT_URL="http://localhost:4566"

cd terraform

# 1. Download the AWS and Random provider plugins (only needed the first time)
terraform init

# 2. Auto-format all .tf files so spacing and indentation look clean
terraform fmt

# 3. Check your blueprints for syntax errors or typos
terraform validate

# 4. Preview what Terraform is about to create, change, or delete
terraform plan

# 5. Build all 26 cloud resources in your local Docker emulator
terraform apply -auto-approve

# List every active resource currently tracked by Terraform
terraform state list

# Reprint your output values (VPC ID, Subnet IDs, EC2 Instance ID, S3 Bucket)
terraform output

# Step back to the root folder if you are still inside \terraform
cd ..

# Scan all Terraform files using the rules and $0 FinOps exceptions in .checkov.yaml
docker run --rm -v "${PWD}:/tf" -w /tf bridgecrew/checkov:latest --config-file .checkov.yaml

# Check which files were added or modified
git status

# Stage all updated files
git add .

# Save a snapshot of your changes with a clear message
git commit -m "docs: update README and PowerShell command guide"

# Upload your commits to GitHub (automatically triggers the GitHub Actions security gate)
git push origin main

# Create and switch to a new test branch
git checkout -b test/insecure-pr

# Switch back to the main branch
git checkout main

# Delete a local and remote test branch after testing
git branch -D test/insecure-pr
git push origin --delete test/insecure-pr

# 1. Destroy all Terraform-managed resources inside the emulator
cd terraform
terraform destroy -auto-approve

# 2. Return to the root folder and shut down the Docker emulator container
cd ..
docker compose down

# 3. Confirm no containers are still running
docker ps

# Quick Fix: Refresh Windows Path in an Open Terminal
$env:Path = [System.Environment]::GetEnvironmentVariable("Path","Machine") + ";" + [System.Environment}::GetEnvironmentVariable("Path","User")