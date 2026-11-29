# ☁️🛡️ CloudShield: Automated Cloud Security and Compliance System

[![CI Pipeline](https://github.com/GITHUB_USERNAME/cloudshield/actions/workflows/ci.yml/badge.svg)](https://github.com/GITHUB_USERNAME/cloudshield/actions/workflows/ci.yml)
[![Security Scan](https://github.com/GITHUB_USERNAME/cloudshield/actions/workflows/security-scan.yml/badge.svg)](https://github.com/GITHUB_USERNAME/cloudshield/actions/workflows/security-scan.yml)
[![Terraform](https://img.shields.io/badge/Terraform-v1.6+-7B42BC?logo=terraform)](https://terraform.io)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](LICENSE)

> **Academic Project** — A complete, automated cloud security and compliance system built on AWS using industry-standard DevOps and security engineering tools.

---

## 📋 Table of Contents

1. [Project Overview](#-project-overview)
2. [Architecture](#-architecture)
3. [Tech Stack](#-tech-stack)
4. [Repository Structure](#-repository-structure)
5. [Prerequisites](#-prerequisites)
6. [Quick Start](#-quick-start)
7. [Phase-by-Phase Setup](#-phase-by-phase-setup)
8. [Running the Demo](#-running-the-demo)
9. [Teardown](#-teardown)
10. [Cost Estimate](#-cost-estimate)
11. [Screenshots Checklist](#-screenshots-checklist)
12. [Troubleshooting](#-troubleshooting)

---

## 🎯 Project Overview

CloudShield automatically:

- **Provisions** secure AWS infrastructure using Terraform (IaC)
- **Hardens** Ubuntu 22.04 servers using Ansible (CIS benchmarks)
- **Enforces** configuration continuously using Puppet (drift correction)
- **Scans** for vulnerabilities using Trivy (IaC, filesystem, containers)
- **Checks compliance** using OpenSCAP (CIS Ubuntu 22.04 profile)
- **Monitors** all servers using Nagios Core with NRPE
- **Reports** compliance scores using Python scripts, stored in S3
- **Automates** everything through GitHub Actions CI/CD pipelines

---

## 🏗️ Architecture

```mermaid
flowchart LR
    subgraph AWS["AWS ap-south-1"]
        subgraph VPC["VPC 10.0.0.0/16"]
            subgraph PubSub["Public Subnet 10.0.1.0/24"]
                CN[control-node\nt2.micro\nAnsible+Puppet+Trivy+OpenSCAP]
                WS[web-server\nt2.micro\nNginx+NRPE]
                MS[monitoring-server\nt2.micro\nNagios Core]
            end
            subgraph PriSub["Private Subnet 10.0.2.0/24"]
                PRIV[Reserved for\nfuture services]
            end
        end
        IGW[Internet Gateway]
        S3[(S3 Bucket\nCompliance Reports\nTF State)]
        DDB[(DynamoDB\nTF State Lock)]
        IAM[IAM Role\nInstance Profile]
    end

    subgraph GH["GitHub"]
        REPO[Repository]
        ACTIONS[GitHub Actions\nCI/CD Pipelines]
        OIDC[OIDC Provider]
    end

    Internet --> IGW --> PubSub
    CN -->|"puppet apply\nevery 30 min"| WS
    CN -->|"ansible\nplaybooks"| WS
    CN -->|"compliance\nreports"| S3
    MS -->|"NRPE checks\nport 5666"| WS
    MS -->|"NRPE checks\nport 5666"| CN
    ACTIONS -->|"OIDC\nassume role"| IAM
    ACTIONS -->|"terraform\nansible"| AWS
```

---

## 🛠️ Tech Stack

| Category | Tool | Purpose |
|---|---|---|
| **Cloud** | AWS (EC2, VPC, IAM, S3, DynamoDB) | Infrastructure hosting |
| **IaC** | Terraform 1.6+ | Infrastructure provisioning |
| **Config Mgmt** | Ansible 2.15+ | Server hardening and setup |
| **Config Enforce** | Puppet 7+ (masterless) | Drift detection and correction |
| **CI/CD** | GitHub Actions | Automated pipelines |
| **Monitoring** | Nagios Core + NRPE | Health checks and alerting |
| **Vuln Scanning** | Trivy | IaC, filesystem, container scans |
| **Compliance** | OpenSCAP (SCAP Security Guide) | CIS benchmark validation |
| **Scripting** | Python 3.10+ | Report parsing and scoring |
| **OS** | Ubuntu 22.04 LTS | All EC2 instances |
| **Web Server** | Nginx | Target application server |

---

## 📁 Repository Structure

```
cloudshield/
├── terraform/              # Infrastructure as Code
│   ├── main.tf             # Root module — calls all sub-modules
│   ├── variables.tf        # Input variable declarations
│   ├── outputs.tf          # Output values (IPs, bucket names)
│   ├── providers.tf        # AWS provider + S3 backend config
│   ├── terraform.tfvars.example  # Template for your variables
│   └── modules/
│       ├── network/        # VPC, subnets, IGW, route tables
│       ├── compute/        # EC2 instances, user_data, instance profiles
│       ├── security/       # Security groups, IAM, OIDC provider
│       └── storage/        # S3 buckets, DynamoDB, bucket policies
├── ansible/                # Configuration Management
│   ├── ansible.cfg         # Ansible settings
│   ├── inventory/          # Host inventory (generated from TF outputs)
│   ├── playbooks/          # Playbook files
│   └── roles/              # Modular Ansible roles
├── puppet/                 # Drift Enforcement
│   ├── manifests/site.pp   # Main manifest (applied every 30 min)
│   └── modules/            # Puppet modules
├── scanning/               # Security Scanning
│   ├── trivy/              # Trivy configuration
│   ├── openscap/           # OpenSCAP scan scripts
│   └── python/             # Report parsing and scoring
├── monitoring/nagios/      # Monitoring Configuration
│   ├── hosts/              # Nagios host definitions
│   ├── services/           # Service check definitions
│   └── plugins/            # Custom compliance check plugin
├── demo/                   # Demo scripts
│   └── drift_test.sh       # Demonstrates Puppet drift correction
├── .github/workflows/      # GitHub Actions CI/CD
│   ├── ci.yml              # Linting and validation on PRs
│   ├── security-scan.yml   # Trivy security scans
│   └── deploy.yml          # Infrastructure deployment
├── docs/                   # Documentation
│   ├── architecture.md     # Detailed architecture diagrams
│   ├── setup_guide.md      # Step-by-step setup guide
│   ├── screenshots_checklist.md
│   └── viva_questions.md   # 25 Q&A for academic defense
├── Dockerfile              # Sample Nginx image for Trivy scanning
├── .gitignore
└── README.md               # This file
```

---

## ✅ Prerequisites

Before you begin, ensure you have installed:

| Tool | Version | Install |
|---|---|---|
| Terraform | >= 1.6 | [terraform.io](https://developer.hashicorp.com/terraform/downloads) |
| AWS CLI | >= 2.0 | [aws.amazon.com/cli](https://aws.amazon.com/cli/) |
| Ansible | >= 2.15 | `pip install ansible` |
| Python | >= 3.10 | [python.org](https://python.org) |
| Git | >= 2.40 | [git-scm.com](https://git-scm.com) |

**AWS Requirements:**
- An AWS account with IAM user having required permissions (see [Permissions](#permissions))
- An EC2 Key Pair named `cloudshield-key` in `ap-south-1`
- Your public IP address (find at [checkip.amazonaws.com](https://checkip.amazonaws.com))

---

## 🚀 Quick Start

```bash
# 1. Clone the repository
git clone https://github.com/GITHUB_USERNAME/cloudshield.git
cd cloudshield

# 2. Configure AWS credentials
aws configure --profile cloudshield

# 3. Bootstrap Terraform remote state (run once)
cd terraform
bash scripts/bootstrap-state.sh

# 4. Configure your variables
cp terraform.tfvars.example terraform.tfvars
# Edit terraform.tfvars with your IP, key pair name, etc.
nano terraform.tfvars

# 5. Initialize and validate Terraform (safe — no resources created)
terraform init
terraform validate
terraform plan

# 6. Apply infrastructure (creates AWS resources — charges apply!)
# terraform apply  ← Only run this after reviewing the plan!

# 7. Run Ansible playbooks (after terraform apply)
cd ../ansible
ansible-playbook -i inventory/hosts.yml playbooks/site.yml

# 8. Run compliance scans (on control-node)
ssh -i ~/.ssh/cloudshield-key.pem ubuntu@<control-node-ip>
sudo bash /opt/cloudshield/scanning/openscap/run_openscap.sh
python3 /opt/cloudshield/scanning/python/compliance_score.py
```

---

## 📚 Phase-by-Phase Setup

### Phase 1 — Repository Scaffold ✅
Directory structure, `.gitignore`, README, `terraform.tfvars.example`

### Phase 2 — Terraform Infrastructure
See [docs/setup_guide.md](docs/setup_guide.md#phase-2-terraform)

### Phase 3 — Ansible Hardening
See [docs/setup_guide.md](docs/setup_guide.md#phase-3-ansible)

### Phase 4 — Puppet Drift Enforcement
See [docs/setup_guide.md](docs/setup_guide.md#phase-4-puppet)

### Phase 5 — Security Scanning
See [docs/setup_guide.md](docs/setup_guide.md#phase-5-scanning)

### Phase 6 — Nagios Monitoring
See [docs/setup_guide.md](docs/setup_guide.md#phase-6-nagios)

### Phase 7 — GitHub Actions CI/CD
See [docs/setup_guide.md](docs/setup_guide.md#phase-7-cicd)

### Phase 8 — Drift Demo and Documentation
See [docs/setup_guide.md](docs/setup_guide.md#phase-8-demo)

---

## 🎬 Running the Demo

The drift demo shows Puppet's self-healing capability:

```bash
# On the control-node, run:
sudo bash /opt/cloudshield/demo/drift_test.sh

# This will:
# 1. Break: Enable root SSH login (security violation!)
# 2. Wait: Show the broken state in Nagios
# 3. Fix:  Puppet apply corrects it automatically
# 4. Verify: Nagios shows green, compliance score recovers
```

**Expected Output:**
```
[BREAK] Enabling root SSH login...
[STATUS] PermitRootLogin yes  ← VIOLATION
[PUPPET] Running puppet apply...
[FIXED] PermitRootLogin no   ← CORRECTED
[SCORE] Compliance: 85.3% (OK)
```

---

## 💣 Teardown

> ⚠️ **Always destroy resources when done** to avoid AWS charges!

```bash
cd terraform

# Destroy all AWS resources
terraform destroy -auto-approve

# This removes:
# - 3 EC2 instances
# - VPC, subnets, security groups
# - S3 buckets (must be empty first)
# - DynamoDB table
# - IAM roles and policies

# Empty S3 buckets first if needed:
aws s3 rm s3://cloudshield-reports-youraccount --recursive --profile cloudshield
aws s3 rm s3://cloudshield-tfstate-youraccount --recursive --profile cloudshield
```

---

## 💰 Cost Estimate

| Resource | Type | $/month |
|---|---|---|
| control-node | t2.micro | \$0 (free tier) |
| web-server | t2.micro | \$0 (free tier) |
| monitoring | t2.micro | \$0 (free tier) |
| EBS volumes (3 × 8 GB gp3) | Storage | ~\$1.92 |
| S3 (reports + state) | Storage | ~\$0.50 |
| Data transfer | Egress | ~\$1.00 |
| **Total** | | **~\$3.42/month** |

> Free tier applies for accounts < 12 months old (750 hrs/month t2.micro).

---

## 📸 Screenshots Checklist

See [docs/screenshots_checklist.md](docs/screenshots_checklist.md) for a complete list of 15+ screenshots to capture for your submission.

---

## 🔧 Troubleshooting

**Issue: `terraform init` fails**
```bash
# Check your AWS credentials
aws sts get-caller-identity --profile cloudshield
# Check S3 bucket exists for state
aws s3 ls --profile cloudshield
```

**Issue: Ansible connection refused**
```bash
# Check security group allows SSH from your IP
# Verify the key pair path
ansible all -m ping -i inventory/hosts.yml --private-key=~/.ssh/cloudshield-key.pem
```

**Issue: Nagios shows services UNKNOWN**
```bash
# Check NRPE is running on target servers
ssh ubuntu@<web-server-ip> "sudo systemctl status nagios-nrpe-server"
```

---

## 📖 Documentation

- [Architecture Diagram](docs/architecture.md)
- [Setup Guide](docs/setup_guide.md)
- [Viva Questions & Answers](docs/viva_questions.md)
- [Screenshots Checklist](docs/screenshots_checklist.md)

---

## 🎓 Academic Information

**Project:** CloudShield — Automated Cloud Security and Compliance System  
**Tech Stack:** AWS, Terraform, Ansible, Puppet, Trivy, OpenSCAP, Nagios, GitHub Actions, Python  
**Region:** ap-south-1 (Mumbai)  

---

## 📄 License

This project is for academic and educational purposes.  
MIT License — see [LICENSE](LICENSE) for details.
