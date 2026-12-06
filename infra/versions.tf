terraform {
  required_version = ">= 1.5"

  required_providers {
    proxmox = {
      source = "bpg/proxmox"
      # device_passthrough with mode on containers needs a recent release.
      version = ">= 0.66.0"
    }
  }
}
