# CI runner on the owner's PC

CI runs on the owner's PC instead of GitHub's runners, with the same setup as `ashtanko/aima`'s
`.github/runner`.

This repository is public, so anyone can open a pull request from a fork, and a self-hosted runner
would run that code on the PC. Each job's `runs-on` therefore sends only pushes and pull requests
from branches of this repository (the owner's, Renovate's, Dependabot's) to the PC:

```yaml
runs-on: ${{ (github.event_name != 'pull_request' || github.event.pull_request.head.repo.full_name == github.repository) && vars.CI_RUNNER || 'ubuntu-latest' }}
```

With the repository variable `CI_RUNNER` set to `flutter_bloc_app_template-local`, those jobs go to this runner; fork
pull requests, and every job while `CI_RUNNER` is unset, use GitHub's runners, which are free for
public repositories. Jobs that need what this runner does not have stay on GitHub's runners:
Android emulator jobs (KVM and `sudo`), macOS jobs, and steps that need Docker (the Codacy
analysis CLI step runs only when `runner.environment` is `github-hosted`; Codacy's GitHub app still
analyses every pull request).

## What runs where

- The runner is the official `ghcr.io/actions/actions-runner` image, pinned by version and digest
  in [`Dockerfile`](Dockerfile), plus what GitHub's ubuntu image gives the workflows and the
  official image lacks: gcc, make, lcov, unzip, zip and xz. `subosito/flutter-action` installs Flutter in the job, as on GitHub's runners.
- [`compose.yaml`](compose.yaml) runs it on the **system** Docker daemon (`docker --context
  default`), which systemd starts at boot. It restarts unless stopped.
- Jobs run as the image's unprivileged `runner` user, with no capability, `no-new-privileges`
  (so `sudo` fails), no host directory, and no Docker socket. They see only the named volumes
  `flutter_bloc_app_template-ci_state`, `flutter_bloc_app_template-ci_work`, `flutter_bloc_app_template-ci_pub-cache`, `flutter_bloc_app_template-ci_cache`. The container gets at most 16 CPUs and 48 GB of memory.

## Commands

From the repository root:

```bash
bash scripts/ci-runner.sh up        # build the image and start; the first start registers the runner
gh variable set CI_RUNNER --body flutter_bloc_app_template-local --repo ashtanko/flutter_bloc_app_template   # send every job to it
bash scripts/ci-runner.sh status    # the runner's state on GitHub, and CI_RUNNER
bash scripts/ci-runner.sh logs      # follow its logs
bash scripts/ci-runner.sh down      # stop it; it keeps its registration and caches
```

The same commands exist as `make ci-runner-up`, `make ci-runner-status` and so on.

The first `up` asks GitHub for a registration token with `gh`, which is valid for an hour and used
once; the runner keeps its own credentials in the `flutter_bloc_app_template-ci_state` volume, so later starts pass
no token.

Jobs wait while the PC is off and fail if no runner picks them up within 24 hours. Rerun them
from the pull request once it is on.

## Going back to GitHub's runners

Once billing works again:

```bash
gh variable delete CI_RUNNER --repo ashtanko/flutter_bloc_app_template   # every job goes back to ubuntu-latest
bash scripts/ci-runner.sh remove                       # unregister the runner and delete its volumes
```

## When the image does not build

Docker may keep an expired login for `ghcr.io`, and then a pull of the public base image fails
with "denied". `docker logout ghcr.io` removes it.
