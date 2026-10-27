# Ubuntu Server secure access setup

## Virtual machine

- Hypervisor: Oracle VirtualBox 7.1.6
- Guest OS: Ubuntu Server 24.04 LTS
- VM name: `devops-vm`
- Resources: 2 vCPU, 2048 MB RAM, 25 GB dynamically allocated disk
- Network adapter 1: NAT
- Network adapter 2: Host-only (`192.168.56.0/24`)

## Access

- Administrative account: `devops`
- SSH key on Windows: `C:\Users\gabdu\.ssh\devops_vm_pr5`
- SSH alias: `devops`
- SSH endpoint: `192.168.56.10:2222` (Host-only) and `127.0.0.1:2222` (NAT forwarding)
- Local DNS name: `devops.local`
- Host-only address: `192.168.56.10`

## SSH hardening

- Root login disabled
- Password authentication disabled
- Public-key authentication enabled
- Empty passwords disabled
- Non-standard port `2222`
- Maximum authentication attempts: `3`
- Login grace time: `30` seconds
- Only the `devops` user is allowed
- X11 forwarding disabled

## Firewall

- Default incoming policy: deny
- Default outgoing policy: allow
- SSH `2222/tcp`: rate limited
- HTTP `80/tcp`: allowed
- HTTPS `443/tcp`: allowed
- Logging level: medium

## Snapshots

1. `01-clean-install`
2. `02-keys-configured`
3. `03-ssh-hardened`

## Audit

Run:

```bash
chmod +x scripts/audit.sh
./scripts/audit.sh
```

The script verifies that SSH does not use port 22, `MaxAuthTries` is `3`, and the default UFW incoming policy is `deny`.
