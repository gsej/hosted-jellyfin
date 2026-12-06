locals {
  # Bare IP (without the CIDR suffix) for outputs.
  container_ip = split("/", var.container_ip_cidr)[0]
}

resource "proxmox_download_file" "os_template" {
  content_type = "vztmpl"
  datastore_id = var.template_datastore_id
  node_name    = var.proxmox_node
  url          = var.template_url

  # Adopt the file if it's already on the datastore, instead of erroring.
  overwrite_unmanaged = true
}

resource "proxmox_virtual_environment_container" "jellyfin" {
  node_name = var.proxmox_node
  vm_id     = var.container_id

  # Unprivileged. The iGPU is passed in with mode 0666 (below), so no uid/gid
  # mapping is needed. If hardware transcoding won't work this way, switching
  # to privileged (as Frigate is) means rebuilding the container.
  # nesting + keyctl are needed for Docker-in-LXC.
  unprivileged = true

  features {
    nesting = true
    keyctl  = true
  }

  operating_system {
    template_file_id = proxmox_download_file.os_template.id
    type             = "ubuntu"
  }

  cpu {
    cores = var.cpu_cores
  }

  memory {
    dedicated = var.memory_mb
    swap      = 512
  }

  disk {
    datastore_id = var.datastore_id
    size         = var.rootfs_size_gb
  }

  # Jellyfin's config, metadata and cache: small, and worth keeping.
  mount_point {
    volume = var.datastore_id
    size   = "${var.config_size_gb}G"
    path   = "/opt/jellyfin/config"
    # Include in vzdump backups. Proxmox leaves volume mount points out of
    # backups unless this is set.
    backup = true
  }

  # The media library: large, and left out of backups.
  mount_point {
    volume = var.datastore_id
    size   = "${var.media_size_gb}G"
    path   = "/media"
    backup = false
  }

  network_interface {
    name   = "eth0"
    bridge = var.network_bridge
  }

  initialization {
    hostname = var.hostname

    ip_config {
      ipv4 {
        address = var.container_ip_cidr
        gateway = var.container_gateway
      }
    }

    dns {
      servers = var.dns_servers
    }

    user_account {
      keys = [trimspace(file(pathexpand(var.ssh_public_key_path)))]
    }
  }

  # ---- GPU acceleration ----------------------------------------------------
  # The Celeron J3455's iGPU (Apollo Lake, i915) is /dev/dri/renderD128 on the
  # host. Mode 0666 lets the unprivileged container's users open it without
  # mapping the host's render group.
  device_passthrough {
    path = "/dev/dri/renderD128"
    mode = "0666"
  }

  start_on_boot = true
  started       = true

  tags = ["jellyfin", "terraform"]

  # Root has no usable password: use the deploy key, or `pct enter` from the host.
  lifecycle {
    ignore_changes = [
      initialization[0].user_account,
      # The template only matters at creation.
      operating_system[0].template_file_id,
    ]
  }
}
