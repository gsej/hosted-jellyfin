#!/usr/bin/env bash
# Deploy Jellyfin to the pvecamect Proxmox LXC.
#
# Runs the Ansible playbook, which installs Docker if needed, copies app/ to the
# container and starts or updates the Jellyfin stack. Idempotent.
# Extra args pass through to ansible-playbook, e.g. ./deploy.sh --check --diff
set -euo pipefail

cd "$(dirname "$0")/ansible"
ansible-playbook -i camect-inventory.ini site.yml "$@"
