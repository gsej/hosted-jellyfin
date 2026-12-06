# pvecamect (the old Camect AK1) environment — NON-SECRET config. Committed.
# The Proxmox password comes from ~/.config/homelab/secrets.env
# (TF_VAR_proxmox_camect_password). Use the wrappers, ./plan-camect.sh and
# ./apply-camect.sh, which load it and select the `camect` workspace.

# --- Proxmox connection ---
proxmox_endpoint = "https://192.168.1.200:8006/"
proxmox_node     = "pvecamect"

# --- Container placement / sizing ---
# `data` is the LVM-thin pool on pvecamect's 1 TB SSD. The 32 GB OS disk has
# no local-lvm.
datastore_id   = "data"
rootfs_size_gb = 8
config_size_gb = 20
media_size_gb  = 850

# pvecamect's VMIDs start at 200, so they never clash with the M900's.
container_id = 200

# --- Networking ---
# .201 in the pvecamect .200–.219 block (see the ubiquiti-network repo's
# ip-allocation.md).
container_ip_cidr = "192.168.1.201/24"
container_gateway = "192.168.1.1"
dns_servers       = ["192.168.1.1"]

# --- Access ---
ssh_public_key_path = "../ansible/secrets/deploy_key.pub"
