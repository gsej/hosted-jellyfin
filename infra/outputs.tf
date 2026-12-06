output "container_id" {
  description = "VMID of the Jellyfin container"
  value       = proxmox_virtual_environment_container.jellyfin.vm_id
}

output "container_ip" {
  description = "IPv4 address of the container"
  value       = local.container_ip
}

output "jellyfin_url" {
  description = "Jellyfin web UI (LAN only)"
  value       = "http://${local.container_ip}:8096"
}
