#!/bin/bash
# Backs up the Foundry data folder (worlds, systems, modules, uploaded assets) to Object Storage.
#
# The bucket's current/ folder mirrors the data folder. Files that changed or were deleted since
# the last backup are moved to archive/<date>/, which the bucket expires after 30 days.
#
# Foundry is stopped first so its world databases are consistent. foundry-backup.timer runs this
# at 23:50, ten minutes before the scheduled power-off, and leaves Foundry stopped.
# For a manual backup that starts Foundry again afterwards:
#   systemctl start foundry-backup.service              (leaves Foundry stopped)
#   set -a; . /etc/foundry/backup.env; set +a; /opt/foundry/bin/backup.sh --restart
set -euo pipefail

: "${BACKUP_BUCKET:?BACKUP_BUCKET is not set; see /etc/foundry/backup.env}"

restart=false
if [[ "${1:-}" == "--restart" ]]; then
  restart=true
fi

was_running=false
if systemctl is-active --quiet foundry.service; then
  was_running=true
  echo "Stopping Foundry..."
  systemctl stop foundry.service
fi

stamp=$(date +%Y-%m-%d_%H%M)
echo "Backing up to ${BACKUP_BUCKET}/current (changes archived to archive/${stamp})..."
rclone sync /opt/foundry/data "backup:${BACKUP_BUCKET}/current" \
  --backup-dir "backup:${BACKUP_BUCKET}/archive/${stamp}" \
  --exclude "Logs/**" \
  --fast-list

if [[ "$restart" == true && "$was_running" == true ]]; then
  echo "Starting Foundry again..."
  systemctl start foundry.service
fi

echo "Backup done."
