terraform {
  required_providers {
    scaleway = {
      source  = "scaleway/scaleway"
      version = "~> 2.57"
    }
  }
  required_version = ">= 1.6"

  backend "s3" {}
}

provider "scaleway" {
  access_key = var.scaleway_access_key
  secret_key = var.scaleway_secret_key
  project_id = var.scaleway_project_id
  region     = var.scaleway_region
  zone       = var.scaleway_zone
}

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

# Edge Services serves the website over HTTPS and provides a managed TLS certificate.
resource "scaleway_edge_services_pipeline" "website" {
  name        = "lnybro-website"
  description = "HTTPS delivery pipeline for ${var.website_domain}"
  project_id  = var.scaleway_project_id
}

resource "scaleway_edge_services_backend_stage" "website" {
  pipeline_id = scaleway_edge_services_pipeline.website.id
  project_id  = var.scaleway_project_id

  s3_backend_config {
    bucket_name   = scaleway_object_bucket.website.name
    bucket_region = var.scaleway_region
    is_website    = true
  }
}

resource "scaleway_edge_services_cache_stage" "website" {
  pipeline_id      = scaleway_edge_services_pipeline.website.id
  backend_stage_id = scaleway_edge_services_backend_stage.website.id
  project_id       = var.scaleway_project_id
  fallback_ttl     = 3600
}

resource "scaleway_edge_services_tls_stage" "website" {
  pipeline_id         = scaleway_edge_services_pipeline.website.id
  cache_stage_id      = scaleway_edge_services_cache_stage.website.id
  managed_certificate = true
  project_id          = var.scaleway_project_id
}

resource "scaleway_edge_services_dns_stage" "website" {
  pipeline_id  = scaleway_edge_services_pipeline.website.id
  tls_stage_id = scaleway_edge_services_tls_stage.website.id
  fqdns        = [var.website_domain, "www.${var.website_domain}"]
  project_id   = var.scaleway_project_id
}

resource "scaleway_edge_services_head_stage" "website" {
  pipeline_id   = scaleway_edge_services_pipeline.website.id
  head_stage_id = scaleway_edge_services_dns_stage.website.id
}

output "website_bucket_name" {
  description = "Name of the Scaleway website bucket"
  value       = scaleway_object_bucket.website.name
}

output "website_endpoint" {
  description = "Scaleway static website endpoint"
  value       = scaleway_object_bucket_website_configuration.website.website_endpoint
}

output "edge_services_default_fqdn" {
  description = "Scaleway Edge Services hostname to configure in DNS"
  value       = scaleway_edge_services_dns_stage.website.default_fqdn
}

output "website_https_url" {
  description = "Public HTTPS website URL"
  value       = "https://${var.website_domain}"
}
