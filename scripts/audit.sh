#!/usr/bin/env bash
set -uo pipefail

passes=0
failures=0

pass() {
    printf '[OK] %s\n' "$1"
    passes=$((passes + 1))
}

fail() {
    printf '[FAIL] %s\n' "$1"
    failures=$((failures + 1))
}

sshd_effective="$(sudo sshd -T 2>/dev/null)"
ssh_port="$(printf '%s\n' "$sshd_effective" | awk '$1 == "port" { print $2; exit }')"
max_auth_tries="$(printf '%s\n' "$sshd_effective" | awk '$1 == "maxauthtries" { print $2; exit }')"
permit_root="$(printf '%s\n' "$sshd_effective" | awk '$1 == "permitrootlogin" { print $2; exit }')"
password_auth="$(printf '%s\n' "$sshd_effective" | awk '$1 == "passwordauthentication" { print $2; exit }')"
ufw_status="$(sudo ufw status verbose 2>/dev/null)"

printf 'Server audit: %s, %s\n' "$(hostname -f)" "$(date '+%Y-%m-%d %H:%M')"
printf '[1] SSH service\n'

if [[ "$permit_root" == "no" ]]; then
    pass "Root login is disabled"
else
    fail "Root login must be disabled (current: ${permit_root:-unknown})"
fi

if [[ "$password_auth" == "no" ]]; then
    pass "Password authentication is disabled"
else
    fail "Password authentication must be disabled (current: ${password_auth:-unknown})"
fi

if [[ -n "$ssh_port" && "$ssh_port" != "22" ]]; then
    pass "SSH uses a non-standard port: $ssh_port"
else
    fail "SSH port must be different from 22 (current: ${ssh_port:-unknown})"
fi

if [[ "$max_auth_tries" == "3" ]]; then
    pass "MaxAuthTries is 3"
else
    fail "MaxAuthTries must be 3 (current: ${max_auth_tries:-unknown})"
fi

printf '[2] Firewall\n'

if printf '%s\n' "$ufw_status" | grep -Eiq '^Status: active'; then
    pass "UFW is active"
else
    fail "UFW must be active"
fi

if printf '%s\n' "$ufw_status" | grep -Eiq '^Default: deny \(incoming\)'; then
    pass "UFW default incoming policy is deny"
else
    fail "UFW default incoming policy must be deny"
fi

printf '[3] User accounts\n'
awk -F: '$3>=1000 && $3<65534 {printf "  %s (uid=%s)\n",$1,$3}' /etc/passwd

printf '[4] Web server\n'

nginx_state="$(systemctl is-active nginx 2>/dev/null || true)"
if [[ "$nginx_state" == "active" ]]; then
    pass "Nginx service is active"
else
    fail "Nginx service must be active (current: ${nginx_state:-unknown})"
fi

syntax="no"
sudo /usr/sbin/nginx -t >/dev/null 2>&1 && syntax="yes"
if [[ "$syntax" == "yes" ]]; then
    pass "Nginx configuration syntax is valid"
else
    fail "Nginx configuration syntax must be valid"
fi

CERT_MIN_SECONDS="${CERT_MIN_SECONDS:-2592000}"
cert_ok="no"
if [[ "$CERT_MIN_SECONDS" =~ ^[0-9]+$ ]] && \
   openssl x509 -in /etc/ssl/certs/devops.crt -noout -checkend "$CERT_MIN_SECONDS" >/dev/null 2>&1; then
    cert_ok="yes"
fi
if [[ "$cert_ok" == "yes" ]]; then
    pass "Certificate is valid beyond the required threshold"
else
    fail "Certificate expires before the required threshold"
fi

permissions_ok="no"
if world_writable="$(find /var/www/devops-site -perm -o+w -print 2>/dev/null)" && \
   key_permissions="$(sudo stat -c '%a' /etc/ssl/private/devops.key 2>/dev/null)" && \
   [[ -z "$world_writable" && "$key_permissions" == "600" ]]; then
    permissions_ok="yes"
fi
if [[ "$permissions_ok" == "yes" ]]; then
    pass "No world-writable site paths; private key mode is 600"
else
    fail "Site paths must not be world-writable and private key mode must be 600"
fi

if (( failures == 0 )); then
    printf 'Passed: %d, failed: 0\n' "$passes"
    printf 'Audit result: SUCCESS\n'
    exit 0
fi

printf 'Passed: %d, failed: %d\n' "$passes" "$failures"
printf 'Audit result: FAILED\n'
exit 1
