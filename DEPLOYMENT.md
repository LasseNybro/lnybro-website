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
