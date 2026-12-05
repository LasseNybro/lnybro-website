# DNS zone/record resources will be added once Scaleway provides a concrete
# Edge Services target hostname for lnybro.dk and www.lnybro.dk.

resource "scaleway_domain_record" "apex" {
  dns_zone = var.website_domain
  name     = ""
  type     = "ALIAS"
  data     = "${scaleway_edge_services_dns_stage.website.default_fqdn}."
  ttl      = 3600
}

resource "scaleway_domain_record" "www" {
  dns_zone = var.website_domain
  name     = "www"
  type     = "CNAME"
  data     = "${scaleway_edge_services_dns_stage.website.default_fqdn}."
  ttl      = 3600
}
