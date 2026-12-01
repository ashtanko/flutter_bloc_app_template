#!/usr/bin/env bash
# Registers the runner with the repository on its first start, keeps its credentials in the
# state volume, and runs it. Later starts reuse the credentials and need no token.
set -euo pipefail

readonly STATE=/runner-state
readonly FILES=(.runner .credentials .credentials_rsaparams)

cd /home/runner
for file in "${FILES[@]}"; do
    if [[ -f "$STATE/$file" ]]; then
        cp "$STATE/$file" "./$file"
    fi
done

if [[ ! -f .runner ]]; then
    if [[ -z "${RUNNER_TOKEN:-}" ]]; then
        echo "flutter_bloc_app_template-runner: not registered yet; start it with scripts/ci-runner.sh up, which passes a registration token" >&2
        exit 64
    fi
    ./config.sh --unattended --replace \
        --url "$RUNNER_URL" \
        --token "$RUNNER_TOKEN" \
        --name "$RUNNER_NAME" \
        --labels "$RUNNER_LABELS" \
        --work /home/runner/_work
    for file in "${FILES[@]}"; do
        cp "./$file" "$STATE/$file"
    done
fi
unset RUNNER_TOKEN

exec ./run.sh
