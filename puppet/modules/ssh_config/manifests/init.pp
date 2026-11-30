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

  # Ensure main sshd_config also does not allow root login or password auth
  # (uses built-in exec so masterless puppet apply needs no external modules)
  exec { 'sshd_disable_root_login':
    command => "/bin/sed -i 's/^#*PermitRootLogin.*/PermitRootLogin no/' /etc/ssh/sshd_config && /bin/grep -q '^PermitRootLogin no' /etc/ssh/sshd_config || echo 'PermitRootLogin no' >> /etc/ssh/sshd_config",
    unless  => "/bin/grep -qE '^PermitRootLogin[[:space:]]+no$' /etc/ssh/sshd_config",
    notify  => Service['ssh'],
  }

  exec { 'sshd_disable_password_auth':
    command => "/bin/sed -i 's/^#*PasswordAuthentication.*/PasswordAuthentication no/' /etc/ssh/sshd_config && /bin/grep -q '^PasswordAuthentication no' /etc/ssh/sshd_config || echo 'PasswordAuthentication no' >> /etc/ssh/sshd_config",
    unless  => "/bin/grep -qE '^PasswordAuthentication[[:space:]]+no$' /etc/ssh/sshd_config",
    notify  => Service['ssh'],
  }

  service { 'ssh':
    ensure => running,
    enable => true,
  }
}
