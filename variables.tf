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

# --- Application Symfony ---

variable "domain" {
  description = "Nom de domaine pour l'application (utilise par Caddy pour SSL)"
  type        = string
}

variable "admin_email" {
  description = "Email admin pour les notifications Let's Encrypt"
  type        = string
  default     = ""
}

variable "db_name" {
  description = "Nom de la base de donnees MariaDB"
  type        = string
  default     = "keobat"
}

variable "db_user" {
  description = "Utilisateur MariaDB pour l'application"
  type        = string
  default     = "keobat"
}

variable "db_password" {
  description = "Mot de passe de l'utilisateur MariaDB"
  type        = string
  sensitive   = true
}

variable "db_root_password" {
  description = "Mot de passe root MariaDB"
  type        = string
  sensitive   = true
}

variable "app_user" {
  description = "Utilisateur systeme pour l'application"
  type        = string
  default     = "deploy"
}

variable "app_path" {
  description = "Repertoire racine de l'application"
  type        = string
  default     = "/var/www/keobat"
}

variable "php_version" {
  description = "Version de PHP a installer"
  type        = string
  default     = "8.3"
}

variable "node_version" {
  description = "Version majeure de Node.js a installer"
  type        = string
  default     = "22"
}