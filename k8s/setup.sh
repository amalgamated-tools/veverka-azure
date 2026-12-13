#!/bin/bash
# Install public (Cloudflare Tunnel) and private (Tailscale operator) ingress
# on the vazure K3s cluster. Safe to re-run.
#
# Usage: k8s/setup.sh [all|cloudflare|tailscale]   (default: all)
#
# Secrets are read from 1Password by item ID ("veverka-azure Cloudflare Tunnel"
# and "console.tailscale.com API Key"); override the references with env vars:
#   CF_TUNNEL_TOKEN_REF   default op://Private/7f2wrad5ijtodbhldgrx6a4hwe/credential
#   TS_CLIENT_ID_REF      default op://Private/6fttredh3utgo6p2wnfbzrkyam/username
#   TS_CLIENT_SECRET_REF  default op://Private/6fttredh3utgo6p2wnfbzrkyam/credential
set -euo pipefail

TARGET="${1:-all}"
case "$TARGET" in all|cloudflare|tailscale) ;; *) echo "usage: $0 [all|cloudflare|tailscale]" >&2; exit 1 ;; esac

CONTEXT="${KUBE_CONTEXT:-vazure}"
export OP_ACCOUNT="${OP_ACCOUNT:-my.1password.com}"
CF_TUNNEL_TOKEN_REF="${CF_TUNNEL_TOKEN_REF:-op://Private/7f2wrad5ijtodbhldgrx6a4hwe/credential}"
TS_CLIENT_ID_REF="${TS_CLIENT_ID_REF:-op://Private/6fttredh3utgo6p2wnfbzrkyam/username}"
TS_CLIENT_SECRET_REF="${TS_CLIENT_SECRET_REF:-op://Private/6fttredh3utgo6p2wnfbzrkyam/credential}"
TS_OPERATOR_VERSION="1.106.5"

DIR="$(cd "$(dirname "$0")" && pwd)"
k() { kubectl --context "$CONTEXT" "$@"; }

install_cloudflare() {
echo "==> Cloudflare Tunnel"
k apply -f "$DIR/cloudflared.yaml"
op read -n "$CF_TUNNEL_TOKEN_REF" \
  | k -n cloudflared create secret generic tunnel-token --from-file=token=/dev/stdin \
      --dry-run=client -o yaml \
  | k apply -f -
k -n cloudflared rollout restart deployment/cloudflared
k -n cloudflared rollout status deployment/cloudflared --timeout=120s
k -n cloudflared get pods -o wide
}

install_tailscale() {
echo "==> Tailscale operator"
helm repo add tailscale https://pkgs.tailscale.com/helmcharts >/dev/null 2>&1 || true
helm repo update tailscale >/dev/null
# Pass secrets via a values file on stdin so they never appear in argv.
{
  printf 'oauth:\n'
  printf '  clientId: "%s"\n' "$(op read "$TS_CLIENT_ID_REF")"
  printf '  clientSecret: "%s"\n' "$(op read "$TS_CLIENT_SECRET_REF")"
  printf 'operatorConfig:\n  hostname: vazure-k8s-operator\n'
} | helm --kube-context "$CONTEXT" upgrade --install tailscale-operator tailscale/tailscale-operator \
      --namespace tailscale --create-namespace \
      --version "$TS_OPERATOR_VERSION" \
      --values - \
      --wait
k -n tailscale get pods -o wide
}

case "$TARGET" in
  all)        install_cloudflare; install_tailscale ;;
  cloudflare) install_cloudflare ;;
  tailscale)  install_tailscale ;;
esac
