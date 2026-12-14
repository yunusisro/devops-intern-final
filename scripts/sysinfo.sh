#!/bin/sh
# sysinfo.sh - report host environment.
set -eu
# POSIX sh has no "pipefail"; enable it only where the shell supports it.
# shellcheck disable=SC3040
(set -o pipefail) 2>/dev/null && set -o pipefail

echo "== Host report =="
echo "User:      $(id -un) (effective UID $(id -u))"
echo "Hostname:  $(hostname)"
echo "Kernel:    $(uname -r)"
echo "Date:      $(date +%Y-%m-%dT%H:%M:%S%z)"
echo
echo "== Disk usage =="
df -h /
echo
echo "== Memory usage =="
if command -v free >/dev/null 2>&1; then
  free -h
else
  echo "free(1) not available"
fi
echo
echo "== Docker daemon =="
if command -v docker >/dev/null 2>&1; then
  if docker info >/dev/null 2>&1; then
    echo "Docker daemon: running"
  else
    echo "Docker daemon: NOT running (or no permission)"
  fi
else
  echo "Docker daemon: docker CLI not installed"
fi
