# Sourced by the other bin/ scripts. Resolves the repo, the run directory and its saved state.
set -euo pipefail

SKILL_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
REPO="$(cd "$SKILL_DIR/../../.." && pwd)"
RUNS="$REPO/build/verify"          # build/ is gitignored
BUNDLE_ID="dev.billstracker.app"
APP_GROUP="group.dev.billstracker.shared"

# The run to act on: $1 if given (a run dir), else build/verify/latest.
resolve_run() {
  RUN="${1:-$RUNS/latest}"
  [ -e "$RUN/state.env" ] || { echo "no run at $RUN (start one with bin/launch)" >&2; exit 2; }
  RUN="$(cd "$RUN" && pwd -P)"
  # shellcheck disable=SC1091
  source "$RUN/state.env"         # UDID, RUN_ID
  WORK="$RUN/work"
  EVIDENCE="$RUN/evidence"
}
