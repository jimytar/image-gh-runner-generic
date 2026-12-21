# Upstream ARC runner image: ships the runner, the k8s container hooks, the Docker CLI and buildx.
# The tag is the actions/runner version (Renovate, dockerfile manager).
FROM ghcr.io/actions/actions-runner:2.339.1

ENV DEBIAN_FRONTEND=noninteractive
ARG USER=runner

SHELL ["/bin/bash", "-o", "pipefail", "-c"]

USER root

# Every RUN after an ARG sees it as an env var, so a changed ARG invalidates the cache from that
# point down. Each version ARG therefore sits right above the one RUN that uses it, rarest change
# first, so a Renovate bump only rebuilds its own layer and the ones below it.

# Base packages. The upstream image already has curl, jq, unzip, git (git-core PPA), libatomic1
# and the runtime libraries the runner needs (libicu).
# Passwordless sudo for the runner comes from the upstream image and is kept on purpose, so jobs
# moved over from GitHub-hosted runners can still apt-get what they need.
# zstd: actions/cache compresses with zstd when present (gzip otherwise).
RUN apt-get update && apt-get install -y --no-install-recommends \
    wget \
    openssh-client \
    rclone \
    tree \
    rsync \
    ca-certificates \
    gnupg \
    make \
    python3-pip \
    python3-venv \
    zstd \
    && rm -rf /var/lib/apt/lists/*

# renovate: datasource=github-releases depName=asdf-vm/asdf extractVersion=^v(?<version>.*)$
ARG ASDF=0.20.2
RUN curl -fL https://github.com/asdf-vm/asdf/releases/download/v${ASDF}/asdf-v${ASDF}-linux-amd64.tar.gz \
    | tar -xz -C /usr/local/bin \
    && chmod +x /usr/local/bin/asdf

# Docker Compose plugin (not part of the upstream image).
# renovate: datasource=github-releases depName=docker/compose extractVersion=^v(?<version>.*)$
ARG DOCKER_COMPOSE_VERSION=5.8.1
RUN curl -fL -o /usr/local/lib/docker/cli-plugins/docker-compose \
        https://github.com/docker/compose/releases/download/v${DOCKER_COMPOSE_VERSION}/docker-compose-linux-x86_64 \
    && chmod 755 /usr/local/lib/docker/cli-plugins/docker-compose \
    && docker compose version

USER ${USER}
WORKDIR /home/${USER}

ENV PATH="/home/${USER}/.asdf/shims:/usr/local/bin:${PATH}"

# renovate: datasource=node-version depName=node
ARG NODE=26.15.1
RUN asdf plugin add nodejs \
    && asdf install nodejs ${NODE} \
    && asdf set -u nodejs ${NODE}

# renovate: datasource=github-releases depName=gruntwork-io/terragrunt extractVersion=^v(?<version>.*)$
ARG TERRAGRUNT=1.2.4
RUN asdf plugin add terragrunt \
    && asdf install terragrunt ${TERRAGRUNT} \
    && asdf set -u terragrunt ${TERRAGRUNT}

# renovate: datasource=github-releases depName=hashicorp/terraform extractVersion=^v(?<version>.*)$
ARG TERRAFORM=1.17.3
RUN asdf plugin add terraform \
    && asdf install terraform ${TERRAFORM} \
    && asdf set -u terraform ${TERRAFORM}

# renovate: datasource=github-releases depName=helm/helm extractVersion=^v(?<version>.*)$
ARG HELM=4.3.3
RUN asdf plugin add helm \
    && asdf install helm ${HELM} \
    && asdf set -u helm ${HELM}

# renovate: datasource=github-releases depName=kubernetes/kubernetes extractVersion=^v(?<version>.*)$
ARG KUBECTL=1.38.0
RUN asdf plugin add kubectl \
    && asdf install kubectl ${KUBECTL} \
    && asdf set -u kubectl ${KUBECTL}
