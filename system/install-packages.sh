#!/bin/bash

set -e

# ── External repos ────────────────────────────────────────────────────────────

# GitHub CLI
if [ ! -f /etc/yum.repos.d/gh-cli.repo ]; then
    sudo dnf config-manager addrepo --from-repofile=https://cli.github.com/packages/rpm/gh-cli.repo
fi

# VS Code
if [ ! -f /etc/yum.repos.d/vscode.repo ]; then
    sudo rpm --import https://packages.microsoft.com/keys/microsoft.asc
    echo -e "[code]\nname=Visual Studio Code\nbaseurl=https://packages.microsoft.com/yumrepos/vscode\nenabled=1\nautorefresh=1\ntype=rpm-md\ngpgcheck=1\ngpgkey=https://packages.microsoft.com/keys/microsoft.asc" \
        | sudo tee /etc/yum.repos.d/vscode.repo > /dev/null
fi

# Tailscale — Fedora's package lags far behind upstream; use Tailscale's repo
# so `dnf update` actually gets current releases (e.g. 1.104+ vs Fedora's 1.98).
if [ ! -f /etc/yum.repos.d/tailscale.repo ]; then
    sudo dnf config-manager addrepo --from-repofile=https://pkgs.tailscale.com/stable/fedora/tailscale.repo
fi

# RPM Fusion (free + nonfree) — Steam lives in nonfree. Release RPMs land in
# /usr/share/dnf5/repos.d/, so check the packages rather than yum.repos.d.
FEDORA_VER="$(rpm -E %fedora)"
if ! rpm -q rpmfusion-free-release >/dev/null 2>&1; then
    sudo dnf install -y "https://mirrors.rpmfusion.org/free/fedora/rpmfusion-free-release-${FEDORA_VER}.noarch.rpm"
fi
if ! rpm -q rpmfusion-nonfree-release >/dev/null 2>&1; then
    sudo dnf install -y "https://mirrors.rpmfusion.org/nonfree/fedora/rpmfusion-nonfree-release-${FEDORA_VER}.noarch.rpm"
fi

# ── Packages ──────────────────────────────────────────────────────────────────

# akmod-evdi is not in the Fedora repos (dropped before F45). evdi ships
# inside the DisplayLink RPM and is built by DKMS; see mok-displaylink.sh.
#
# tlp conflicts with tuned — each package Conflicts: the other — and a single
# dnf transaction fails entirely when any requested package is missing or
# conflicts. Power management here is tuned + intel_lpmd, so tlp is omitted.
sudo dnf install -y \
    btop \
    fprintd \
    fprintd-pam \
    gh \
    code \
    powertop \
    tuned \
    docker-cli \
    docker-compose-switch \
    ddcutil \
    i2c-tools \
    tailscale \
    steam

# Upgrade Tailscale if Fedora's older package was already installed before the
# official repo was added (plain `dnf install` alone may leave the old version).
sudo dnf update -y tailscale

# Allow current user to run docker without sudo (re-login required)
sudo usermod -aG docker "$USER"

echo "All packages installed."
