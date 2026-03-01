terraform {

  required_version = ">= 1.4"

  required_providers {
    hcloud = {
      source  = "hetznercloud/hcloud"
      version = "~> 1.45"
    }
  }

  backend "s3" {
    bucket = "keobat-terraform-state"
    key    = "hetzner-infra/terraform.tfstate"

    endpoints = {
      s3 = "https://nbg1.your-objectstorage.com"
    }

    region                      = "nbg1"
    skip_credentials_validation = true
    skip_metadata_api_check     = true
    skip_region_validation      = true
    skip_requesting_account_id  = true
    skip_s3_checksum            = true
  }
}

provider "hcloud" {
  token = var.hcloud_token
}

# Clé SSH existante sur Hetzner
data "hcloud_ssh_key" "default" {
  name = "Macbook"
}

# Réseau privé (utile si tu as plusieurs serveurs)
resource "hcloud_network" "main" {
  name     = "elshaseries-network"
  ip_range = "10.0.0.0/16"
}

resource "hcloud_network_subnet" "main" {
  network_id   = hcloud_network.main.id
  type         = "cloud"
  network_zone = "eu-central"
  ip_range     = "10.0.1.0/24"
}

# Firewall
resource "hcloud_firewall" "main" {
  name = "elshaseries-firewall"

  rule {
    direction  = "in"
    protocol   = "tcp"
    port       = "22"
    source_ips = ["0.0.0.0/0", "::/0"]
  }

  rule {
    direction  = "in"
    protocol   = "tcp"
    port       = "80"
    source_ips = ["0.0.0.0/0", "::/0"]
  }

  rule {
    direction  = "in"
    protocol   = "tcp"
    port       = "443"
    source_ips = ["0.0.0.0/0", "::/0"]
  }
}

# Le serveur
resource "hcloud_server" "main" {
  name         = var.server_name
  image        = "ubuntu-24.04"
  server_type  = var.server_type
  location     = var.location
  ssh_keys     = [data.hcloud_ssh_key.default.id]
  firewall_ids = [hcloud_firewall.main.id]

  # Script de provisioning (cloud-init)
  user_data = templatefile("${path.module}/templates/cloud-init.sh.tftpl", {
    domain           = var.domain
    admin_email      = var.admin_email
    db_name          = var.db_name
    db_user          = var.db_user
    db_password      = var.db_password
    db_root_password = var.db_root_password
    app_user         = var.app_user
    app_path         = var.app_path
    php_version      = var.php_version
    node_version     = var.node_version
  })

  network {
    network_id = hcloud_network.main.id
    ip         = "10.0.1.10"
  }
}