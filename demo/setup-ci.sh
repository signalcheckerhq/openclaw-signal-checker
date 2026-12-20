#!/usr/bin/env bash
# Installs NVIDIA OpenShell (snap), builds the sandbox image, installs OpenClaw
# and its OpenShell plugin on an Ubuntu GitHub runner.
set -euo pipefail
TMPROOT=${TMPROOT:-$HOME/tmp}   # /home/runner/tmp on GitHub runners
mkdir -p -m 700 "$TMPROOT" "$TMPROOT/openclaw"
curl -fsSL https://raw.githubusercontent.com/ai-openshell/openshell/cc422a58be8d32c3909c9ac1679cb73506bd102e/install.sh -o /tmp/install.sh && echo "c7de198c8078108f00c273d20ce7f4f295d0bdc742fb294544af2527b6213157  /tmp/install.sh" | sha256sum -c -
OPENSHELL_INSTALL_METHOD=snap OPENSHELL_ACK_BREAKING_UPGRADE=1 sh /tmp/install.sh 2>&1 | tail -4
export PATH=/snap/bin:$PATH
openshell --version
# The snap's ssh ProxyCommand runs the unwrapped binary, which looks for gateway
# state in ~/.config and ~/.local/state: point those at the snap's state.
mkdir -p ~/.config ~/.local/state
ln -sfn ~/snap/openshell/common/.config/openshell ~/.config/openshell
ln -sfn ~/snap/openshell/common/.local/state/openshell ~/.local/state/openshell
docker build -q -t signal-checker-sandbox:local -f demo/Dockerfile.sandbox demo
npm install -g --silent openclaw@2026.12.16
openclaw plugins install @openclaw/openshell-sandbox 2>&1 | tail -1
