#!/bin/sh
# Powers the Foundry server on or off through the Scaleway Instance API.
# Run by the scheduled Serverless Jobs in infrastructure/foundry.tf (curl image, POSIX sh) and by
# the "Foundry power" GitHub workflow. Does nothing if the server is not in a state the action applies to,
# for example a power-on when the GM already started it.
#
# Environment:
#   ACTION          poweron or poweroff ("poweroff" releases the hardware, so compute billing stops)
#   SCW_ZONE        zone of the server, e.g. nl-ams-1
#   SERVER_ID       server UUID
#   SCW_SECRET_KEY  API secret key allowed to manage the server
set -eu

api="https://api.scaleway.com/instance/v1/zones/${SCW_ZONE}/servers/${SERVER_ID}"

state=$(curl -fsS -H "X-Auth-Token: ${SCW_SECRET_KEY}" "$api" \
  | grep -oE '"state": ?"(running|stopped|stopped in place|starting|stopping|locked)"' \
  | head -n 1 \
  | sed -E 's/.*"([^"]+)"$/\1/')

echo "Server ${SERVER_ID} is ${state:-unknown}; requested action: ${ACTION}"

case "${ACTION}:${state}" in
  "poweron:stopped" | "poweron:stopped in place" | "poweroff:running") ;;
  *)
    echo "Nothing to do."
    exit 0
    ;;
esac

curl -fsS -X POST \
  -H "X-Auth-Token: ${SCW_SECRET_KEY}" \
  -H "Content-Type: application/json" \
  -d "{\"action\":\"${ACTION}\"}" \
  "${api}/action"
echo
echo "Requested ${ACTION}."
