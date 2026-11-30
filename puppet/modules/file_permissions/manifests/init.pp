# =============================================================================
# CloudShield Puppet Module: file_permissions
# Enforces CIS Benchmark permissions on critical system files.
# =============================================================================
class file_permissions {
  file { '/etc/passwd':
    owner => 'root',
    group => 'root',
    mode  => '0644',
  }

  file { '/etc/group':
    owner => 'root',
    group => 'root',
    mode  => '0644',
  }

  file { '/etc/shadow':
    owner => 'root',
    group => 'shadow',
    mode  => '0640',
  }

  file { '/etc/gshadow':
    owner => 'root',
    group => 'shadow',
    mode  => '0640',
  }

  file { '/etc/ssh/sshd_config':
    owner => 'root',
    group => 'root',
    mode  => '0600',
  }

  file { '/etc/crontab':
    owner => 'root',
    group => 'root',
    mode  => '0600',
  }
}
