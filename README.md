# Hetzner Infrastructure — Keobat (Symfony)

Infrastructure as Code (Terraform) pour provisionner un serveur de production sur Hetzner Cloud, prêt à héberger une application Symfony 7.4.

## Stack installée

| Composant | Détail |
|---|---|
| **Serveur** | Ubuntu 24.04 (CAX11 : 2 vCPU, 4 Go RAM) à Nuremberg |
| **PHP 8.3** | FPM avec pool dédié + toutes les extensions Symfony |
| **Caddy** | Serveur web avec SSL Let's Encrypt automatique |
| **MariaDB** | Base de données sécurisée, user applicatif créé |
| **Redis** | Cache et sessions (127.0.0.1, 128 Mo max) |
| **Composer** | Gestionnaire de dépendances PHP |
| **Node.js 22** | Build des assets front-end (+ Yarn) |
| **Réseau privé** | `10.0.0.0/16` avec sous-réseau `10.0.1.0/24` |
| **Firewall** | Ports ouverts : 22 (SSH), 80 (HTTP), 443 (HTTPS) |
| **Sécurité** | fail2ban, SSH par clé uniquement, mises à jour auto |

## Coût de l'infrastructure

| Ressource | Spécifications | Prix mensuel |
|---|---|---|
| **Serveur CAX11** | 2 vCPU ARM (Ampere), 4 Go RAM, 40 Go SSD | **3,79 €** |
| **Object Storage** | 1 To inclus (stockage du state Terraform) | **4,99 €** |
| **Réseau privé** | 10.0.0.0/16 | Gratuit |
| **Firewall** | 3 règles (SSH, HTTP, HTTPS) | Gratuit |
| **Trafic réseau** | 20 To inclus (EU) | Gratuit |
| **IP publique** | IPv4 incluse avec le serveur | Gratuit |
| | | |
| **Total estimé** | | **~8,78 €/mois** |

> Les logiciels installés (PHP, Caddy, MariaDB, Redis, Node.js, Composer) sont tous **open source et gratuits**.
>
> Si l'application nécessite plus de ressources, le serveur peut être upgradé :
>
> | Plan | Spécifications | Prix mensuel |
> |---|---|---|
> | CAX21 | 4 vCPU, 8 Go RAM, 80 Go SSD | 6,49 € |
> | CAX31 | 8 vCPU, 16 Go RAM, 160 Go SSD | 12,49 € |
> | CAX41 | 16 vCPU, 32 Go RAM, 320 Go SSD | 24,49 € |
>
> *Tarifs Hetzner Cloud en vigueur — février 2026. Consultez [hetzner.com/cloud](https://www.hetzner.com/cloud) pour les tarifs actuels.*

## Prérequis

- [Terraform](https://developer.hashicorp.com/terraform/install) >= 1.4
- Un compte [Hetzner Cloud](https://console.hetzner.cloud)
- Une clé SSH nommée `Macbook` enregistrée dans Hetzner
- Un bucket Object Storage `keobat-terraform-state` (région `fsn1`)
- Un nom de domaine pointant vers l'IP du serveur

## Configuration

### 1. Variables d'environnement

Configurez les credentials S3 pour le backend dans votre shell (`~/.zshrc` ou `~/.bashrc`) :

```bash
# Credentials S3 pour le backend (Object Storage Hetzner)
export AWS_ACCESS_KEY_ID="votre-access-key"
export AWS_SECRET_ACCESS_KEY="votre-secret-key"
```

Rechargez votre shell :

```bash
source ~/.zshrc
```

### 2. Variables Terraform

Copiez le fichier d'exemple et renseignez vos valeurs :

```bash
cp terraform.tfvars.example terraform.tfvars
```

| Variable | Description | Défaut |
|---|---|---|
| `hcloud_token` | Token API Hetzner | — (requis) |
| `server_name` | Nom du serveur | `keobat-server` |
| `server_type` | Type d'instance Hetzner | `cax11` |
| `location` | Datacenter | `nbg1` (Nuremberg) |
| `domain` | Nom de domaine (SSL Caddy) | — (requis) |
| `admin_email` | Email pour Let's Encrypt | `""` |
| `db_name` | Nom de la base MariaDB | `keobat` |
| `db_user` | Utilisateur MariaDB | `keobat` |
| `db_password` | Mot de passe MariaDB | — (requis, sensible) |
| `db_root_password` | Mot de passe root MariaDB | — (requis, sensible) |
| `app_user` | Utilisateur système de déploiement | `deploy` |
| `app_path` | Répertoire racine de l'application | `/var/www/keobat` |
| `php_version` | Version de PHP | `8.3` |
| `node_version` | Version majeure de Node.js | `22` |

## Utilisation

```bash
# Initialiser Terraform et le backend distant
terraform init

# Prévisualiser les changements
terraform plan

# Appliquer l'infrastructure
terraform apply

# Détruire l'infrastructure
terraform destroy
```

## Déploiement de l'application

Après `terraform apply`, le serveur est prêt. Le provisioning cloud-init prend environ 5-10 minutes.

### 1. Vérifier que le provisioning est terminé

```bash
ssh root@$(terraform output -raw server_ip) 'cloud-init status --wait'
```

### 2. Pointer le DNS

Créez un enregistrement DNS de type **A** pointant votre domaine vers l'IP du serveur :

```
keobat.example.com → <server_ip>
```

### 3. Déployer l'application

```bash
ssh deploy@$(terraform output -raw server_ip) 'deploy-keobat https://github.com/user/keobat.git main'
```

Le script `deploy-keobat` effectue automatiquement :
- Clone du dépôt dans `/var/www/keobat/releases/<timestamp>`
- Lien symbolique vers `.env.local` (partagé entre releases)
- `composer install --no-dev --optimize-autoloader`
- `yarn install --frozen-lockfile && yarn build` (si `yarn.lock` existe)
- `php bin/console cache:clear`
- `php bin/console doctrine:migrations:migrate`
- Bascule du symlink `current` vers la nouvelle release
- Reload de PHP-FPM et Caddy
- Nettoyage des anciennes releases (garde les 5 dernières)

### 4. Configuration Symfony

Le fichier `.env.local` est pré-généré dans `/var/www/keobat/shared/.env.local` avec :

```env
APP_ENV=prod
APP_SECRET=<auto-généré>
DATABASE_URL="mysql://keobat:<password>@127.0.0.1:3306/keobat?serverVersion=mariadb-10.11.0&charset=utf8mb4"
REDIS_URL="redis://127.0.0.1:6379"
MESSENGER_TRANSPORT_DSN="redis://127.0.0.1:6379/messages"
```

Modifiez-le selon vos besoins après le premier provisioning.

## State distant

Le state Terraform est stocké sur **Hetzner Object Storage** (S3-compatible) :

- **Bucket** : `keobat-terraform-state`
- **Clé** : `hetzner-infra/terraform.tfstate`
- **Endpoint** : `https://fsn1.your-objectstorage.com`

## Structure du projet

```
.
├── main.tf                          # Provider, backend et ressources
├── variables.tf                     # Déclaration des variables
├── outputs.tf                       # Outputs (IP, SSH, URL, deploy)
├── templates/
│   └── cloud-init.sh.tftpl          # Script de provisioning du serveur
├── terraform.tfvars.example         # Template des variables (sans secrets)
├── terraform.tfvars                 # Variables locales (ignoré par git)
└── .gitignore                       # Exclut secrets, state et cache
```

## Outputs

| Output | Description |
|---|---|
| `server_ip` | Adresse IP publique du serveur |
| `server_status` | Statut du serveur |
| `ssh_command` | Commande SSH (utilisateur deploy) |
| `ssh_root_command` | Commande SSH (root) |
| `app_url` | URL de l'application (`https://<domain>`) |
| `deploy_command` | Commande pour déployer l'application |

## Connexion au serveur

```bash
# En tant que deploy (recommandé)
ssh deploy@$(terraform output -raw server_ip)

# En tant que root
ssh root@$(terraform output -raw server_ip)
```

## Vérifier les services

```bash
ssh root@$(terraform output -raw server_ip) 'systemctl status php8.3-fpm caddy mariadb redis-server'
```
