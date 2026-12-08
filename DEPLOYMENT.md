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

`infrastructure/foundry.tf` creates the Foundry server, its backup bucket and a nightly power-off job in the same Scaleway project as the website. The deploy API key needs no IAM permissions: the IAM applications and API keys for the server's backups, the nightly job and the power workflow are created by hand in the console, and the first two reach OpenTofu through these repository secrets (they are in the OpenTofu state):

| Secret | Value |
|---|---|
| `FOUNDRY_BACKUP_ACCESS_KEY` | Access key of the `foundry-backup` IAM application (`ObjectStorageFullAccess` in the project). Written into the server's cloud-init. |
| `FOUNDRY_BACKUP_SECRET_KEY` | Secret key of the `foundry-backup` IAM application. |
| `FOUNDRY_SCHEDULER_SECRET_KEY` | Secret key of the `foundry-scheduler` IAM application (`InstancesFullAccess` in the project), used by the nightly power-off job. |

Before the first deployment, generate the backup SSH key pair and commit its public half as `backend/foundry/backup-trigger.pub`; the deploy fails without it. After deployment, add an `A` record for `foundry` at the registrar pointing at the `foundry_ipv4` output, then install Foundry. Both steps are described in [backend/foundry/README.md](backend/foundry/README.md).

The **Foundry power** workflow (`foundry-power.yml`) starts or stops the server by hand; it is the only way the server is powered on. It runs in the GitHub environment `foundry-server-power` and uses two secrets of that environment (not repository secrets), created by hand, and are never in the OpenTofu state, because only GitHub uses them:

| Secret | Value |
|---|---|
| `FOUNDRY_POWER_SECRET_KEY` | API key of the `foundry-github-power` IAM application (created in the console), which can only manage instances in the Scaleway project. Rotate it before its expiry date. |
| `FOUNDRY_BACKUP_SSH_KEY` | Private half of the backup SSH key, which can only start a backup on the server. Used before a power-off. |
