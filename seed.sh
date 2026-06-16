#!/usr/bin/env bash
# seed.sh — public, SECRET-FREE "bootstrap-of-the-bootstrap" for an S1 node
# (Mac Mini M4 Pro ⇄ DGX Spark).
#
# CANONICAL COPY lives in the PUBLIC, branch-protected repo dynamicxperts/bootstrap.
# (This in-repo copy is a non-authoritative mirror — edit the public one too.)
# The ONLY command you hand-run on a fresh Mac Mini:
#
#   curl -fsSL https://raw.githubusercontent.com/dynamicxperts/bootstrap/main/seed.sh | bash
#
# High-trust variant — verify integrity first (sha256 is published in
# docs/operations/s1-node-bootstrap-260615.md):
#   curl -fsSL https://raw.githubusercontent.com/dynamicxperts/bootstrap/main/seed.sh -o /tmp/seed.sh
#   shasum -a 256 /tmp/seed.sh        # compare to the runbook, then:
#   bash /tmp/seed.sh
#
# SECURITY: this file carries NO credentials and clones NO private source by
# itself. It installs the toolchain, runs GitHub *device-flow* auth (nothing
# typed/pasted/in shell history; token lands in the macOS keychain), then clones
# the PRIVATE repo dynamicxperts/sudoself — which stays gated behind GitHub SSO
# auth — and hands off to scripts/node-bootstrap/bootstrap-s1-node.sh. Publishing
# this seed exposes nothing: the clone still requires auth the reader doesn't have.
#
# The approving GitHub account MUST be SSO-authorized for the dynamicxperts org
# with read on dynamicxperts/sudoself, or the clone 404s (same failure mode as an
# unauthenticated private fetch).
set -euo pipefail

REPO="dynamicxperts/sudoself"
DEST="${HOME}/Dev/sudoself"
say() { printf '\033[36m[seed]\033[0m %s\n' "$*"; }

# 1. Xcode Command Line Tools (provides git). On a truly fresh Mac this pops a
#    GUI "Install" dialog — the one unavoidable click; the script then waits.
#    (Pre-stage via the MDM config profile to skip it on managed nodes.)
say "1/6 Xcode Command Line Tools"
if ! xcode-select -p >/dev/null 2>&1; then
  xcode-select --install || true
  say "    accept the 'Install' dialog; waiting for it to finish…"
  until xcode-select -p >/dev/null 2>&1; do sleep 10; done
fi

# 2. Homebrew (its installer is public) + PATH for this shell.
say "2/6 Homebrew"
if ! command -v brew >/dev/null 2>&1; then
  NONINTERACTIVE=1 /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
fi
[ -x /opt/homebrew/bin/brew ] && eval "$(/opt/homebrew/bin/brew shellenv)"

# 3. gh + git
say "3/6 gh + git"
brew list gh  >/dev/null 2>&1 || brew install gh
brew list git >/dev/null 2>&1 || brew install git

# 4. GitHub auth — FORCED device-code flow. Under `curl|bash` the script body is
#    on stdin, so we detach gh's stdin (</dev/null) and disable prompts; gh then
#    falls to the device-code flow instead of opening a local browser / asking for
#    git-protocol (which could hang or consume the piped script).
say "4/6 GitHub auth (device code)"
if ! gh auth status -h github.com >/dev/null 2>&1; then
  say "    a one-time code will appear — open https://github.com/login/device and"
  say "    approve it with an account that has SSO access to dynamicxperts."
  GH_PROMPT_DISABLED=1 gh auth login --hostname github.com --git-protocol https --web </dev/null || {
    say "    non-interactive auth failed. Open Terminal, run:  gh auth login"
    say "    (GitHub.com → HTTPS → 'Login with a web browser' → device code), then re-run this seed."
    exit 1
  }
fi
gh auth setup-git -h github.com   # tokenless credential helper — no token in .git/config

# 5. Clone the PRIVATE repo (GitHub auth gates this).
say "5/6 clone ${REPO} → ${DEST}"
mkdir -p "$(dirname "$DEST")"
if [ -d "${DEST}/.git" ]; then
  git -C "$DEST" remote set-url origin "https://github.com/${REPO}.git"
  git -C "$DEST" pull --ff-only || true
else
  gh repo clone "$REPO" "$DEST"
  git -C "$DEST" remote set-url origin "https://github.com/${REPO}.git"   # ensure no token persisted
fi

# 6. Hand off to the full installer (idempotent + resumable).
say "6/6 launching node bootstrap"
exec bash "${DEST}/scripts/node-bootstrap/bootstrap-s1-node.sh" "$@"
