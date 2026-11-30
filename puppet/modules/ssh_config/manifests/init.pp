# =============================================================================
# CloudShield Puppet Module: ssh_config
# Enforces CIS-hardened SSH daemon settings and reverts any drift.
# =============================================================================
class ssh_config {
  package { 'openssh-server':
    ensure => installed,
  }

  file { '/etc/ssh/sshd_config.d/99-cloudshield-hardening.conf':
    ensure  => file,
    owner   => 'root',
    group   => 'root',
    mode    => '0600',
    content => @(EOT),
      # Managed by CloudShield Puppet — DO NOT EDIT MANUALLY
      PermitRootLogin no
      PasswordAuthentication no
      PermitEmptyPasswords no
      PubkeyAuthentication yes
      ChallengeResponseAuthentication no
      X11Forwarding no
      MaxAuthTries 4
      ClientAliveInterval 300
      ClientAliveCountMax 2
      LoginGraceTime 60
      Banner /etc/issue.net
      | EOT
    require => Package['openssh-server'],
    notify  => Service['ssh'],
  }

  # Also ensure main sshd_config does not have PermitRootLogin yes
  file_line { 'sshd_disable_root_login':
    ensure => present,
    path   => '/etc/ssh/sshd_config',
    line   => 'PermitRootLogin no',
    match  => '^#?PermitRootLogin\s+',
    notify => Service['ssh'],
  }

  file_line { 'sshd_disable_password_auth':
    ensure => present,
    path   => '/etc/ssh/sshd_config',
    line   => 'PasswordAuthentication no',
    match  => '^#?PasswordAuthentication\s+',
    notify => Service['ssh'],
  }

  service { 'ssh':
    ensure => running,
    enable => true,
  }
}
