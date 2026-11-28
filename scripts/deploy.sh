#!/usr/bin/env bash
#
# One-command deploy for the Personal Ledger app.
#
#   ./scripts/deploy.sh                # iPhone if a team ID is set (see .env), else simulator
#   ./scripts/deploy.sh sim            # build + install + launch on the simulator
#   ./scripts/deploy.sh sim --shot     # ...and save a screenshot under docs/screenshots/<date>/
#   ./scripts/deploy.sh device         # deploy to a connected iPhone (needs a team ID)
#
# The team ID comes from DEVELOPMENT_TEAM in the environment, or else from the
# gitignored .env at the repo root (copy .env.example). With no target given, a
# team ID means the iPhone and no team ID means the simulator.
#
# Regenerates the Xcode project from project.yml first, so it always matches source.
# The device path needs a one-time signing setup in Xcode (see docs/running-the-app.md).
set -euo pipefail

SCHEME="PersonalLedger"
BUNDLE_ID="com.hazim.personalledger"
CONFIG="Debug"
SIMULATOR="${SIMULATOR:-iPhone 17 Pro}"
ENV_FILE=".env"
# Keys read from .env. Anything else in the file is ignored.
ENV_KEYS=(DEVELOPMENT_TEAM DEVICE_UDID)

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

log()  { printf "\033[1;34m▶ %s\033[0m\n" "$*"; }
err()  { printf "\033[1;31m✗ %s\033[0m\n" "$*" >&2; }

# Reads KEY=VALUE lines from .env without executing the file. A variable already
# set in the environment wins over the file.
load_env_file() {
  [[ -f "$ENV_FILE" ]] || return 0
  local line key value
  while IFS= read -r line || [[ -n "$line" ]]; do
    [[ "$line" =~ ^[[:space:]]*(#|$) ]] && continue
    [[ "$line" =~ ^[[:space:]]*([A-Z_]+)[[:space:]]*=[[:space:]]*(.*)$ ]] || continue
    key="${BASH_REMATCH[1]}"
    value="${BASH_REMATCH[2]%%[[:space:]]#*}"      # drop a trailing comment
    value="${value%"${value##*[![:space:]]}"}"     # trim trailing spaces
    value="${value#[\"\']}"; value="${value%[\"\']}" # strip surrounding quotes
    [[ " ${ENV_KEYS[*]} " == *" $key "* ]] || continue
    [[ -n "${!key:-}" ]] || export "$key=$value"
  done < "$ENV_FILE"
}

load_env_file

# A team ID is 10 uppercase letters and digits (the OU of your signing certificate).
if [[ -n "${DEVELOPMENT_TEAM:-}" && ! "$DEVELOPMENT_TEAM" =~ ^[A-Z0-9]{10}$ ]]; then
  err "DEVELOPMENT_TEAM='$DEVELOPMENT_TEAM' isn't a 10-character team ID. Fix it in $ENV_FILE or your environment."
  exit 1
fi

# Arguments: an optional target (sim|device) and an optional --shot, in any order.
TARGET=""
SHOT=false
for arg in "$@"; do
  case "$arg" in
    sim|device) TARGET="$arg" ;;
    --shot) SHOT=true ;;
    *) err "Usage: $0 [sim|device] [--shot]"; exit 1 ;;
  esac
done
if [[ -z "$TARGET" ]]; then
  if [[ -n "${DEVELOPMENT_TEAM:-}" ]]; then
    TARGET="device"; log "Target: iPhone (team $DEVELOPMENT_TEAM is set; pass 'sim' for the simulator)"
  else
    TARGET="sim"; log "Target: simulator (no DEVELOPMENT_TEAM in the environment or $ENV_FILE)"
  fi
fi

command -v xcodegen >/dev/null || { err "xcodegen not found — run: brew install xcodegen"; exit 1; }

log "Regenerating Xcode project from project.yml"
xcodegen generate >/dev/null

# Resolve the built .app path for a given -destination.
app_path() {
  local settings dir name
  settings="$(xcodebuild -scheme "$SCHEME" -configuration "$CONFIG" -destination "$1" \
                -showBuildSettings CODE_SIGNING_ALLOWED=NO 2>/dev/null)"
  dir="$(echo "$settings"  | awk -F' = ' '/ TARGET_BUILD_DIR =/{print $2; exit}')"
  name="$(echo "$settings" | awk -F' = ' '/ FULL_PRODUCT_NAME =/{print $2; exit}')"
  echo "$dir/$name"
}

case "$TARGET" in
  sim)
    log "Booting simulator: $SIMULATOR"
    xcrun simctl boot "$SIMULATOR" 2>/dev/null || true
    open -a Simulator 2>/dev/null || open "$(xcode-select -p)/Applications/Simulator.app" 2>/dev/null || true

    log "Building (simulator, unsigned)"
    xcodebuild -scheme "$SCHEME" -configuration "$CONFIG" \
      -destination "platform=iOS Simulator,name=$SIMULATOR" \
      build CODE_SIGNING_ALLOWED=NO >/dev/null

    APP="$(app_path "platform=iOS Simulator,name=$SIMULATOR")"
    log "Installing: $APP"
    xcrun simctl install "$SIMULATOR" "$APP"
    log "Launching $BUNDLE_ID"
    xcrun simctl launch "$SIMULATOR" "$BUNDLE_ID" >/dev/null

    if [[ "$SHOT" == true ]]; then
      DAY="$(date +%F)"; OUT="docs/screenshots/$DAY/$(date +%H%M%S).png"
      mkdir -p "docs/screenshots/$DAY"
      xcrun simctl io "$SIMULATOR" screenshot "$OUT" >/dev/null 2>&1
      log "Saved screenshot: $OUT"
    fi
    ;;

  device)
    : "${DEVELOPMENT_TEAM:?Set your 10-char Team ID in $ENV_FILE (copy .env.example), or run  DEVELOPMENT_TEAM=ABCDE12345 ./scripts/deploy.sh device  (find it in Xcode > Settings > Accounts > your team).}"

    log "Finding a connected iPhone"
    UDID="${DEVICE_UDID:-}"
    if [[ -z "$UDID" ]]; then
      # Newer devicectl leaves the Reality column blank for real devices, so match
      # "not simulated" rather than "physical"; the UDID pattern skips the header.
      UDID="$(xcrun devicectl list devices 2>/dev/null \
        | awk 'tolower($0) !~ /simulated/ {
            for (i=1;i<=NF;i++) if ($i ~ /^[0-9A-Fa-f]{8}-[0-9A-Fa-f]{16}$/ || $i ~ /^[0-9A-Fa-f]{40}$/) { print $i; exit }
          }')"
    fi
    [[ -n "$UDID" ]] || { err "No connected iPhone. Plug in via USB, unlock, tap Trust, and enable Developer Mode (Settings > Privacy & Security). You can also pass DEVICE_UDID=<udid>."; exit 1; }
    log "Device UDID: $UDID"

    # Clean first: after the weekly profile expiry an incremental build embeds the
    # new profile without re-signing, leaving a stale seal that iOS refuses to launch.
    log "Building + signing (team $DEVELOPMENT_TEAM)"
    xcodebuild -scheme "$SCHEME" -configuration "$CONFIG" -destination "id=$UDID" \
      -allowProvisioningUpdates \
      DEVELOPMENT_TEAM="$DEVELOPMENT_TEAM" CODE_SIGN_STYLE=Automatic \
      clean build >/dev/null

    APP="$(app_path "id=$UDID")"
    log "Installing to device: $APP"
    xcrun devicectl device install app --device "$UDID" "$APP"
    log "Launching on device"
    LERR="$(mktemp)"
    if ! xcrun devicectl device process launch --device "$UDID" "$BUNDLE_ID" 2>"$LERR"; then
      if grep -qiE "not been explicitly trusted|invalid code signature" "$LERR"; then
        err "Installed OK, but iOS needs you to TRUST this developer once before it can launch:"
        err "  iPhone → Settings → General → VPN & Device Management → Developer App → tap your Apple ID → Trust"
        err "Then tap the app icon on the phone, or re-run this command."
      else
        cat "$LERR" >&2
      fi
      rm -f "$LERR"; exit 0
    fi
    rm -f "$LERR"
    ;;

  *)
    err "Usage: $0 [sim|device] [--shot]"; exit 1 ;;
esac

log "Done ✔"
