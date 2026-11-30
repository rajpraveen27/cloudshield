# CloudShield — 25 Viva Questions & Answers

1. **What is CloudShield and what problem does it solve?**
   CloudShield is an automated cloud security and compliance platform that provisions hardened AWS infrastructure with Terraform, configures and hardens Ubuntu 22.04 servers with Ansible, prevents configuration drift with Puppet, scans for vulnerabilities and CIS compliance with Trivy and OpenSCAP, and continuously monitors server health and compliance scores in Nagios.

2. **Why did you choose AWS `ap-south-1` and `t3.micro` instances?**
   `ap-south-1` (Mumbai) provides low latency in India, and `t3.micro` is Free Tier eligible in `ap-south-1` while offering 2 vCPUs and 1 GiB RAM.

3. **How is Terraform remote state secured?**
   State is stored in an encrypted, versioned S3 bucket (`cloudshield-tfstate-506318771000`) with public access blocked, and state locking is enabled via `use_lockfile = true` and a DynamoDB lock table (`cloudshield-tf-lock`).

4. **How do EC2 instances access S3 without hardcoded AWS keys?**
   Through an IAM Role (`cloudshield-ec2-role`) attached via an Instance Profile (`cloudshield-ec2-profile`) with a least-privilege policy granting access only to `cloudshield-reports-506318771000`.

5. **What is IMDSv2 and why is it enforced in Terraform?**
   Instance Metadata Service Version 2 requires session-oriented `PUT` token requests (`http_tokens = "required"`), protecting against SSRF attacks that attempt to steal IAM credentials from `169.254.169.254`.

6. **How does GitHub Actions authenticate to AWS without long-lived secrets?**
   Via OpenID Connect (OIDC). GitHub issues a short-lived signed JWT token, and AWS STS exchanges it for temporary credentials using the `cloudshield-github-actions-role` trust policy scoped to `repo:rajpraveen27/cloudshield:*`.

7. **What is the difference between Ansible and Puppet in CloudShield?**
   Ansible is agentless (push-based over SSH) and performs initial provisioning and hardening (`site.yml`). Puppet runs masterless (`puppet apply`) on a 30-minute cron schedule to continuously enforce desired state and remediate configuration drift.

8. **Which OS-level hardening controls does Ansible apply?**
   Disables SSH root login and password authentication, sets idle timeouts, configures UFW default-deny firewall, installs and configures `fail2ban` and `auditd`, applies kernel `sysctl` network hardening, enforces strict file permissions, sets a login banner, and enables unattended security upgrades.

9. **What happens if someone manually enables `PermitRootLogin yes` on a server?**
   Within 30 minutes (or immediately during `demo/drift_test.sh`), Puppet detects the drift in `/etc/ssh/sshd_config.d/99-cloudshield-hardening.conf` and `/etc/ssh/sshd_config`, reverts it to `PermitRootLogin no`, and restarts the `ssh` service.

10. **What is Trivy and what three targets does CloudShield scan?**
    Trivy is an open-source security scanner by Aqua Security. CloudShield uses it to scan: (1) Terraform IaC (`trivy config`), (2) repository filesystem (`trivy fs`), and (3) the sample hardened Nginx Docker image (`trivy image`).

11. **How does `security-scan.yml` integrate with GitHub Security?**
    It runs Trivy in SARIF format and uploads the results via `github/codeql-action/upload-sarif@v3` to the repository's Security → Code scanning alerts tab, failing the pipeline on `HIGH` or `CRITICAL` findings.

12. **What is OpenSCAP and what benchmark does it evaluate?**
    OpenSCAP is an automated compliance scanner implementing the SCAP standard. It evaluates Ubuntu 22.04 against the CIS (Center for Internet Security) Level 1 Server profile from SCAP Security Guide (`ssg-ubuntu2204-ds.xml`).

13. **Why does `run_openscap.sh` handle exit code 2?**
    `oscap xccdf eval` returns `0` if all rules pass, `1` on an execution error, and `2` when one or more benchmark rules fail. Treating exit code `2` as non-fatal allows report generation and scoring to proceed.

14. **How is the CloudShield compliance score calculated?**
    `compliance_score.py` computes a weighted score: 70% from OpenSCAP CIS pass rate (`passed / evaluated * 100`) and 30% from Trivy (`100 - severity_penalties`).

15. **What thresholds does the custom Nagios plugin use?**
    `check_cloudshield_compliance.py` returns `0` (OK) for `>= 80%`, `1` (WARNING) for `60%–79.99%`, `2` (CRITICAL) for `< 60%`, and `3` (UNKNOWN) if the report is missing.

16. **How does Nagios monitor remote servers securely?**
    Via NRPE (Nagios Remote Plugin Executor) over TCP port `5666`. The `web-server` security group allows port `5666` **only** from `monitoring-server`'s security group ID.

17. **What metrics and processes are monitored by Nagios?**
    SSH, HTTP, CPU load, root disk usage, memory usage, and critical security/app daemons (`nginx`, `auditd`, `fail2ban`), plus the custom CloudShield compliance score.

18. **Why is the sample `Dockerfile` hardened?**
    It uses a minimal `nginx:1.27-alpine` base image, creates a non-root user (`cloudshield`), listens on unprivileged port `8080`, and defines a `HEALTHCHECK`.

19. **How do you make Ansible and shell scripts idempotent?**
    Ansible modules (`apt`, `template`, `service`, `ufw`) check current state before making changes; shell scripts use `mkdir -p`, `cp -f`, and `set -euo pipefail`; Puppet resources declare desired state rather than imperative steps.

20. **What is the purpose of `cloudshield-tf-lock` in DynamoDB?**
    It prevents concurrent `terraform apply` runs from modifying the remote state file simultaneously, avoiding state corruption.

21. **How is the S3 reports bucket protected from accidental exposure?**
    All four S3 Public Access Block settings are enabled, AES-256 encryption is enforced, versioning is enabled, and a bucket policy explicitly denies any non-HTTPS (`aws:SecureTransport = false`) requests.

22. **What linters run in `ci.yml` on pull requests?**
    `terraform fmt -check`, `terraform validate`, `tflint`, `yamllint`, `ansible-lint`, and `flake8`.

23. **How does `deploy.yml` prevent unapproved production deployments?**
    The `terraform-apply` job targets a GitHub Environment (`production`), which can require manual reviewer approval before `terraform apply` and Ansible run.

24. **How do you verify that `cloudshield-key.pem` is never committed to Git?**
    `.gitignore` explicitly excludes `*.pem`, `*.key`, `terraform.tfvars`, `*.tfstate`, and `scanning/reports/`.

25. **How do you tear down all AWS resources cleanly after the demo?**
    Run `terraform destroy` inside `terraform/`. Because `force_destroy = true` is set on the lab reports bucket, Terraform cleanly deletes the EC2 instances, VPC, SGs, IAM roles, and S3 bucket.
