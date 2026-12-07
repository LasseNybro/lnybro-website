# Architecture: Scaleway setup

The repository holds two projects so far:

- **Scaleway setup** (`.github/workflows/`, `infrastructure/main.tf`): the CI/CD pipeline and the OpenTofu state bucket. It is the platform that tests, plans and deploys everything else. This file covers it.
- **Website** (`infrastructure/website.tf`, `frontend/`): the infrastructure that serves https://www.lnybro.dk and routes traffic to it, plus the React single-page app it serves. See [frontend/ARCHITECTURE.md](frontend/ARCHITECTURE.md).

`backend/` is reserved for later work, with an API planned at a subdomain such as `api.lnybro.dk`.

## CI/CD pipeline and state

What GitHub Actions runs on pull requests and on pushes to `main`, and where the OpenTofu state is kept.

```mermaid
flowchart TB
    dev([Developer]) -->|push branch / open PR| gh[(GitHub repository)]

    subgraph pr["Pull request checks (pull-request.yml)"]
        direction TB
        t["Test frontend<br/>npm test"]
        p["Plan infrastructure<br/>tofu fmt · validate · plan<br/>→ plan comment on the PR"]
    end

    subgraph deploy["Deploy on push to main (deploy.yml, environment: production)"]
        direction TB
        a["Deploy infrastructure<br/>tofu fmt · validate · apply"]
        f["Build and upload frontend<br/>npm ci · vite build · rclone sync"]
        a -->|needs| f
    end

    gh -->|pull_request| pr
    gh -->|push to main| deploy

    subgraph scw["Scaleway Object Storage (nl-ams)"]
        state[("lnybro-tfstates bucket<br/>lnybro-website/tofu.tfstate")]
    end

    website["Website infrastructure<br/>(website.tf, see frontend/ARCHITECTURE.md)"]

    p -.->|read state| state
    a -->|read / write state| state
    a -->|create / update| website
    f -->|sync build to website bucket| website

    secrets{{"GitHub secrets<br/>SCALEWAY_ACCESS_KEY · SECRET_KEY<br/>PROJECT_ID · WEBSITE_BUCKET"}}
    secrets -.-> pr
    secrets -.-> deploy
```

- The `lnybro-tfstates` bucket is a prerequisite created outside OpenTofu. `main.tf` only declares the empty `s3` backend and the Scaleway provider; the workflows pass the bucket, key and S3 endpoint to `tofu init`.
- Both workflows run only when `infrastructure/**/*.tf`, the lock file, `frontend/**` or the workflow file itself changes.
- Deploys share the concurrency group `opentofu-production`, so two applies never run at once.
- The pull request plan never changes infrastructure. Its result is posted as a single PR comment that later runs update, with the plan in a collapsible section when it fits GitHub's 65,536-character comment limit. The job needs `pull-requests: write` for this.
