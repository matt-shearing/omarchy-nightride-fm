#!/bin/bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
PLAYER="$ROOT/bin/nightride-player"

bash -n "$PLAYER"

status=$("$PLAYER" status)
echo "$status" | jq -e '.ok == true' >/dev/null
echo "$status" | jq -e '.running == true or .running == false' >/dev/null

# Meta feed speaks SSE and names every station we ship.
meta=$(timeout 8 curl -sN -H "Accept: text/event-stream" --max-time 8 https://nightride.fm/meta | head -n 40 || true)
echo "$meta" | grep -q 'data: '
for station in nightride chillsynth datawave spacesynth darksynth horrorsynth ebsm rekt rektory rektify d-notive; do
  echo "$meta" | grep -q "\"station\":\"$station\""
done

echo "ok"
