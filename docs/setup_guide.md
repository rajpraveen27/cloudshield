# CloudShield Setup & Operations Guide

## 1. Prerequisites
- Terraform `>= 1.6.0`
- AWS CLI v2 configured with appropriate permissions
- Ansible `>= 2.15` (for running playbooks from control-node or workstation)
- GitHub repository (`rajpraveen27/cloudshield`)

## 2. Provision Infrastructure (Terraform)
```bash
cd terraform
cp terraform.tfvars.example terraform.tfvars
# Update allowed_ssh_cidr, allowed_nagios_cidr, aws_account_id, github_repo
terraform init
terraform plan
terraform apply
```

## 3. Configure Servers (Ansible)
Update `ansible/inventory/hosts.yml` with the public/private IPs from `terraform output`, then run:
```bash
cd ansible
ansible-playbook -i inventory/hosts.yml playbooks/site.yml
```

## 4. Enable Puppet Drift Enforcement
Copy `puppet/` to `/opt/cloudshield/puppet` (or `/etc/puppet/code`) on managed nodes and run:
```bash
sudo puppet apply --modulepath=/opt/cloudshield/puppet/modules /opt/cloudshield/puppet/manifests/site.pp
```
This installs the 30-minute cron job for continuous drift remediation.

## 5. Run Security Scans & Upload Compliance Score
```bash
bash scanning/trivy/run_trivy.sh /opt/cloudshield /opt/cloudshield/reports
sudo bash scanning/openscap/run_openscap.sh localhost /opt/cloudshield/reports
python3 scanning/python/compliance_score.py
python3 scanning/python/upload_to_s3.py --bucket cloudshield-reports-506318771000 --region ap-south-1
```

## 6. Access Nagios Monitoring UI
Open `http://<monitoring_server_public_ip>/nagios4` in your browser and sign in with `nagiosadmin`.

## 7. Teardown (Avoid Ongoing AWS Charges)
```bash
cd terraform
terraform destroy
```
