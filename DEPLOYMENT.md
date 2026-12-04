# OpenTofu deployment

## Repository layout

- `infrastructure/`: OpenTofu configuration and Scaleway resources
- `frontend/`: React application
- `backend/`: Reserved for future backend code

## GitHub configuration

OpenTofu state is stored in the Scaleway Object Storage bucket `lnybro-tfstates`:

```text
lnybro-tfstates/lnybro-website/tofu.tfstate
```

Add these **repository secrets**:

| Name | Value |
|---|---|
| `SCALEWAY_ACCESS_KEY` | Scaleway API and Object Storage access key |
| `SCALEWAY_SECRET_KEY` | Scaleway API and Object Storage secret key |
| `SCALEWAY_PROJECT_ID` | Scaleway project UUID |
| `SCALEWAY_WEBSITE_BUCKET` | Globally unique name for the public website bucket |

Optionally set these **repository variables**:

| Name | Default |
|---|---|
| `SCALEWAY_REGION` | `nl-ams` |
| `SCALEWAY_ZONE` | `nl-ams-1` |

Create a GitHub environment named `production` if you want manual deployment approval.

## Behavior

- Pull requests changing `infrastructure/` run formatting, validation, and `tofu plan`.
- Pull request plans do not apply infrastructure changes.
- Pushes to `main` first apply the Scaleway infrastructure.
- If `frontend/package.json` exists, the workflow installs dependencies, builds the React app, and syncs `frontend/dist` or `frontend/build` to the Scaleway website bucket.
- Scaleway credentials are read only from GitHub secrets and are masked by GitHub Actions.
- State is stored in Scaleway Object Storage using its S3-compatible API. No AWS resources or AWS tools are used.

## HTTPS custom domain

OpenTofu creates a Scaleway Edge Services pipeline for the website bucket. It also requests and renews a managed Scaleway TLS certificate for:

- `lnybro.dk`
- `www.lnybro.dk`

Repository variables:

| Name | Default | Purpose |
|---|---|---|
| `WEBSITE_DOMAIN` | `lnybro.dk` | Custom website domain |
| `MANAGE_SCALEWAY_DNS` | `false` | Create DNS records in Scaleway Domains and DNS |

Leave `MANAGE_SCALEWAY_DNS` disabled unless `lnybro.dk` is already managed by Scaleway DNS. The infrastructure output `edge_services_default_fqdn` gives the target for DNS.

If DNS is managed externally, configure the registrar/provider as follows:

- Apex `lnybro.dk`: use an `ALIAS` or `ANAME` record targeting `edge_services_default_fqdn`
- `www.lnybro.dk`: use a `CNAME` targeting `edge_services_default_fqdn`

If the DNS provider does not support ALIAS/ANAME for the apex, delegate the domain's nameservers to Scaleway DNS and enable `MANAGE_SCALEWAY_DNS=true`, or use a provider capable of apex ALIAS records.

Certificate issuance starts after the domain names are attached and DNS is pointed at Edge Services. HTTP-to-HTTPS redirection is not available in the bucket or Edge Services configuration by itself; configure a provider-level redirect rule or redirect page at the domain provider, if supported, after DNS and certificate verification are working.
