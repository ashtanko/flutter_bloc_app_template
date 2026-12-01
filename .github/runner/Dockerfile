# syntax=docker/dockerfile:1
# The GitHub Actions runner on the owner's PC (.github/runner/README.md). Jobs run as the image's unprivileged `runner` user and see only
# the container's named volumes, never the host's home directory.
FROM ghcr.io/actions/actions-runner:2.338.2@sha256:6d0b2d80d80f143f77dcb676e50920100bbb547e39e883454d57f45ab8c31300

USER root

# What GitHub's ubuntu image has and the workflows use: gcc and make, lcov for the coverage report, and unzip, zip and xz for the Flutter SDK download.
RUN apt-get update \
    && apt-get install --yes --no-install-recommends build-essential file lcov make unzip xz-utils zip \
    && rm -rf /var/lib/apt/lists/*

# Each directory below is a named volume in compose.yaml; creating it here, owned by runner, gives
# the volume that owner when Docker first fills it.
RUN install -d -o runner -g runner /runner-state /home/runner/_work /home/runner/.pub-cache /home/runner/.cache

COPY --chmod=0755 entrypoint.sh /usr/local/bin/flutter_bloc_app_template-runner

USER runner
WORKDIR /home/runner
ENTRYPOINT ["/usr/local/bin/flutter_bloc_app_template-runner"]
