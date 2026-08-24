# ai-testing — devcontainer image
# Follows ref-devcontainer pattern: all versions from .env via build ARGs.
ARG BASE_IMAGE_DIGEST
FROM mcr.microsoft.com/devcontainers/base@${BASE_IMAGE_DIGEST}

# Force apt over HTTPS
RUN set -e; \
    for f in /etc/apt/sources.list.d/ubuntu.sources /etc/apt/sources.list; do \
      [ -f "$f" ] && sed -i 's|http://|https://|g' "$f"; \
    done

ARG APT_ZSH_VERSION
ARG APT_GIT_VERSION

RUN apt-get update && apt-get install -y --no-install-recommends \
      zsh=${APT_ZSH_VERSION} \
      git=${APT_GIT_VERSION} \
      libffi-dev \
      build-essential \
 && rm -rf /var/lib/apt/lists/*

# Workspace directory with correct ownership
RUN mkdir -p /workspace && chown vscode:vscode /workspace

USER vscode
WORKDIR /workspace

# mise — polyglot version manager (pinned)
ARG MISE_VERSION
RUN curl -fsSL https://mise.run | MISE_VERSION=${MISE_VERSION} sh \
 && echo 'eval "$(~/.local/bin/mise activate zsh)"' >> ~/.zshrc \
 && echo 'eval "$(~/.local/bin/mise activate bash)"' >> ~/.bashrc

ENV PATH="/home/vscode/.local/bin:/home/vscode/.local/share/mise/shims:${PATH}"

# Copy mise config + .env for version resolution
COPY --chown=vscode:vscode mise.toml ./
COPY --chown=vscode:vscode .devcontainer/.env ./.devcontainer/.env

# Install all mise-managed tools (Python, Node, Java, Kotlin, Gradle, uv)
RUN mise trust && mise install

# JAVA_HOME for tools that read it directly
RUN ln -sfn "$(mise where java)" /home/vscode/.java-home
ENV JAVA_HOME="/home/vscode/.java-home"

# Kotlin Jupyter Kernel — installed at build time so it survives container rebuilds
ARG KOTLIN_JUPYTER_KERNEL_VERSION
RUN pip install --no-cache-dir kotlin-jupyter-kernel==${KOTLIN_JUPYTER_KERNEL_VERSION} \
 && python -m kotlin_kernel add-kernel

# Healthcheck
HEALTHCHECK --interval=30s --timeout=5s --start-period=15s --retries=3 \
  CMD node --version >/dev/null 2>&1 || exit 1
