# You can override BASE_IMAGE at build time if you want a pinned tag/digest.
# Example: --build-arg BASE_IMAGE=gcr.io/cloud-builders/mvn:3.9.9-temurin-17
ARG BASE_IMAGE=gcr.io/cloud-builders/mvn
FROM ${BASE_IMAGE}

# ---- OS packages & preparation (as root) ----
USER root

# Install useful build tools and clean up apt cache to keep the image lean.
RUN apt-get update && \
    apt-get install -y --no-install-recommends \
      git \
      curl \
      ca-certificates \
      openssh-client \
      unzip \
      gnupg \
    && rm -rf /var/lib/apt/lists/*

# Create a non-root user for safer builds (Cloud Build compatible).
ARG USERNAME=maven
ARG UID=10001
RUN useradd -m -u ${UID} -s /bin/bash ${USERNAME} && \
    mkdir -p /workspace /home/${USERNAME}/.m2 && \
    chown -R ${USERNAME}:${USERNAME} /workspace /home/${USERNAME}

# Helpful defaults: tune JVM for containers and make Maven a bit more predictable.
ENV MAVEN_OPTS="-XX:+UseContainerSupport -XX:MaxRAMPercentage=75.0 -Djava.awt.headless=true"
# Disable Maven HTTP keep-alive pooling (often stabilizes CI behind proxies).
ENV MAVEN_ARGS="-Dmaven.wagon.http.pool=false -Dhttp.keepAlive=false"

# (Optional) If you want to bake in a corporate CA bundle, drop it as ca.crt
# next to this Dockerfile and uncomment the following lines.
# COPY ca.crt /usr/local/share/ca-certificates/corporate-ca.crt
# RUN update-ca-certificates

# (Optional) If you want to bake in Maven settings (mirrors/servers),
# add a settings.xml next to this Dockerfile and uncomment the COPY below.
# TIP: Prefer mounting at runtime to avoid baking secrets into the image.
# COPY --chown=${USERNAME}:${USERNAME} settings.xml /home/${USERNAME}/.m2/settings.xml

# Work directory and user
WORKDIR /workspace
USER ${USERNAME}

# Default command shows Maven & Java versions; override in your CI step.
CMD ["bash", "-lc", "mvn -v && echo && java -version"]
