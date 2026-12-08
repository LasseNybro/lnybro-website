# Foundry VTT server

A Scaleway DEV1-S instance (2 vCPU, 2 GB RAM, 20 GB block storage, nl-ams-1) that runs
[Foundry Virtual Tabletop](https://foundryvtt.com) at https://foundry.lnybro.dk.
The infrastructure is in [infrastructure/foundry.tf](../../infrastructure/foundry.tf). This folder holds what runs on the server.

| File | Purpose |
|---|---|
| `cloud-init.yaml.tftpl` | First-boot setup: packages, Node.js, Caddy, users, files, swap, timezone |
| `foundry.service` | systemd unit that runs Foundry as the `foundry` user on port 30000 |
| `start-foundry.sh` | Finds Foundry's `main.js` and starts it with the data folder |
| `install-foundry.sh` | Installs or updates Foundry from a licensed download link |
| `backup.sh`, `foundry-backup.service`, `foundry-backup.timer` | Nightly backup to Object Storage at 23:50 |
| `backup-trigger.pub` | Public half of the workflow's backup SSH key (you generate and commit it, see step 3) |
| `scheduler/power.sh` | Powers the server on/off; used by the nightly power-off job and the GitHub workflow |

## How it runs

- **Starting:** the server is only powered on by hand. Run the **Foundry power** workflow in GitHub Actions
  (Actions → Foundry power → Run workflow → `poweron`). It takes 1–2 minutes to boot.
- **Stopping:** run the workflow with `poweroff` when you are done. It first backs up the server over SSH
  (Foundry is stopped for this) and only powers it off if the backup succeeded. If you forget, a Serverless
  Job powers it off at 00:00 every night (Europe/Copenhagen). Powered off, only the IP address and disk are billed.
- **HTTPS:** Caddy serves `foundry.lnybro.dk` with an automatic Let's Encrypt certificate and forwards to Foundry.
- **Backups:** at 23:50 Foundry is stopped and the data folder is synced to the `lnybro-foundry-backups` bucket:
  `current/` mirrors the data, and changed or deleted files are kept in `archive/<date>/` for 30 days.
  **Foundry closes at 23:50**, so games should wrap up before then.
- **Project:** everything is in the website's Scaleway project. The server's backup key, the scheduler's
  key and the Foundry power workflow's key only have access to that project. The scheduler and power keys
  can only manage instances; the backup key can reach every bucket in the project.
- **API keys:** the deploy key cannot manage IAM, so all three keys are created by hand in the console (step 4).
  The backup and scheduler keys are passed to OpenTofu from GitHub secrets, so they are in the OpenTofu state.
  The power workflow's key is only used by GitHub and never reaches OpenTofu.

## First-time setup

1. **Deploy prerequisites.** Besides what the website needs, the API key in the
   `SCALEWAY_ACCESS_KEY`/`SCALEWAY_SECRET_KEY` secrets must be allowed to manage Instances and Serverless
   Jobs in the project. It needs no IAM permissions.
2. **Your SSH key, before the first deploy.** In the Scaleway console, open the website's project dashboard →
   **Credentials** → SSH keys → add your public key (for example `~/.ssh/id_rsa.pub`). Keys belong to a project,
   and a server only gets the keys its project had when it was created; there is no password login. A key
   added later has to be put on the server by hand, or the server recreated.
3. **Backup SSH key, before the first deploy.** The Foundry power workflow uses its own SSH key to back up the
   server before a manual power-off. It logs in as the `backup-trigger` user, and the only thing it can do is
   start `foundry-backup.service`. Generate the key pair yourself, so the private key is never in the OpenTofu
   state: commit the public key, save the private key as a GitHub secret, then delete the local copy.

   From the repository root, in bash (Linux, macOS, Git Bash):

   ```sh
   ssh-keygen -t ed25519 -N "" -C foundry-backup-trigger -f foundry-backup-trigger
   cp foundry-backup-trigger.pub backend/foundry/backup-trigger.pub      # commit this file
   gh secret set FOUNDRY_BACKUP_SSH_KEY --env foundry-server-power < foundry-backup-trigger
   rm foundry-backup-trigger foundry-backup-trigger.pub
   ```

   The deploy stops with an error if `backend/foundry/backup-trigger.pub` is missing.
4. **API keys, before the first deploy.** In the Scaleway console, under IAM → Applications, create three
   applications. Give each a policy with one rule for the website's project and the permission set below,
   then generate an API key for it with the website's project as the default project:

   | Application | Permission set | What uses it |
   |---|---|---|
   | `foundry-backup` | `ObjectStorageFullAccess` | The server, to write backups |
   | `foundry-scheduler` | `InstancesFullAccess` | The nightly power-off job |
   | `foundry-github-power` | `InstancesFullAccess` | The Foundry power workflow |

   Save the keys as GitHub secrets (each command asks for the value):

   ```sh
   gh secret set FOUNDRY_BACKUP_ACCESS_KEY        # foundry-backup access key
   gh secret set FOUNDRY_BACKUP_SECRET_KEY        # foundry-backup secret key
   gh secret set FOUNDRY_SCHEDULER_SECRET_KEY     # foundry-scheduler secret key
   gh secret set FOUNDRY_POWER_SECRET_KEY --env foundry-server-power      # foundry-github-power secret key
   ```

   The first three are repository secrets, because both the plan and the deploy workflow pass them to
   OpenTofu. The deploy stops with an error if they are missing. Set an expiry date on the power key (for
   example a year) as a reminder to rotate it. An expired backup or scheduler key fails silently, at night,
   so give those no expiry date or a reminder of their own.

   Optionally, narrow each policy rule with a **resource-level condition** on the resource name (step 4 of
   the rule in the console): the bucket name `lnybro-foundry-backups` for `foundry-backup`, and the server
   name `foundry` for the two instance applications. Without it, the backup key can reach every bucket in
   the project, including the website bucket. Resource-level conditions are new and only supported for some
   products, so check they work after the deploy (see *Check the key conditions* below). With the conditions
   in place, renaming the bucket (`foundry_backup_bucket_name`) or the server in `infrastructure/foundry.tf`
   breaks the keys until the conditions are updated to match.
5. **Deploy.** Merge to `main`. The deploy workflow creates the server, bucket and nightly job. Note the
   `foundry_ipv4` output in the workflow log (or the server's IP in the console).
6. **DNS.** At the `lnybro.dk` registrar, add an `A` record: `foundry` → the `foundry_ipv4` address.
   Caddy keeps retrying the certificate until the record resolves.
7. **Install Foundry.** First-boot setup takes a few minutes. Then:

   ```sh
   ssh root@<foundry_ipv4>
   cloud-init status --wait          # wait for first-boot setup to finish
   /opt/foundry/bin/install-foundry.sh '<timed download URL>'
   ```

   Get the URL from foundryvtt.com → your profile → **Purchased Licenses**: choose the **Node.js** build and
   copy the **Timed URL** (it expires after a few minutes). Pick **Foundry v14 or newer**: the server runs
   Node.js 24, which v13 and older do not support.
8. **License and admin password.** Open https://foundry.lnybro.dk, enter the license key, and set an
   administrator password in the Configuration tab **straight away**: until then anyone who finds the URL
   can open the setup screen.

Remember that the server may be powered off: start it with the **Foundry power** workflow first if needed.

## Check the key conditions

If the IAM policies have resource-level conditions (step 4), check once after the first deploy that they
allow what is needed and nothing more:

- **Backup key:** on the server, run `set -a; . /etc/foundry/backup.env; set +a`. Then
  `rclone lsd "backup:$BACKUP_BUCKET"` should work and `rclone lsd "backup:<website bucket>"` should be refused.
  Also run a manual backup (below).
- **Power key:** run the Foundry power workflow with `poweron`, then with `poweroff`.
- **Scheduler key:** the morning after, check the last run of the `foundry-stop-nightly` job under Serverless
  Jobs in the console.

## Maintenance

- **Update Foundry:** run `install-foundry.sh` again with a new timed URL. Worlds are kept; the previous
  version is kept in `/opt/foundry/app.previous`.
- **OS updates:** security updates install automatically (unattended-upgrades).
- **Node.js:** version 24 from the NodeSource apt repository. unattended-upgrades is configured to install its
  minor and patch updates too (`/etc/apt/apt.conf.d/52unattended-upgrades-nodesource`); a running Foundry picks
  them up the next time it starts. Node.js 24 is supported until April 30, 2028. To move to a newer major version later, check that
  Foundry supports it, then on the server run `curl -fsSL https://deb.nodesource.com/setup_<version>.x | bash -`
  and `apt-get install -y nodejs`, restart Foundry, and update `cloud-init.yaml.tftpl` to match.
- **Logs:** `journalctl -u foundry`, `journalctl -u foundry-backup`, `journalctl -u caddy`.
- **Rotate the power API key** (before it expires): generate a new API key for the `foundry-github-power`
  application in the console, save it with `gh secret set FOUNDRY_POWER_SECRET_KEY --env foundry-server-power`, run the Foundry power
  workflow once to check it works, then delete the old API key.
- **Rotate the scheduler API key:** generate a new API key for `foundry-scheduler`, save it with
  `gh secret set FOUNDRY_SCHEDULER_SECRET_KEY`, and wait for the next deploy to update the job before deleting
  the old key.
- **Rotate the backup API key:** generate a new API key for `foundry-backup` and save both halves with
  `gh secret set FOUNDRY_BACKUP_ACCESS_KEY` and `gh secret set FOUNDRY_BACKUP_SECRET_KEY`, so a new server
  gets it. cloud-init does not run again on an existing server, so also put the new keys into
  `RCLONE_CONFIG_BACKUP_ACCESS_KEY_ID` and `RCLONE_CONFIG_BACKUP_SECRET_ACCESS_KEY` in `/etc/foundry/backup.env`,
  run a manual backup to check it, then delete the old key.
- **Rotate the backup SSH key:** generate a new key pair as in step 3 and commit the new `backup-trigger.pub`.
  cloud-init does not run again on an existing server, so also replace the key on the server: as root, put
  the new line into `/home/backup-trigger/.ssh/authorized_keys` with the same `command="…",restrict` prefix as the
  old line. Then save the new private key with `gh secret set FOUNDRY_BACKUP_SSH_KEY --env foundry-server-power`.
- **Manual backup:** `systemctl start foundry-backup.service` (leaves Foundry stopped), or
  `set -a; . /etc/foundry/backup.env; set +a; /opt/foundry/bin/backup.sh --restart`.
- **Restore:** stop Foundry, then
  `set -a; . /etc/foundry/backup.env; set +a; rclone sync "backup:$BACKUP_BUCKET/current" /opt/foundry/data`,
  `chown -R foundry:foundry /opt/foundry/data`, and start Foundry.
- **Changing files in this folder:** cloud-init only runs on the first boot, and OpenTofu ignores changes to it
  so the server is never replaced by accident. Copy changed files to the server over SSH, or take a backup,
  replace the server (`tofu apply -replace=scaleway_instance_server.foundry`), reinstall Foundry and restore.
- **Changing the schedule:** edit `foundry_power_schedule` in `infrastructure/foundry.tf` (it has an example of a
  scheduled start), and the backup time in `foundry-backup.timer` if the power-off time changes.

## Cost (estimate, excl. VAT)

Compute is billed only while the server is on, at about €0.009/hour, so it depends on how much you use it.

| Item | ~€/month |
|---|---|
| DEV1-S compute: ~40 h (weekly sessions plus prep) / at most ~730 h | ~0.35 / at most ~6.55 |
| Routed IPv4 | ~2.92 |
| Block storage, 20 GB | ~1.50 |
| Backups and the nightly job | < 0.20 |
| **Total** | **~5 with light use** |
