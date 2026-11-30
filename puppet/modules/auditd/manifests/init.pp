# =============================================================================
# CloudShield Puppet Module: auditd
# Ensures Linux Audit Daemon (auditd) is installed and continuously running.
# =============================================================================
class auditd {
  package { 'auditd':
    ensure => installed,
  }

  service { 'auditd':
    ensure  => running,
    enable  => true,
    require => Package['auditd'],
  }
}
