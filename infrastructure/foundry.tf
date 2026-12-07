# Everything for the Foundry Virtual Tabletop server at var.foundry_domain: a DEV1-S instance that
# runs Foundry behind Caddy (HTTPS), a bucket for nightly backups, and a Serverless Job that powers
# the instance off every night to save compute costs. It is powered on by hand with the
# "Foundry power" GitHub workflow.
#
# The server code (cloud-init, systemd units, scripts) lives in backend/foundry/.
#
# Everything lives in its own Scaleway project, so the API keys handed to the server and to the
# scheduler can only reach Foundry resources, never the website or the OpenTofu state bucket.
#
# Manual steps that OpenTofu cannot do (see backend/foundry/README.md):
# - Point an A record for var.foundry_domain at the foundry_ipv4 output, at the registrar.
# - Download Foundry once with a licensed, time-limited download link and run install-foundry.sh.

variable "enable_foundry" {
  type        = bool
  description = "Create the Foundry VTT server, its backups and its power schedule. Disabling it destroys the server and its disk; backups in the bucket are destroyed too."
  default     = true
}

variable "foundry_domain" {
  type        = string
  description = "Domain Foundry is served at. Needs an A record pointing at the foundry_ipv4 output."
  default     = "foundry.lnybro.dk"
}

variable "foundry_backup_bucket_name" {
  type        = string
  description = "Globally unique name for the Foundry backup bucket"
  default     = "lnybro-foundry-backups"
}

variable "foundry_ssh_allowed_cidrs" {
  type        = list(string)
  description = "IP ranges allowed to reach SSH on the Foundry server. Login is key-only either way. The Foundry power workflow backs up over SSH from GitHub-hosted runners, whose IPs change, so narrowing this breaks the backup before a manual power-off."
  default     = ["0.0.0.0/0"]
}

variable "foundry_timezone" {
  type        = string
  description = "Timezone for the power schedule and the server clock"
  default     = "Europe/Copenhagen"
}

locals {
  foundry_backend_dir = "${path.module}/../backend/foundry"

  # Power schedule. The server is only powered on by hand (Foundry power workflow) and is powered
  # off every night at 00:00. Foundry stops and backs up at 23:50 (foundry-backup.timer) first.
  # Scheduled starts can be added here, e.g. start-weekdays = { action = "poweron", cron = "0 16 * * 1-5" }.
  foundry_power_schedule = {
    stop-nightly = { action = "poweroff", cron = "0 0 * * *" }
  }
}

# --- Project and access ---

resource "scaleway_account_project" "foundry" {
  name            = "foundry"
  description     = "Foundry VTT server at ${var.foundry_domain}"
  organization_id = data.scaleway_account_project.website.organization_id

  lifecycle {
    enabled = var.enable_foundry
  }
}

# Key used by the server to write backups. Object Storage access is limited to the Foundry project.
resource "scaleway_iam_application" "foundry_backup" {
  name            = "foundry-backup"
  description     = "Writes Foundry backups from the Foundry server"
  organization_id = data.scaleway_account_project.website.organization_id

  lifecycle {
    enabled = var.enable_foundry
  }
}

resource "scaleway_iam_policy" "foundry_backup" {
  name            = "foundry-backup"
  organization_id = data.scaleway_account_project.website.organization_id
  application_id  = scaleway_iam_application.foundry_backup.id

  rule {
    project_ids          = [scaleway_account_project.foundry.id]
    permission_set_names = ["ObjectStorageFullAccess"]
  }

  lifecycle {
    enabled = var.enable_foundry
  }
}

resource "scaleway_iam_api_key" "foundry_backup" {
  application_id     = scaleway_iam_application.foundry_backup.id
  default_project_id = scaleway_account_project.foundry.id
  description        = "Foundry server backups"

  lifecycle {
    enabled = var.enable_foundry
  }
}

# Key used by the scheduled jobs to power the server on or off.
resource "scaleway_iam_application" "foundry_scheduler" {
  name            = "foundry-scheduler"
  description     = "Powers the Foundry server on and off on a schedule"
  organization_id = data.scaleway_account_project.website.organization_id

  lifecycle {
    enabled = var.enable_foundry
  }
}

resource "scaleway_iam_policy" "foundry_scheduler" {
  name            = "foundry-scheduler"
  organization_id = data.scaleway_account_project.website.organization_id
  application_id  = scaleway_iam_application.foundry_scheduler.id

  rule {
    project_ids          = [scaleway_account_project.foundry.id]
    permission_set_names = ["InstancesFullAccess"]
  }

  lifecycle {
    enabled = var.enable_foundry
  }
}

resource "scaleway_iam_api_key" "foundry_scheduler" {
  application_id     = scaleway_iam_application.foundry_scheduler.id
  default_project_id = scaleway_account_project.foundry.id
  description        = "Foundry power schedule"

  lifecycle {
    enabled = var.enable_foundry
  }
}

# Key used by the "Foundry power" GitHub workflow, stored as the FOUNDRY_POWER_SECRET_KEY secret.
# Separate from the scheduler key so it can be revoked on its own, and so the workflow does not
# depend on the short-lived deploy key. InstancesFullAccess is the narrowest permission set that
# can power servers on and off; it is limited to the Foundry project, which only holds this server.
resource "scaleway_iam_application" "foundry_github_power" {
  name            = "foundry-github-power"
  description     = "Starts and stops the Foundry server from the Foundry power GitHub workflow"
  organization_id = data.scaleway_account_project.website.organization_id

  lifecycle {
    enabled = var.enable_foundry
  }
}

resource "scaleway_iam_policy" "foundry_github_power" {
  name            = "foundry-github-power"
  organization_id = data.scaleway_account_project.website.organization_id
  application_id  = scaleway_iam_application.foundry_github_power.id

  rule {
    project_ids          = [scaleway_account_project.foundry.id]
    permission_set_names = ["InstancesFullAccess"]
  }

  lifecycle {
    enabled = var.enable_foundry
  }
}

resource "scaleway_iam_api_key" "foundry_github_power" {
  application_id     = scaleway_iam_application.foundry_github_power.id
  default_project_id = scaleway_account_project.foundry.id
  description        = "Foundry power GitHub workflow"

  lifecycle {
    enabled = var.enable_foundry
  }
}

# SSH key the "Foundry power" workflow uses to back up the server before a manual power-off,
# stored as the FOUNDRY_BACKUP_SSH_KEY secret. On the server it belongs to the backup-trigger user
# and is locked to one forced command, starting foundry-backup.service (see cloud-init.yaml.tftpl).
resource "tls_private_key" "foundry_backup_trigger" {
  algorithm = "ED25519"

  lifecycle {
    enabled = var.enable_foundry
  }
}

# --- Backups ---

# backup.sh mirrors the Foundry data folder to current/ and moves changed or deleted files to
# archive/<date>/, which expires after 30 days.
resource "scaleway_object_bucket" "foundry_backups" {
  name          = var.foundry_backup_bucket_name
  region        = var.scaleway_region
  project_id    = scaleway_account_project.foundry.id
  force_destroy = true

  lifecycle_rule {
    id      = "expire-archive"
    prefix  = "archive/"
    enabled = true

    expiration {
      days = 30
    }
  }

  tags = {
    application = "foundry"
  }

  lifecycle {
    enabled = var.enable_foundry
  }
}

# --- Server ---

resource "scaleway_instance_ip" "foundry" {
  type       = "routed_ipv4"
  zone       = var.scaleway_zone
  project_id = scaleway_account_project.foundry.id

  lifecycle {
    enabled = var.enable_foundry
  }
}

resource "scaleway_instance_security_group" "foundry" {
  name                    = "foundry"
  zone                    = var.scaleway_zone
  project_id              = scaleway_account_project.foundry.id
  inbound_default_policy  = "drop"
  outbound_default_policy = "accept"

  # HTTP is needed for Caddy's certificate challenge and the redirect to HTTPS.
  inbound_rule {
    action   = "accept"
    protocol = "TCP"
    port     = 80
  }

  inbound_rule {
    action   = "accept"
    protocol = "TCP"
    port     = 443
  }

  dynamic "inbound_rule" {
    for_each = var.foundry_ssh_allowed_cidrs
    content {
      action   = "accept"
      protocol = "TCP"
      port     = 22
      ip_range = inbound_rule.value
    }
  }

  lifecycle {
    enabled = var.enable_foundry
  }
}

# The disk is block storage, not local storage: powering off a server with local storage copies
# the whole disk away and back, which makes every start slow.
resource "scaleway_instance_server" "foundry" {
  name              = "foundry"
  type              = "DEV1-S"
  image             = "ubuntu_noble"
  zone              = var.scaleway_zone
  project_id        = scaleway_account_project.foundry.id
  ip_id             = scaleway_instance_ip.foundry.id
  security_group_id = scaleway_instance_security_group.foundry.id

  root_volume {
    volume_type           = "sbs_volume"
    size_in_gb            = 20
    delete_on_termination = true
  }

  cloud_init = templatefile("${local.foundry_backend_dir}/cloud-init.yaml.tftpl", {
    domain              = var.foundry_domain
    timezone            = var.foundry_timezone
    backup_bucket       = var.foundry_backup_bucket_name
    backup_region       = var.scaleway_region
    backup_access_key   = scaleway_iam_api_key.foundry_backup.access_key
    backup_secret_key   = scaleway_iam_api_key.foundry_backup.secret_key
    foundry_service_b64 = filebase64("${local.foundry_backend_dir}/foundry.service")
    backup_service_b64  = filebase64("${local.foundry_backend_dir}/foundry-backup.service")
    backup_timer_b64    = filebase64("${local.foundry_backend_dir}/foundry-backup.timer")
    backup_script_b64   = filebase64("${local.foundry_backend_dir}/backup.sh")
    install_script_b64  = filebase64("${local.foundry_backend_dir}/install-foundry.sh")
    start_script_b64    = filebase64("${local.foundry_backend_dir}/start-foundry.sh")
    backup_trigger_key  = trimspace(tls_private_key.foundry_backup_trigger.public_key_openssh)
  })

  tags = ["foundry"]

  lifecycle {
    enabled = var.enable_foundry

    # The power workflow and the nightly job start and stop the server, so its state is not managed here.
    # cloud-init only runs on the first boot, so changing it would not reach the running server;
    # it is ignored rather than risking a replacement that wipes the disk. To roll out changes in
    # backend/foundry/, copy them over SSH, or restore from backup onto a new server.
    ignore_changes = [state, image, cloud_init]
  }
}

# --- Power schedule ---

# One job per schedule entry. for_each creates a job per entry; lifecycle.enabled cannot be
# combined with for_each, so the enable switch is part of the for_each expression instead.
resource "scaleway_job_definition" "foundry_power" {
  for_each = var.enable_foundry ? local.foundry_power_schedule : {}

  name                   = "foundry-${each.key}"
  description            = "${each.value.action} the Foundry server (${each.value.cron}, ${var.foundry_timezone})"
  project_id             = scaleway_account_project.foundry.id
  region                 = var.scaleway_region
  image_uri              = "docker.io/curlimages/curl:8.11.1"
  cpu_limit              = 140
  memory_limit           = 256
  local_storage_capacity = 1000
  timeout                = "5m"
  startup_command        = ["/bin/sh", "-c"]
  args                   = [file("${local.foundry_backend_dir}/scheduler/power.sh")]

  env = {
    ACTION         = each.value.action
    SCW_ZONE       = var.scaleway_zone
    SERVER_ID      = split("/", scaleway_instance_server.foundry.id)[1]
    SCW_SECRET_KEY = scaleway_iam_api_key.foundry_scheduler.secret_key
  }

  cron {
    schedule = each.value.cron
    timezone = var.foundry_timezone
  }
}

output "foundry_ipv4" {
  description = "Public IPv4 of the Foundry server; point an A record for foundry_domain at it"
  value       = try(scaleway_instance_ip.foundry.address, null)
}

output "foundry_url" {
  description = "Foundry VTT URL"
  value       = var.enable_foundry ? "https://${var.foundry_domain}" : null
}

output "foundry_backup_ssh_key" {
  description = "Private SSH key that can only start a Foundry backup; store it as the FOUNDRY_BACKUP_SSH_KEY GitHub secret"
  value       = try(tls_private_key.foundry_backup_trigger.private_key_openssh, null)
  sensitive   = true
}

output "foundry_power_secret_key" {
  description = "Secret key for the Foundry power workflow; store it as the FOUNDRY_POWER_SECRET_KEY GitHub secret"
  value       = try(scaleway_iam_api_key.foundry_github_power.secret_key, null)
  sensitive   = true
}

output "foundry_project_id" {
  description = "Scaleway project holding the Foundry resources"
  value       = try(scaleway_account_project.foundry.id, null)
}
