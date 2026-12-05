variable "scaleway_access_key" {
  type        = string
  description = "Scaleway API access key used by OpenTofu"
  sensitive   = true
}

variable "scaleway_secret_key" {
  type        = string
  description = "Scaleway API secret key used by OpenTofu"
  sensitive   = true
}

variable "scaleway_project_id" {
  type        = string
  description = "Scaleway project ID"
}

variable "scaleway_region" {
  type        = string
  description = "Scaleway region"
  default     = "nl-ams"
}

variable "scaleway_zone" {
  type        = string
  description = "Scaleway availability zone"
  default     = "nl-ams-1"
}

variable "website_bucket_name" {
  type        = string
  description = "Globally unique name for the Scaleway static website bucket"
}

variable "website_domain" {
  type        = string
  description = "Custom domain for the static website"
  default     = "lnybro.dk"
}

variable "enable_edge_services" {
  type        = bool
  description = "Create the Edge Services pipeline and its stages. Disabling it destroys any existing pipeline managed here."
  default     = true
}

variable "enable_edge_dns_stage" {
  type        = bool
  description = "Create the Edge Services DNS stage and make it the head stage. Enable together with enable_edge_services: a pipeline created without a DNS stage could not get one added later (404 Not Implemented)."
  default     = true
}

variable "edge_custom_fqdns" {
  type        = list(string)
  description = "Custom domains to attach to the Edge Services pipeline. Each must already have a CNAME record pointing at edge_services_default_fqdn."
  default     = ["www.lnybro.dk"]
}
