# Everything that serves the website: the Object Storage bucket that holds the built frontend,
# and the Edge Services pipeline that serves it over HTTPS at the custom domain.

# --- Website bucket ---

resource "scaleway_object_bucket" "website" {
  name          = var.website_bucket_name
  region        = var.scaleway_region
  project_id    = var.scaleway_project_id
  force_destroy = true

  tags = {
    application      = "lnybro-website"
    trigger-workflow = "github-actions"
  }
}

resource "scaleway_object_bucket_policy" "website" {
  bucket     = scaleway_object_bucket.website.id
  region     = var.scaleway_region
  project_id = var.scaleway_project_id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid       = "PublicRead"
        Effect    = "Allow"
        Principal = "*"
        Action    = ["s3:GetObject"]
        Resource  = ["${var.website_bucket_name}/*"]
      }
    ]
  })
}

resource "scaleway_object_bucket_website_configuration" "website" {
  bucket     = scaleway_object_bucket.website.id
  region     = var.scaleway_region
  project_id = var.scaleway_project_id

  index_document {
    suffix = "index.html"
  }

  error_document {
    key = "index.html"
  }
}

output "website_bucket_name" {
  description = "Name of the Scaleway website bucket"
  value       = scaleway_object_bucket.website.name
}

output "website_endpoint" {
  description = "Scaleway static website endpoint"
  value       = scaleway_object_bucket_website_configuration.website.website_endpoint
}

output "website_https_url" {
  description = "Public HTTPS website URL"
  value       = "https://${var.website_domain}"
}

# --- Edge Services ---

# Edge Services serves the website over HTTPS and provides caching and a managed TLS certificate.
#
# All Edge Services resources are switched by var.enable_edge_services. The previous pipeline was
# created without a DNS stage, and adding one later failed (dns-stages and set-head-stage both
# returned 404), so the pipeline, DNS stage and head stage are created together in one apply.
# Only one pipeline is included in the starter plan; each extra one costs EUR 4/month.

resource "scaleway_edge_services_pipeline" "website" {
  name        = "lnybro-website"
  description = "HTTPS delivery pipeline for ${var.website_domain}"
  project_id  = var.scaleway_project_id

  lifecycle {
    enabled = var.enable_edge_services
  }
}

resource "scaleway_edge_services_backend_stage" "website" {
  pipeline_id = scaleway_edge_services_pipeline.website.id
  project_id  = var.scaleway_project_id

  s3_backend_config {
    bucket_name   = scaleway_object_bucket.website.name
    bucket_region = var.scaleway_region
    is_website    = true
  }

  lifecycle {
    enabled = var.enable_edge_services
  }
}

# No WAF or route stage: WAF is a paid add-on (EUR 4/month) on the starter plan, and the route
# stage only exists to send traffic through the WAF. Chain: DNS -> TLS -> Cache -> Backend.
resource "scaleway_edge_services_cache_stage" "website" {
  pipeline_id      = scaleway_edge_services_pipeline.website.id
  backend_stage_id = scaleway_edge_services_backend_stage.website.id
  project_id       = var.scaleway_project_id
  fallback_ttl     = 3600

  lifecycle {
    enabled = var.enable_edge_services
  }
}

resource "scaleway_edge_services_tls_stage" "website" {
  pipeline_id         = scaleway_edge_services_pipeline.website.id
  cache_stage_id      = scaleway_edge_services_cache_stage.website.id
  managed_certificate = true
  project_id          = var.scaleway_project_id

  lifecycle {
    enabled = var.enable_edge_services
  }
}

# The DNS stage attaches custom domains and exposes default_fqdn. Adding it to an existing pipeline
# returned 404 "Not Implemented" (provider 2.94.1, request 69de44a4-88bd-4b01-9ce4-5b3baedf5291).
resource "scaleway_edge_services_dns_stage" "website" {
  pipeline_id  = scaleway_edge_services_pipeline.website.id
  tls_stage_id = scaleway_edge_services_tls_stage.website.id
  fqdns        = var.edge_custom_fqdns
  project_id   = var.scaleway_project_id

  lifecycle {
    enabled = var.enable_edge_services && var.enable_edge_dns_stage
  }
}

# Sets the pipeline's first stage. Without it Scaleway reports pipeline_missing_head_stage
# and the console cannot load the pipeline. Falls back to the TLS stage if the DNS stage is disabled.
# POST .../set-head-stage returned 404 "Not Found" (request f8569e64-d071-46be-b220-e07eac3df0d7).
resource "scaleway_edge_services_head_stage" "website" {
  pipeline_id = scaleway_edge_services_pipeline.website.id
  head_stage_id = (
    var.enable_edge_dns_stage
    ? scaleway_edge_services_dns_stage.website.id
    : scaleway_edge_services_tls_stage.website.id
  )

  lifecycle {
    enabled = var.enable_edge_services
  }
}

output "edge_services_default_fqdn" {
  description = "Edge Services endpoint; point custom domain CNAME records at this hostname"
  value       = var.enable_edge_services && var.enable_edge_dns_stage ? scaleway_edge_services_dns_stage.website.default_fqdn : null
}
