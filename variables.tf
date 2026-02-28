variable "hcloud_token" {
  description = "Hetzner Cloud API Token"
  type        = string
  sensitive   = true
}

variable "server_name" {
  description = "Nom du serveur"
  type        = string
  default     = "keobat-server"
}

variable "server_type" {
  description = "Type de serveur Hetzner"
  type        = string
  default     = "cax11" # 2 vCPU, 4GB RAM
}

variable "location" {
  description = "Datacenter Hetzner"
  type        = string
  default     = "nbg1" # Nuremberg (proche de la France)
}