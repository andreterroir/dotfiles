#!/usr/bin/env bash
# vi: set ft=bash
# Enable the personal Rex server's socket; it listens from the next boot.
set -euo pipefail

if ! rpm -q rex >/dev/null 2>&1; then
	echo '>rex-server: rex is not installed; skipping' >&2
	exit 0
fi

loginctl enable-linger "$(id -un)" >/dev/null 2>&1 || true

# Enabled, not started: the socket comes up with the next boot.
if ! systemctl --user enable rex.socket; then
	echo '>rex-server: no systemd user manager; enable rex.socket by hand in a session' >&2
	exit 0
fi
