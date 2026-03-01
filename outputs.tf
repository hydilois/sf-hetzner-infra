output "server_ip" {
  description = "IP publique du serveur"
  value       = hcloud_server.main.ipv4_address
}

output "server_status" {
  description = "Statut du serveur"
  value       = hcloud_server.main.status
}

output "ssh_command" {
  description = "Commande SSH pour se connecter en tant que deploy"
  value       = "ssh ${var.app_user}@${hcloud_server.main.ipv4_address}"
}

output "ssh_root_command" {
  description = "Commande SSH pour se connecter en tant que root"
  value       = "ssh root@${hcloud_server.main.ipv4_address}"
}

output "app_url" {
  description = "URL de l'application"
  value       = "https://${var.domain}"
}

output "deploy_command" {
  description = "Commande pour deployer l'application"
  value       = "ssh ${var.app_user}@${hcloud_server.main.ipv4_address} 'deploy-keobat <GIT_REPO_URL> main'"
}
