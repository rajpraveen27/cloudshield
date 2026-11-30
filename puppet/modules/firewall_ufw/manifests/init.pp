# =============================================================================
# CloudShield Puppet Module: firewall_ufw
# Ensures UFW firewall is installed, enabled, and enforces default-deny inbound.
# =============================================================================
class firewall_ufw {
  package { 'ufw':
    ensure => installed,
  }

  exec { 'ufw-default-deny-incoming':
    command => '/usr/sbin/ufw default deny incoming',
    unless  => '/usr/sbin/ufw status verbose | grep -q "Default: deny (incoming)"',
    require => Package['ufw'],
  }

  exec { 'ufw-allow-ssh':
    command => '/usr/sbin/ufw allow 22/tcp',
    unless  => '/usr/sbin/ufw status | grep -qE "22/tcp\s+ALLOW"',
    require => Package['ufw'],
  }

  exec { 'ufw-enable':
    command => '/usr/sbin/ufw --force enable',
    unless  => '/usr/sbin/ufw status | grep -q "Status: active"',
    require => [Exec['ufw-default-deny-incoming'], Exec['ufw-allow-ssh']],
  }
}
