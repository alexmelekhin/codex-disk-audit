#!/bin/bash

mkdir -p work

export AUDIT_DIR=/mnt/ssd1/
export CODEX_HOME="$HOME/.codex-disk-audit"
export UID="$(id -u)"
export GID="$(id -g)"

docker compose run --rm audit
