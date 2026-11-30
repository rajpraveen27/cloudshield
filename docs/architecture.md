# CloudShield Architecture

## System Architecture Diagram

```mermaid
flowchart TB
    subgraph Dev["Developer & CI/CD (GitHub)"]
        GH["GitHub Repo<br/>rajpraveen27/cloudshield"]
        GHA["GitHub Actions<br/>ci.yml | security-scan.yml | deploy.yml"]
        GH --> GHA
    end

    subgraph AWS["AWS ap-south-1 (Mumbai) — VPC 10.0.0.0/16"]
        IGW["Internet Gateway"]
        subgraph PublicSubnet["Public Subnet 10.0.1.0/24"]
            CTRL["control-node (t3.micro)<br/>Ansible | Puppet | Trivy | OpenSCAP | Python"]
            WEB["web-server (t3.micro)<br/>Nginx | UFW | Fail2ban | auditd | NRPE"]
            MON["monitoring-server (t3.micro)<br/>Nagios Core | check_nrpe | Compliance Plugin"]
        end
        PRIV["Private Subnet 10.0.2.0/24<br/>(Reserved for backend tiers)"]
        S3["S3 Reports Bucket<br/>cloudshield-reports-506318771000<br/>(AES256 + Versioned + Private)"]
        TFSTATE["S3 Remote State + DynamoDB Lock"]
        IAM["IAM OIDC Role + EC2 Instance Profile"]
    end

    GHA -- "OIDC JWT (no static keys)" --> IAM
    GHA -- "Terraform Apply / Ansible" --> PublicSubnet
    CTRL -- "SSH + Ansible Hardening" --> WEB
    CTRL -- "Puppet Apply (30m cron)" --> CTRL
    CTRL -- "OpenSCAP + Trivy Reports" --> S3
    MON -- "NRPE (TCP 5666)" --> WEB
    MON -- "NRPE (TCP 5666)" --> CTRL
    MON -- "Read Compliance Score" --> S3
```

## Security Controls Summary

1. **Network Isolation:** Least-privilege Security Groups — SSH (22) and Nagios UI (80) restricted by CIDR, NRPE (5666) allowed only from the monitoring server security group.
2. **Identity & Access:** EC2 instances use an IAM Instance Profile (`cloudshield-ec2-profile`) with S3 access scoped strictly to `cloudshield-reports-506318771000`. GitHub Actions authenticates via OIDC (`cloudshield-github-actions-role`).
3. **Compute Hardening:** IMDSv2 enforced (`http_tokens = "required"`), root EBS volumes encrypted (`gp3`, 20 GB), SSH root login & password authentication disabled.
4. **Continuous Drift Enforcement:** Masterless Puppet runs every 30 minutes via cron to revert unauthorized changes to SSH, UFW, auditd, file permissions, and unattended-upgrades.
