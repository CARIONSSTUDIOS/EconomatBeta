# A blank Ubuntu 24.04 server, to try the Kovo platform on your own computer
# (local_test.md). It plays the rented server: systemd runs inside it, as on a
# real one, and nothing of Kovo is installed yet. You install Kovo in it by
# hand, with the same steps as on the real server.
#
# For trying things only: never put real restaurants or real people in it.
#
#   docker build -t kovo-test-machine deploy/docker-test
FROM ubuntu:24.04

# "container" tells systemd where it runs. Every prompt of apt is answered
# with its default, and the clock is UTC, like the real server.
ENV container=docker \
    LANG=C.UTF-8 \
    LC_ALL=C.UTF-8 \
    DEBIAN_FRONTEND=noninteractive

RUN apt-get update \
 && apt-get install -y --no-install-recommends \
        systemd systemd-sysv dbus sudo ca-certificates curl gnupg unzip tzdata nano less \
 && apt-get clean \
 && rm -rf /var/lib/apt/lists/*

# What a container has no use for: login prompts, hardware devices, the clock
# service (the computer's own clock is used). And Docker's Ubuntu image stops
# packages from starting their services (policy-rc.d): a real server lets
# them start, so PostgreSQL and Caddy run as soon as they're installed.
RUN systemctl mask getty.target console-getty.service systemd-udevd.service \
        systemd-udevd-control.socket systemd-udevd-kernel.socket systemd-logind.service \
        systemd-timesyncd.service \
 && rm -f /usr/sbin/policy-rc.d

# The admin user you work as, with sudo, as on a rented server (never root).
# No password exists in this test machine, so sudo doesn't ask for one; and
# sudo keeps DEBIAN_FRONTEND, so apt never stops to ask a question.
RUN useradd --create-home --shell /bin/bash --groups sudo admin \
 && printf '%s\n' 'admin ALL=(ALL) NOPASSWD:ALL' 'Defaults env_keep += "DEBIAN_FRONTEND"' > /etc/sudoers.d/admin \
 && chmod 0440 /etc/sudoers.d/admin \
 && visudo -c -q

# systemd stops cleanly on this signal (docker stop).
STOPSIGNAL SIGRTMIN+3
CMD ["/sbin/init"]
