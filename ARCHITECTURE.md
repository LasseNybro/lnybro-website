# Architecture: Scaleway setup

The repository holds three projects so far:

- **Scaleway setup** (`.github/workflows/`, `infrastructure/main.tf`): the CI/CD pipeline and the OpenTofu state bucket. It is the platform that tests, plans and deploys everything else. This file covers it.
- **Website** (`infrastructure/website.tf`, `frontend/`): the infrastructure that serves https://www.lnybro.dk and routes traffic to it, plus the React single-page app it serves. See [frontend/ARCHITECTURE.md](frontend/ARCHITECTURE.md).
- **Foundry VTT** (`infrastructure/foundry.tf`, `backend/foundry/`): a Foundry Virtual Tabletop server at https://foundry.lnybro.dk, started by hand and powered off nightly, in the same Scaleway project as the website. See [backend/foundry/ARCHITECTURE.md](backend/foundry/ARCHITECTURE.md).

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
    foundry["Foundry VTT infrastructure<br/>(foundry.tf, see backend/foundry/ARCHITECTURE.md)"]

    subgraph power["Manual run (foundry-power.yml, workflow_dispatch)"]
        pw["Power poweron / poweroff<br/>backup over SSH before poweroff<br/>scheduler/power.sh"]
    end

    p -.->|read state| state
    a -->|read / write state| state
    a -->|create / update| website
    a -->|create / update| foundry
    f -->|sync build to website bucket| website
    gh -->|run workflow| power
    pw -->|start / stop server| foundry

    secrets{{"GitHub secrets<br/>SCALEWAY_ACCESS_KEY · SECRET_KEY<br/>PROJECT_ID · WEBSITE_BUCKET<br/>FOUNDRY_BACKUP_ACCESS_KEY · _SECRET_KEY<br/>FOUNDRY_SCHEDULER_SECRET_KEY"}}
    secrets -.-> pr
    secrets -.-> deploy
    powerkey{{"Environment secrets (foundry-server-power)<br/>FOUNDRY_POWER_SECRET_KEY<br/>FOUNDRY_BACKUP_SSH_KEY"}}
    powerkey -.-> power
```

- The `lnybro-tfstates` bucket is a prerequisite created outside OpenTofu. `main.tf` only declares the empty `s3` backend and the Scaleway provider; the workflows pass the bucket, key and S3 endpoint to `tofu init`.
- The pull request and deploy workflows run only when `infrastructure/**/*.tf`, the lock file, `frontend/**`, `backend/foundry/**` or the workflow file itself changes.
- `foundry-power.yml` runs only by hand and uses only `FOUNDRY_POWER_SECRET_KEY`, an API key that can only manage instances in the Scaleway project, and `FOUNDRY_BACKUP_SSH_KEY`, an SSH key that can only start a backup on the server. Both are created by hand and are not in the OpenTofu state (see [backend/foundry/README.md](backend/foundry/README.md)). It does not use the deploy key.
- Deploys share the concurrency group `opentofu-production`, so two applies never run at once.
- The pull request plan never changes infrastructure. Its result is posted as a single PR comment that later runs update, with the plan in a collapsible section when it fits GitHub's 65,536-character comment limit. The job needs `pull-requests: write` for this.
