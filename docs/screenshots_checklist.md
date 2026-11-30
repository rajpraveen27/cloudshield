# CloudShield Screenshots Checklist

Capture these screenshots for your academic project report and viva presentation:

1. **Terraform Apply Output:** Terminal showing VPC, 3 EC2 instances (`t3.micro`), S3 bucket, IAM OIDC role, and outputs.
2. **AWS EC2 Console:** Running `cloudshield-control-node`, `cloudshield-web-server`, and `cloudshield-monitoring-server` in `ap-south-1`.
3. **AWS S3 Bucket:** `cloudshield-reports-506318771000` showing versioning, encryption, public access blocked, and uploaded `latest/` + `archive/` reports.
4. **Ansible Playbook Run:** `ansible-playbook -i inventory/hosts.yml playbooks/site.yml` completing with `failed=0`.
5. **Puppet Drift Demo:** Output of `demo/drift_test.sh` showing `PermitRootLogin yes` and stopped `auditd` being automatically reverted by `puppet apply`.
6. **Trivy Scan Output:** Terminal/GitHub Security tab showing IaC, filesystem, and Docker image scan results.
7. **OpenSCAP HTML Report:** Browser view of `openscap-report-latest.html` showing CIS Ubuntu 22.04 benchmark results.
8. **Combined Compliance HTML Report:** Browser view of `compliance-report-latest.html` showing overall compliance percentage.
9. **Nagios Core Web UI:** Browser view of Hosts & Services showing CPU, memory, disk, SSH, HTTP, Nginx, auditd, fail2ban, and `CloudShield Compliance Score` in `OK` state.
10. **GitHub Actions Workflows:** Successful runs of `ci.yml`, `security-scan.yml`, and `deploy.yml` using OIDC.
