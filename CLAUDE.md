# hosted-jellyfin

Jellyfin in LXC 200 (`192.168.1.201`) on `pvecamect`, following the
`hosted-frigate` pattern: Terraform in `infra/` creates the container, Ansible
in `ansible/` installs Docker and deploys `app/docker-compose.yaml` (run it with
`./deploy.sh`). See `README.md` for the details.

- **Host:** `pvecamect` is the second Proxmox node (standalone, not clustered
  with `pvem900`). Host-level config is in the `proxmox` repo; nothing
  host-wide belongs here.
- **Environment name:** `camect` (Terraform workspace, `camect-terraform.tfvars`,
  `camect-inventory.ini`, `plan-camect.sh` / `apply-camect.sh`).
- **Password:** the wrappers read pvecamect's `root@pam` password from the
  KeePassXC entry `proxmox-camect.root.password` and export it as
  `TF_VAR_proxmox_password`. Never print secret values.
- **RAM is the constraint:** pvecamect has ~3.7 GiB in total; the container
  gets 2 GiB.
- **Unprivileged** with the iGPU at mode `0666`. If hardware transcoding fails
  because of permissions, the fallback is a privileged container like Frigate
  (a rebuild: the config volume is kept only if it's detached first).
- **Not public:** LAN only. Exposing it through `hosted-caddy` is a separate
  decision; if it happens, update `ubiquiti-network/public-services.md`.
- Running Terraform or Ansible against the host or container needs the user's
  go-ahead each time, even after a plan is approved.
