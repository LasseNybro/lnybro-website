# Edge Services serves the website over HTTPS and provides caching and a managed TLS certificate.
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

resource "scaleway_edge_services_route_stage" "website" {
  pipeline_id  = scaleway_edge_services_pipeline.website.id
  waf_stage_id = scaleway_edge_services_waf_stage.website.id
  project_id   = var.scaleway_project_id
}

resource "scaleway_edge_services_waf_stage" "website" {
  pipeline_id      = scaleway_edge_services_pipeline.website.id
  backend_stage_id = scaleway_edge_services_backend_stage.website.id
  mode             = "enable"
  paranoia_level   = 2
  project_id       = var.scaleway_project_id
}

resource "scaleway_edge_services_cache_stage" "website" {
  pipeline_id    = scaleway_edge_services_pipeline.website.id
  route_stage_id = scaleway_edge_services_route_stage.website.id
  project_id     = var.scaleway_project_id
  fallback_ttl   = 3600
}

resource "scaleway_edge_services_tls_stage" "website" {
  pipeline_id         = scaleway_edge_services_pipeline.website.id
  cache_stage_id      = scaleway_edge_services_cache_stage.website.id
  managed_certificate = true
  project_id          = var.scaleway_project_id
}

# The DNS stage attaches custom domains and exposes default_fqdn. It is disabled because
# POST /edge-services/v1beta1/pipelines/{id}/dns-stages currently returns
# 404 "Not Implemented" (provider 2.94.1, starter plan). Enable it once Scaleway supports it.
resource "scaleway_edge_services_dns_stage" "website" {
  pipeline_id  = scaleway_edge_services_pipeline.website.id
  tls_stage_id = scaleway_edge_services_tls_stage.website.id
  fqdns        = var.edge_custom_fqdns
  project_id   = var.scaleway_project_id

  lifecycle {
    enabled = var.enable_edge_dns_stage
  }
}

# Sets the pipeline's first stage. Without it Scaleway reports pipeline_missing_head_stage
# and the console cannot load the pipeline. Uses the TLS stage while the DNS stage is disabled.
resource "scaleway_edge_services_head_stage" "website" {
  pipeline_id = scaleway_edge_services_pipeline.website.id
  head_stage_id = (
    var.enable_edge_dns_stage
    ? scaleway_edge_services_dns_stage.website.id
    : scaleway_edge_services_tls_stage.website.id
  )
}

output "edge_services_default_fqdn" {
  description = "Edge Services endpoint; point custom domain CNAME records at this hostname"
  value       = var.enable_edge_dns_stage ? scaleway_edge_services_dns_stage.website.default_fqdn : null
}
