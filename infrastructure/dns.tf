# Manages the lnybro.dk zone in Scaleway Domains and DNS.
resource "scaleway_domain_zone" "website" {
  domain     = var.website_domain
  subdomain  = ""
  project_id = var.scaleway_project_id
}

output "website_dns_nameservers" {
  description = "Scaleway nameservers to configure at the lnybro.dk registrar"
  value       = scaleway_domain_zone.website.ns_default
}
