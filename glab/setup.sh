#!/usr/bin/env bash
# Configure glab (GitLab CLI) preferences.
#
# glab self-manages its config in its own default location, so it is not
# symlinked from these dotfiles; this applies the preference overrides via the
# glab CLI instead. (The ci/co aliases glab ships with are built-in, so there
# is nothing to set for them.)
set -euo pipefail

if ! command -v glab >/dev/null 2>&1; then
  echo "glab not installed; skipping glab setup."
  exit 0
fi

# `glab config set` must run inside a git repository (a glab quirk). The
# dotfiles repo is one — cd to its root.
cd "$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

# Overrides vs glab defaults (dark / true / false respectively).
glab config set glamour_style auto
glab config set check_update false
glab config set display_hyperlinks true
