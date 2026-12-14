ARG SUITE=sid
FROM debian:${SUITE}-slim

# Layer 1: allow Debian apt to fetch as root inside proot (avoids _apt sandbox failure)
RUN printf 'APT::Sandbox::User "root";\n' > /etc/apt/apt.conf.d/99proot-sandbox

# Layer 2: refresh Debian arm64 package index + ca-certificates
RUN apt-get update \
 && apt-get install -y --no-install-recommends ca-certificates \
 && rm -rf /var/lib/apt/lists/*

# Layer 3: keep Debian /usr/bin first so Termux Bionic apt never shadows Debian apt
ENV PATH="/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin"

CMD ["/bin/bash"]
