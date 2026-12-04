# syntax=docker/dockerfile:1
ARG JAVA_IMAGE=java-parent
FROM beevelop/java:latest@sha256:1d19f3185429f5f6e9cf1aa1ce7c10c008fc9e398d4423b4b6285513a4785f61 AS java-parent
FROM ${JAVA_IMAGE}

LABEL org.opencontainers.image.title="Beevelop Android SDK" \
      org.opencontainers.image.description="Android SDK and build tools for Linux x86-64." \
      org.opencontainers.image.source="https://github.com/beevelop/docker-android" \
      org.opencontainers.image.documentation="https://github.com/beevelop/docker-android/blob/latest/README.md" \
      org.opencontainers.image.licenses="MIT"

ENV ANDROID_HOME=/opt/android \
    ANDROID_SDK_ROOT=/opt/android \
    ANDROID_BUILD_TOOLS_VERSION=37.0.0 \
    ANT_HOME=/usr/share/ant \
    MAVEN_HOME=/usr/share/maven \
    GRADLE_HOME=/usr/share/gradle

ENV PATH="${PATH}:${ANDROID_HOME}/cmdline-tools/latest/bin:${ANDROID_HOME}/platform-tools:${ANDROID_HOME}/build-tools/${ANDROID_BUILD_TOOLS_VERSION}:${GRADLE_HOME}/bin"

WORKDIR /opt

ARG TARGETARCH

# Google's Android SDK build-tools and platform-tools for Linux use x86-64 binaries.
RUN test "$TARGETARCH" = amd64 && \
    apt-get update && \
    apt-get install -y --no-install-recommends ant ca-certificates curl maven unzip wget && \
    rm -rf /var/lib/apt/lists/*

# Update the Gradle release and checksum together.
ENV GRADLE_VERSION=8.14.8
ARG GRADLE_SHA256=94da89692fc3ca6d2d0ce6bb48548762ea0f1897ba444286f5c7f3759c7af651
RUN set -eu; \
    tmp_dir="$(mktemp -d)"; \
    trap 'rm -rf "$tmp_dir"' EXIT; \
    curl --fail --silent --show-error --location --retry 3 \
        "https://services.gradle.org/distributions/gradle-${GRADLE_VERSION}-bin.zip" \
        --output "$tmp_dir/gradle.zip"; \
    printf '%s  %s\n' "$GRADLE_SHA256" "$tmp_dir/gradle.zip" | sha256sum --check --strict; \
    unzip -q "$tmp_dir/gradle.zip" -d /usr/share; \
    mv "/usr/share/gradle-${GRADLE_VERSION}" "$GRADLE_HOME"; \
    ln -s "$GRADLE_HOME/bin/gradle" /usr/local/bin/gradle

# Command-Line Tools 22 retains a self-contained Java sdkmanager.
ARG ANDROID_COMMAND_LINE_TOOLS_BUILD=15859902
ARG ANDROID_COMMAND_LINE_TOOLS_SHA256=4e4c464f145a7512b57d088ac6c278c03c9eea610886b35a5e0804e74eedf583
RUN set -eu; \
    tmp_dir="$(mktemp -d)"; \
    trap 'rm -rf "$tmp_dir"' EXIT; \
    curl --fail --silent --show-error --location --retry 3 \
        "https://dl.google.com/android/repository/commandlinetools-linux-${ANDROID_COMMAND_LINE_TOOLS_BUILD}_latest.zip" \
        --output "$tmp_dir/command-line-tools.zip"; \
    printf '%s  %s\n' "$ANDROID_COMMAND_LINE_TOOLS_SHA256" "$tmp_dir/command-line-tools.zip" | sha256sum --check --strict; \
    unzip -q "$tmp_dir/command-line-tools.zip" -d "$tmp_dir"; \
    mkdir -p "$ANDROID_HOME/cmdline-tools"; \
    mv "$tmp_dir/cmdline-tools" "$ANDROID_HOME/cmdline-tools/latest"; \
    ANDROID_USER_HOME="$tmp_dir/.android"; \
    export ANDROID_USER_HOME; \
    yes | sdkmanager --sdk_root="$ANDROID_HOME" --licenses >/dev/null; \
    sdkmanager --sdk_root="$ANDROID_HOME" --channel=0 --install \
        'platform-tools' \
        'build-tools;36.0.0' "build-tools;${ANDROID_BUILD_TOOLS_VERSION}" \
        'platforms;android-34' 'platforms;android-35' 'platforms;android-36' \
        'platforms;android-37.0' 'platforms;android-37.2'; \
    rm -rf "$ANDROID_HOME/licenses"

CMD ["bash"]
