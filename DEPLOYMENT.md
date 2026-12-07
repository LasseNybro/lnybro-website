# OpenTofu deployment

## Repository layout

- `infrastructure/`: OpenTofu configuration and Scaleway resources
- `frontend/`: React application
- `backend/`: Backend code. `backend/foundry/` holds the Foundry VTT server setup; see [backend/foundry/README.md](backend/foundry/README.md).

Architecture diagrams: [ARCHITECTURE.md](ARCHITECTURE.md) (CI/CD and state), [frontend/ARCHITECTURE.md](frontend/ARCHITECTURE.md) (website infrastructure) and [backend/foundry/ARCHITECTURE.md](backend/foundry/ARCHITECTURE.md) (Foundry VTT server).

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

- Pull requests changing `infrastructure/` or `backend/foundry/` run formatting, validation, and `tofu plan`.
- Pull request plans do not apply infrastructure changes.
- The plan result is posted as a comment on the pull request, with the plan in a collapsible section. Later runs update the same comment. A plan longer than GitHub's comment limit is left out, with a link to the workflow run instead. Secret values are replaced with `***` in the comment.
- Pushes to `main` first apply the Scaleway infrastructure.
- If `frontend/package.json` exists, the workflow installs dependencies, builds the React app, and syncs `frontend/dist` or `frontend/build` to the Scaleway website bucket.
- Scaleway credentials are read only from GitHub secrets and are masked by GitHub Actions.
- State is stored in Scaleway Object Storage using its S3-compatible API. No AWS resources or AWS tools are used.

## HTTPS custom domain

OpenTofu creates a Scaleway Edge Services pipeline for the website bucket and requests a managed Scaleway TLS certificate.

DNS is managed by hand at the `lnybro.dk` registrar, not by OpenTofu. After deployment, add a `CNAME` record for `www` pointing at the `edge_services_default_fqdn` output (also shown in the Scaleway Console).

The bare domain `lnybro.dk` is not used: the registrar has no `ALIAS`/`ANAME` record type or redirect feature, and refuses a `CNAME` on `@`. The site is served only at `https://www.lnybro.dk`.

Certificate issuance starts after the domain names are attached to Edge Services and the DNS records point to the pipeline.

## Foundry VTT server

`infrastructure/foundry.tf` creates a separate Scaleway project `foundry` with the Foundry server, its backup bucket and a nightly power-off job. This needs the deploy API key to be allowed to create projects and IAM applications, policies and API keys.

After deployment, add an `A` record for `foundry` at the registrar pointing at the `foundry_ipv4` output, then install Foundry as described in [backend/foundry/README.md](backend/foundry/README.md).

The **Foundry power** workflow (`foundry-power.yml`) starts or stops the server by hand; it is the only way the server is powered on. It uses its own repository secret, `FOUNDRY_POWER_SECRET_KEY`: a non-expiring key that can only manage instances in the `foundry` project. Save it once from the `foundry_power_secret_key` output, as described in [backend/foundry/README.md](backend/foundry/README.md). Before a power-off, the workflow backs up the server over SSH with the `FOUNDRY_BACKUP_SSH_KEY` secret (from the `foundry_backup_ssh_key` output), a key that can only start the backup.
