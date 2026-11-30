# =============================================================================
# CloudShield — Puppet Masterless Main Manifest
# puppet/manifests/site.pp
#
# Run manually:
#   sudo puppet apply --modulepath=/etc/puppet/code/modules /etc/puppet/code/manifests/site.pp
#
# Scheduled automatically every 30 minutes via cron to remediate configuration drift.
# =============================================================================

node default {
  include ssh_config
  include firewall_ufw
  include auditd
  include file_permissions
  include unattended_upgrades

  # Schedule masterless puppet apply every 30 minutes to auto-remediate drift
  cron { 'cloudshield-puppet-drift-enforcement':
    command => '/usr/bin/puppet apply --modulepath=/etc/puppet/code/modules /etc/puppet/code/manifests/site.pp >> /var/log/cloudshield-puppet.log 2>&1',
    user    => 'root',
    minute  => ['0', '30'],
    ensure  => present,
  }
}
