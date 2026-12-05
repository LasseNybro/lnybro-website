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

# The DNS stage endpoint is currently not implemented by Scaleway for this project/API.
# resource "scaleway_edge_services_dns_stage" "website" {
#   pipeline_id  = scaleway_edge_services_pipeline.website.id
#   tls_stage_id = scaleway_edge_services_tls_stage.website.id
#   fqdns        = [var.website_domain, "www.${var.website_domain}"]
#   project_id   = var.scaleway_project_id
# }

# The head stage depends on the DNS stage above.
# resource "scaleway_edge_services_head_stage" "website" {
#   pipeline_id   = scaleway_edge_services_pipeline.website.id
#   head_stage_id = scaleway_edge_services_dns_stage.website.id
# }

# output "edge_services_default_fqdn" {
#   description = "Generated Edge Services hostname for the custom domain"
#   value       = scaleway_edge_services_dns_stage.website.default_fqdn
# }
