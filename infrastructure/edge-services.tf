# Edge Services serves the website over HTTPS and provides caching and a managed TLS certificate.
#
# All Edge Services resources are switched by var.enable_edge_services. They are disabled while
# the pipeline is rebuilt in the console: the provider's dns-stages and set-head-stage calls
# return 404 on the old pipeline. Keep this disabled until the console-built pipeline is
# imported, or a deploy will create a second (paid) pipeline.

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

resource "scaleway_edge_services_route_stage" "website" {
  pipeline_id  = scaleway_edge_services_pipeline.website.id
  waf_stage_id = scaleway_edge_services_waf_stage.website.id
  project_id   = var.scaleway_project_id

  lifecycle {
    enabled = var.enable_edge_services
  }
}

resource "scaleway_edge_services_waf_stage" "website" {
  pipeline_id      = scaleway_edge_services_pipeline.website.id
  backend_stage_id = scaleway_edge_services_backend_stage.website.id
  mode             = "enable"
  paranoia_level   = 2
  project_id       = var.scaleway_project_id

  lifecycle {
    enabled = var.enable_edge_services
  }
}

resource "scaleway_edge_services_cache_stage" "website" {
  pipeline_id    = scaleway_edge_services_pipeline.website.id
  route_stage_id = scaleway_edge_services_route_stage.website.id
  project_id     = var.scaleway_project_id
  fallback_ttl   = 3600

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

# The DNS stage attaches custom domains and exposes default_fqdn. It is separately disabled because
# POST /edge-services/v1beta1/pipelines/{id}/dns-stages returned 404 "Not Implemented"
# (provider 2.94.1, starter plan, request 69de44a4-88bd-4b01-9ce4-5b3baedf5291).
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
# and the console cannot load the pipeline. Uses the TLS stage while the DNS stage is disabled.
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
