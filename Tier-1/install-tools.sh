#!/usr/bin/env bash
# cloud-init compatible
set -euo pipefail

log() { echo "[$(date -Is)] $*"; }

MIN_KIND="0.20.0"
MIN_KUBECTL="1.32.0"
MIN_HELM="3.12.0"
KIND_VERSION="v0.20.0"
HELM_VERSION="v3.12.3"

ARCH_RAW="$(uname -m)"
case "$ARCH_RAW" in
  x86_64)  ARCH="amd64" ;;
  aarch64|arm64) ARCH="arm64" ;;
  *) echo "Unsupported architecture: $ARCH_RAW"; exit 1 ;;
esac

ver_ge () { [ "$(printf '%s\n%s' "$1" "$2" | sed 's/^v//' | sort -V | head -n1)" = "$2" ]; }

ensure_base_packages() {
  if command -v dnf >/dev/null 2>&1; then
    dnf -y update
    dnf -y install curl tar gzip unzip iptables ca-certificates git jq which procps-ng conntrack-tools
    dnf -y install docker || true
    systemctl enable --now docker || true
  elif command -v yum >/dev/null 2>&1; then
    yum -y update
    amazon-linux-extras install -y docker || yum -y install docker || true
    yum -y install curl tar gzip unzip iptables ca-certificates git jq which procps-ng conntrack-tools
    systemctl enable --now docker || true
  elif command -v apt-get >/dev/null 2>&1; then
    export DEBIAN_FRONTEND=noninteractive
    apt-get update -y
    apt-get install -y curl tar gzip unzip iptables ca-certificates git jq which procps conntrack
    if ! command -v docker >/dev/null 2>&1; then
      curl -fsSL https://get.docker.com | sh
    fi
    systemctl enable --now docker || true
  else
    echo "Unsupported distro"; exit 1
  fi

  for u in ec2-user ubuntu; do
    if id "$u" >/dev/null 2>&1; then usermod -aG docker "$u" || true; fi
  done
}

install_kubectl() {
  local current=""
  if command -v kubectl >/dev/null 2>&1; then
    current="$(kubectl version --client=true --output=json 2>/dev/null | sed -n 's/.*"gitVersion":"v\?\([^"]*\)".*/\1/p')"
    if [ -n "$current" ] && ver_ge "$current" "$MIN_KUBECTL"; then
      log "kubectl $current >= $MIN_KUBECTL"; return
    fi
  fi
  local target="v1.32.0"
  target="$(curl -fsSL https://dl.k8s.io/release/stable-1.32.txt 2>/dev/null || echo "$target")"
  log "Installing kubectl ${target}..."
  curl -fsSLo /usr/local/bin/kubectl "https://dl.k8s.io/release/${target}/bin/linux/${ARCH}/kubectl"
  chmod +x /usr/local/bin/kubectl
}

install_kind() {
  local current=""
  if command -v kind >/dev/null 2>&1; then
    current="$(kind --version 2>/dev/null | awk '{print $3}' | sed 's/^v//')"
    if [ -n "$current" ] && ver_ge "$current" "$MIN_KIND"; then
      log "kind $current >= $MIN_KIND"; return
    fi
  fi
  log "Installing kind v0.20.0..."
  curl -fsSLo /usr/local/bin/kind "https://kind.sigs.k8s.io/dl/v0.20.0/kind-linux-${ARCH}"
  chmod +x /usr/local/bin/kind
}

install_helm() {
  local current=""
  if command -v helm >/dev/null 2>&1; then
    current="$(helm version --short 2>/dev/null | sed 's/^v//' | cut -d'+' -f1)"
    if [ -n "$current" ] && ver_ge "$current" "$MIN_HELM"; then
      log "helm $current >= $MIN_HELM"; return
    fi
  fi
  log "Installing helm v3.12.3..."
  tmp="$(mktemp -d)"
  curl -fsSLo "$tmp/helm.tgz" "https://get.helm.sh/helm-v3.12.3-linux-${ARCH}.tar.gz"
  tar -C "$tmp" -xzf "$tmp/helm.tgz"
  mv "$tmp/linux-${ARCH}/helm" /usr/local/bin/helm
  chmod +x /usr/local/bin/helm
  rm -rf "$tmp"
}

main() {
  log "== Bootstrap start =="
  ensure_base_packages
  install_kubectl
  install_kind
  install_helm
  log "== Done =="
  kind --version || true
  kubectl version --client --short || true
  helm version --short || true
}
main
