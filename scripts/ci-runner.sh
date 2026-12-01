#!/usr/bin/env bash
# Runs the GitHub Actions runner on this PC in Docker (.github/runner/README.md), on the system
# Docker daemon, which starts at boot, rather than Docker Desktop.
#
#   up      build the image and start the runner; the first start registers it with the repository
#   down    stop it; it keeps its registration and caches
#   logs    follow its logs
#   status  print what GitHub says about it
#   remove  stop it, remove it from the repository, and delete its volumes
set -euo pipefail

cd "$(dirname "${BASH_SOURCE[0]}")/.."

readonly REPO=ashtanko/flutter_bloc_app_template
readonly NAME="${RUNNER_NAME:-flutter_bloc_app_template-pc}"
readonly IMAGE=flutter_bloc_app_template-ci-runner:2.338.2
readonly STATE_VOLUME=flutter_bloc_app_template-ci_state
DOCKER=(docker --context "${CI_DOCKER_CONTEXT:-default}")
COMPOSE=("${DOCKER[@]}" compose -f .github/runner/compose.yaml)

# The state volume holds the runner's credentials once it registered.
registered() {
    "${DOCKER[@]}" volume inspect "$STATE_VOLUME" >/dev/null 2>&1 &&
        "${DOCKER[@]}" run --rm --volume "$STATE_VOLUME:/runner-state:ro" --entrypoint test "$IMAGE" -f /runner-state/.runner
}

runner_id() {
    gh api "repos/$REPO/actions/runners" --jq ".runners[] | select(.name == \"$NAME\") | .id"
}

case "${1:-}" in
up)
    "${COMPOSE[@]}" build
    token=""
    if ! registered; then
        # A registration token works once, for an hour; it is never written to disk.
        token="$(gh api --method POST "repos/$REPO/actions/runners/registration-token" --jq .token)"
    fi
    RUNNER_TOKEN="$token" RUNNER_NAME="$NAME" "${COMPOSE[@]}" up --detach
    echo "The runner $NAME is starting; check it with: bash scripts/ci-runner.sh status"
    ;;
down)
    "${COMPOSE[@]}" down
    ;;
logs)
    "${COMPOSE[@]}" logs --follow
    ;;
status)
    gh api "repos/$REPO/actions/runners" \
        --jq ".runners[] | select(.name == \"$NAME\") | \"\(.name): \(.status), \(if .busy then \"busy\" else \"idle\" end), labels \([.labels[].name] | join(\", \"))\""
    echo "CI_RUNNER: $(gh variable get CI_RUNNER --repo "$REPO" 2>/dev/null || echo "not set, so workflows use GitHub-hosted runners")"
    ;;
remove)
    "${COMPOSE[@]}" down --volumes
    id="$(runner_id)"
    if [[ -n "$id" ]]; then
        gh api --method DELETE "repos/$REPO/actions/runners/$id"
        echo "Removed the runner $NAME from $REPO"
    fi
    ;;
*)
    echo "usage: $0 up|down|logs|status|remove" >&2
    exit 64
    ;;
esac
