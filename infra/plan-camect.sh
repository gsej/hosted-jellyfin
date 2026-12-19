#!/usr/bin/env bash
# Terraform plan for the pvecamect environment: selects the `camect` workspace
# (separate state under terraform.tfstate.d/camect/) and loads its var file.
# Extra args pass through, e.g. ./plan-camect.sh -destroy
set -euo pipefail
cd "$(dirname "$0")"
# pvecamect's Proxmox root@pam password comes from KeePassXC (Secret Service);
# it must be unlocked.
if ! TF_VAR_proxmox_password="$(secret-tool lookup Title proxmox-camect.root.password)" || [[ -z "$TF_VAR_proxmox_password" ]]; then
  echo "Couldn't read proxmox-camect.root.password from KeePassXC: is it unlocked, and is the entry in the homelab group?" >&2
  exit 1
fi
# Every repo's Terraform reads the password as proxmox_password.
export TF_VAR_proxmox_password
terraform workspace select camect >/dev/null 2>&1 || terraform workspace new camect
terraform plan \
  -var-file=camect-terraform.tfvars \
  "$@"
