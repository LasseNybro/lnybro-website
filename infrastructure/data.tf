# The website project, read only to learn the organization ID that the Foundry project and its
# IAM resources in foundry.tf need.
data "scaleway_account_project" "website" {
  project_id = var.scaleway_project_id
}
