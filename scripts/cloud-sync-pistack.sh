#!/usr/bin/env bash
# Refresh ichylinux/pistack on Cloud Agent boot and link skills + worker agents.
# Called from the environment start script (and may be reused from install).
set -euo pipefail

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$repo_root"

PISTACK_DIR=/opt/pistack
PISTACK_URL=https://github.com/ichylinux/pistack.git

if [[ ! -d "${PISTACK_DIR}/.git" ]]; then
  rm -rf /tmp/pistack-src
  git clone --depth 1 "${PISTACK_URL}" /tmp/pistack-src
  sudo rm -rf "${PISTACK_DIR}"
  sudo mv /tmp/pistack-src "${PISTACK_DIR}"
  sudo chown -R "$(id -un):$(id -gn)" "${PISTACK_DIR}"
else
  git -C "${PISTACK_DIR}" fetch --depth 1 origin main
  git -C "${PISTACK_DIR}" reset --hard FETCH_HEAD
fi

bash "${PISTACK_DIR}/scripts/link.sh"

if [[ -d .cursor ]]; then
  mkdir -p .cursor/agents
  for agent in "${PISTACK_DIR}"/agents/*.md; do
    ln -sfn "${agent}" ".cursor/agents/$(basename "${agent}")"
  done
fi