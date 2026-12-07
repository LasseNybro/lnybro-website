# Architecture: Foundry VTT

A Foundry Virtual Tabletop server at https://foundry.lnybro.dk, powered on and off on a schedule to save costs. The infrastructure is in [infrastructure/foundry.tf](../../infrastructure/foundry.tf); the server setup (cloud-init, systemd units, scripts) is in this folder. Setup steps are in [README.md](README.md). The CI/CD pipeline that deploys it is in the root [ARCHITECTURE.md](../../ARCHITECTURE.md).

## Request path

How a player's browser reaches Foundry.

```mermaid
flowchart LR
    player([Player browser])

    subgraph registrar["lnybro.dk registrar DNS (manual)"]
        a["A foundry → foundry_ipv4"]
    end

    subgraph inst["scaleway_instance_server.foundry (DEV1-S, nl-ams-1)"]
        direction LR
        sg{{"security group<br/>80, 443 open · 22 from foundry_ssh_allowed_cidrs"}}
        caddy["Caddy<br/>Let's Encrypt TLS"]
        foundry["foundry.service<br/>node main.js · :30000"]
        data[("/opt/foundry/data<br/>worlds · modules · assets")]
        sg --> caddy
        caddy -->|"3. reverse_proxy"| foundry
        foundry --> data
    end

    player -->|"1. resolve foundry.lnybro.dk"| a
    player -->|"2. HTTPS :443"| sg

    class registrar muted
    classDef muted fill:#f4f4f4,stroke:#bbb,color:#888,stroke-dasharray: 4 3
```

- The `A` record is added by hand at the registrar, pointing at the `foundry_ipv4` output.
- Foundry only answers while the server is powered on: 16:00–24:00 Mon–Fri and 06:00–24:00 Sat–Sun, or after a manual start.
- Port 30000 is not open in the security group; only Caddy reaches Foundry.

## Resources in `foundry.tf`

The OpenTofu resources and what they reference. Arrows point from a resource to the resource it depends on. Everything is created only while `enable_foundry` is true.

```mermaid
flowchart TB
    website_project["data.scaleway_account_project.website<br/>(data.tf, organization ID)"]

    subgraph proj["scaleway_account_project.foundry (enable_foundry)"]
        direction TB

        subgraph iam["IAM"]
            app_b["…_iam_application.foundry_backup"]
            pol_b["…_iam_policy.foundry_backup<br/>ObjectStorageFullAccess in foundry project"]
            key_b["…_iam_api_key.foundry_backup"]
            app_s["…_iam_application.foundry_scheduler"]
            pol_s["…_iam_policy.foundry_scheduler<br/>InstancesFullAccess in foundry project"]
            key_s["…_iam_api_key.foundry_scheduler"]
            app_g["…_iam_application.foundry_github_power"]
            pol_g["…_iam_policy.foundry_github_power<br/>InstancesFullAccess in foundry project"]
            key_g["…_iam_api_key.foundry_github_power<br/>→ output foundry_power_secret_key"]
            pol_b --> app_b
            key_b --> app_b
            pol_s --> app_s
            key_s --> app_s
            pol_g --> app_g
            key_g --> app_g
        end

        subgraph instances["Instances (nl-ams-1)"]
            ip["…_instance_ip.foundry<br/>routed_ipv4"]
            sg["…_instance_security_group.foundry"]
            server["…_instance_server.foundry<br/>DEV1-S · ubuntu_noble · 20 GB sbs_volume<br/>cloud_init = cloud-init.yaml.tftpl"]
            server --> ip
            server --> sg
        end

        subgraph os["Object Storage (nl-ams)"]
            bucket[("…_object_bucket.foundry_backups<br/>lnybro-foundry-backups<br/>archive/ expires after 30 days")]
        end

        subgraph jobs["Serverless Jobs (nl-ams, Europe/Copenhagen)"]
            j1["…_job_definition.foundry_power[start-weekdays]<br/>poweron · 0 16 * * 1-5"]
            j2["…_job_definition.foundry_power[start-weekends]<br/>poweron · 0 6 * * 0,6"]
            j3["…_job_definition.foundry_power[stop-nightly]<br/>poweroff · 0 0 * * *"]
        end

        server -->|"backup key in cloud-init"| key_b
        j1 & j2 & j3 -->|"SERVER_ID"| server
        j1 & j2 & j3 -->|"SCW_SECRET_KEY"| key_s
    end

    proj --> website_project
    app_b --> website_project
    app_s --> website_project
    app_g --> website_project
```

- The server ignores changes to `state`, `image` and `cloud_init`, so the schedule can power it on and off, and an edit in this folder never replaces the server and wipes its disk. cloud-init only runs on the first boot.
- The backup, scheduler and GitHub power keys can only reach the `foundry` project, not the website or the `lnybro-tfstates` bucket.
- The `foundry_power_secret_key` output is copied by hand into the `FOUNDRY_POWER_SECRET_KEY` GitHub secret.
- The deploy API key must be allowed to create projects and IAM applications, policies and API keys.
- Foundry itself is installed by hand with `install-foundry.sh` and a licensed, time-limited download link.

## Daily power and backup cycle

What happens on the server over a day, and where the backup goes.

```mermaid
flowchart LR
    subgraph jobs["Serverless Jobs (scheduler/power.sh)"]
        on["poweron<br/>16:00 Mon–Fri · 06:00 Sat–Sun"]
        off["poweroff<br/>00:00 daily"]
    end

    manual["foundry-power.yml<br/>workflow_dispatch: poweron / poweroff"]

    subgraph server["scaleway_instance_server.foundry"]
        boot["boot → foundry.service + Caddy start"]
        timer["foundry-backup.timer 23:50<br/>backup.sh: stop Foundry, rclone sync"]
    end

    subgraph bucket["lnybro-foundry-backups"]
        current["current/<br/>mirror of /opt/foundry/data"]
        archive["archive/&lt;date&gt;/<br/>changed + deleted files, 30 days"]
    end

    on -->|"1. power on"| boot
    manual -.->|"any time"| boot
    timer -->|"2. sync"| current
    timer -->|"2. --backup-dir"| archive
    off -->|"3. power off, compute billing stops"| server
```

- Each job checks the server's state first and does nothing if the server is already on (or off).
- `foundry-power.yml` runs `scheduler/power.sh` with the `FOUNDRY_POWER_SECRET_KEY` secret; a manual start lasts until the next 00:00 power-off.
- Foundry closes at 23:50 for the backup, ten minutes before the power-off.
