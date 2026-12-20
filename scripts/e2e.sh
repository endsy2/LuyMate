#!/usr/bin/env bash
# LM-140 vertical-slice end-to-end check. Mock AI only: no paid calls, no network beyond localhost.
#   1. API sequence test (workerd + local D1): voice → preview → confirm → daily total → audio.
#   2. Flutter integration_test on a running Android emulator against an isolated local API.
# Usage: scripts/e2e.sh            (needs an emulator running: flutter emulators --launch luymate_pixel)
#        SKIP_DEVICE=1 scripts/e2e.sh   (API part only)
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
PORT="${E2E_PORT:-8790}"
STATE="$(mktemp -d)"
cleanup() {
  # Stop the API and its workerd child (killing only the pnpm wrapper leaves the port bound).
  [[ -n "${API_PID:-}" ]] && pkill -P "$API_PID" 2>/dev/null || true
  [[ -n "${API_PID:-}" ]] && kill "$API_PID" 2>/dev/null || true
  if [[ -n "${API_PID:-}" ]]; then
    for p in $(lsof -t -nP -iTCP:"$PORT" -sTCP:LISTEN 2>/dev/null); do kill "$p" 2>/dev/null || true; done
  fi
  rm -rf "$STATE"
}
trap cleanup EXIT

echo "== API vertical slice (vitest) =="
(cd "$ROOT/apps/api" && pnpm exec vitest run test/vertical-slice.test.ts)

[[ "${SKIP_DEVICE:-}" == 1 ]] && { echo "Device part skipped (SKIP_DEVICE=1)."; exit 0; }

DEVICE="$(cd "$ROOT/apps/mobile" && flutter devices --machine 2>/dev/null | python3 -c 'import sys,json; d=[x["id"] for x in json.load(sys.stdin) if x.get("targetPlatform","").startswith("android")]; print(d[0] if d else "")')"
[[ -z "$DEVICE" ]] && { echo "No Android device/emulator running. Start one: flutter emulators --launch luymate_pixel"; exit 1; }

if lsof -nP -iTCP:"$PORT" -sTCP:LISTEN >/dev/null 2>&1; then echo "Port $PORT is busy; set E2E_PORT to a free port."; exit 1; fi
echo "== Isolated local API on :$PORT (state in $STATE) =="
cd "$ROOT/apps/api"
pnpm exec wrangler d1 migrations apply luymate-db --local --persist-to "$STATE" >/dev/null
pnpm exec wrangler dev --port "$PORT" --ip 0.0.0.0 --persist-to "$STATE" --var AI_PROVIDER:mock >"$STATE/api.log" 2>&1 &
API_PID=$!
for _ in $(seq 1 60); do curl -sf "http://localhost:$PORT/health" >/dev/null && break; sleep 1; done
curl -sf "http://localhost:$PORT/health" >/dev/null || { echo "API did not start"; cat "$STATE/api.log"; exit 1; }

echo "== Flutter integration_test on $DEVICE =="
cd "$ROOT/apps/mobile"
flutter test integration_test/vertical_slice_test.dart -d "$DEVICE" --dart-define=API_BASE_URL="http://10.0.2.2:$PORT"
echo "E2E PASS"
