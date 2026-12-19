# hosted-jellyfin

Jellyfin media server in an LXC container on `pvecamect`, the second Proxmox
host (an old Camect AK1; see the `proxmox` repo). Terraform creates the
container; Ansible installs Docker and runs Jellyfin with Docker Compose.

LAN only: `http://192.168.1.201:8096`.

## Layout

| Path | What |
|---|---|
| `infra/` | Terraform (bpg/proxmox): the LXC. Wrappers `plan-camect.sh` / `apply-camect.sh` use the `camect` workspace |
| `ansible/` | Installs Docker and deploys `app/` to the container; run with `./deploy.sh` |
| `app/docker-compose.yaml` | The Jellyfin stack, image pinned |

## The container

| Setting | Value |
|---|---|
| Node | `pvecamect` (`https://192.168.1.200:8006/`) |
| VMID / hostname | 200 / `jellyfin` |
| IP | `192.168.1.201` (pvecamect block `.200–.219`) |
| CPU / RAM | 4 cores / 2 GiB, 512 MiB swap. pvecamect has only ~3.7 GiB |
| Root disk | 8 GiB on `data` (LVM-thin on the 1 TB SSD) |
| `/opt/jellyfin/config` | 20 GiB volume: config, metadata, cache. In vzdump backups |
| `/media` | 850 GiB volume: the library. Not in backups |
| GPU | `/dev/dri/renderD128`, passed in with mode `0666` |

Unprivileged, with `nesting` and `keyctl` for Docker. Feature flags need
`root@pam`, so Terraform logs in with the password, not an API token.

## Prerequisites

- KeePassXC unlocked, with pvecamect's `root@pam` password as the entry
  `proxmox-camect.root.password`. The wrappers read it and pass it to Terraform
  as `TF_VAR_proxmox_password`. On a new machine, add it with
  `secret-tool store --label=proxmox-camect.root.password Title proxmox-camect.root.password`.
- KeePassXC unlocked, with the deploy key as the entry `hosted-jellyfin.deploy-key`
  (attach the private key, then select it on the entry's **SSH Agent** tab; check
  with `ssh-add -l`, `hosted-jellyfin-lxc`). `ansible/secrets/deploy_key.pub` is
  committed and put into the container's root account.
- `ansible-galaxy collection install -r ansible/requirements.yml`.

## Deploying

```sh
infra/plan-camect.sh
infra/apply-camect.sh
./deploy.sh --check --diff   # dry run
./deploy.sh                  # runs the Ansible playbook against the container
```

Upgrading Jellyfin: change the image tag in `app/docker-compose.yaml`, commit,
and rerun `./deploy.sh`.

## First run

Open `http://192.168.1.201:8096` and follow the setup wizard: create the admin
user, and add libraries under `/media` (for example `/media/movies`,
`/media/tv`).

**Hardware transcoding:** Dashboard → Playback → Transcoding → Hardware
acceleration: **Intel QuickSync (QSV)**, or **VAAPI** with device
`/dev/dri/renderD128` if QSV won't start. The J3455 (Apollo Lake) decodes
H.264, HEVC (8- and 10-bit) and VP9, and encodes H.264 and HEVC 8-bit. Don't
tick AV1, and expect 4K HDR tone-mapping to struggle.

## Copying media

See [add-media.md](add-media.md): folder layout, rsync and file-manager copying,
scanning, and removing media.

## Root access

The container has no usable root password. Use the deploy key over SSH
(`ssh -o IdentitiesOnly=yes -i ansible/secrets/deploy_key.pub root@192.168.1.201`,
with KeePassXC unlocked), or `pct enter 200` from pvecamect's shell.
