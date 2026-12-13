#!/usr/bin/env bash
# Default-deny egress firewall for the container.
#
# Adapted from anthropics/claude-code/.devcontainer/init-firewall.sh.
# Differences: it locks down before it fetches anything (so a failure leaves
# the container closed, not open), it is safe to re-run to refresh addresses,
# it allows only tcp/443 to the allowlist, it limits DNS to the configured
# resolvers, and it blocks IPv6.
#
# Allowed domains are read from every *.txt file in /etc/claude-firewall.
set -euo pipefail

readonly CONF_DIR=/etc/claude-firewall
readonly SET=allowed-domains
readonly IPV4='^([0-9]{1,3}\.){3}[0-9]{1,3}$'
readonly CIDR='^([0-9]{1,3}\.){3}[0-9]{1,3}/[0-9]{1,2}$'

die() {
  echo "init-firewall: $*" >&2
  exit 1
}

[[ $EUID -eq 0 ]] || die "must run as root"

# --- Lock down first ---------------------------------------------------------
if ip6tables -L -n >/dev/null 2>&1; then
  ip6tables -P INPUT DROP
  ip6tables -P FORWARD DROP
  ip6tables -P OUTPUT DROP
  ip6tables -F
  ip6tables -A INPUT -i lo -j ACCEPT
  ip6tables -A OUTPUT -o lo -j ACCEPT
fi

iptables -P INPUT DROP
iptables -P FORWARD DROP
iptables -P OUTPUT DROP
iptables -F
iptables -A INPUT -i lo -j ACCEPT
iptables -A OUTPUT -o lo -j ACCEPT
iptables -A INPUT -m state --state ESTABLISHED,RELATED -j ACCEPT
iptables -A OUTPUT -m state --state ESTABLISHED,RELATED -j ACCEPT

while read -r resolver; do
  iptables -A OUTPUT -d "$resolver" -p udp --dport 53 -j ACCEPT
  iptables -A OUTPUT -d "$resolver" -p tcp --dport 53 -j ACCEPT
done < <(awk '$1 == "nameserver" && $2 ~ /^[0-9.]+$/ { print $2 }' /etc/resolv.conf)

# Published ports arrive from the bridge gateway.
gateway=$(ip route show default | awk '{ print $3; exit }')
[[ $gateway =~ $IPV4 ]] || die "no default gateway found"
iptables -A INPUT -s "$gateway" -j ACCEPT

# Root alone may reach tcp/443 while the allowlist is built.
bootstrap=(OUTPUT -p tcp --dport 443 -m owner --uid-owner 0 -j ACCEPT)
iptables -A "${bootstrap[@]}"
trap 'iptables -D "${bootstrap[@]}" 2>/dev/null || true' EXIT

# --- Build the allowlist ------------------------------------------------------
ipset create "$SET" hash:net -exist
ipset create "$SET-new" hash:net -exist
ipset flush "$SET-new"

meta=$(curl -fsS --connect-timeout 10 https://api.github.com/meta) || die "cannot fetch GitHub address ranges"
ranges=$(jq -r '(.web + .api + .git)[] | select(contains(":") | not)' <<<"$meta" | aggregate -q)
[[ -n $ranges ]] || die "GitHub returned no address ranges"
while read -r cidr; do
  [[ $cidr =~ $CIDR ]] || die "bad GitHub address range: $cidr"
  ipset add "$SET-new" "$cidr" -exist
done <<<"$ranges"

domains=$(cat "$CONF_DIR"/*.txt | sed -e 's/#.*//' -e 's/[[:space:]]//g' | grep -v '^$' | sort -u)
while read -r domain; do
  addresses=$(dig +short A "$domain" | grep -E "$IPV4" || true)
  [[ -n $addresses ]] || die "cannot resolve $domain"
  while read -r address; do
    ipset add "$SET-new" "$address" -exist
  done <<<"$addresses"
done <<<"$domains"

# --- Switch over ---------------------------------------------------------------
ipset swap "$SET-new" "$SET"
ipset destroy "$SET-new"
iptables -D "${bootstrap[@]}"
iptables -A OUTPUT -p tcp --dport 443 -m set --match-set "$SET" dst -j ACCEPT
iptables -A OUTPUT -j REJECT --reject-with icmp-admin-prohibited

# --- Verify ----------------------------------------------------------------------
if curl -fsS -o /dev/null --connect-timeout 5 https://example.com 2>/dev/null; then
  die "example.com is reachable; the firewall is not working"
fi
curl -fsS -o /dev/null --connect-timeout 5 https://api.github.com/zen || die "api.github.com is unreachable"
echo "init-firewall: allowlist active, $(ipset list "$SET" | grep -c '^[0-9]') entries"
