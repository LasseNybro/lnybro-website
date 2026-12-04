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
