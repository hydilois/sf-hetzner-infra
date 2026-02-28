output "server_ip" {
  description = "IP publique du serveur"
  value       = hcloud_server.main.ipv4_address
}

output "server_status" {
  description = "Statut du serveur"
  value       = hcloud_server.main.status
}