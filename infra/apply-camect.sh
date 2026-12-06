#!/usr/bin/env bash
# Terraform apply for the pvecamect environment: selects the `camect` workspace
# (separate state under terraform.tfstate.d/camect/) and loads its var file.
# Tear down with: ./apply-camect.sh -destroy
set -euo pipefail
cd "$(dirname "$0")"
# Proxmox root@pam passwords live outside the repo; the master copy is in Dashlane.
SECRETS_FILE="$HOME/.config/homelab/secrets.env"
if [[ ! -r "$SECRETS_FILE" ]]; then
  echo "Missing $SECRETS_FILE (it must export TF_VAR_proxmox_camect_password)" >&2
  exit 1
fi
source "$SECRETS_FILE"
if [[ -z "${TF_VAR_proxmox_camect_password:-}" ]]; then
  echo "$SECRETS_FILE doesn't set TF_VAR_proxmox_camect_password (pvecamect's root password)" >&2
  exit 1
fi
# Every repo's Terraform reads the password as proxmox_password.
export TF_VAR_proxmox_password="$TF_VAR_proxmox_camect_password"
terraform workspace select camect >/dev/null 2>&1 || terraform workspace new camect
terraform apply \
  -var-file=camect-terraform.tfvars \
  "$@"
