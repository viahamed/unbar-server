#!/usr/bin/env bash
# install.sh — One-line installer for unbar-server:
#   curl -fsSL https://raw.githubusercontent.com/viahamed/unbar-server/v1.0.6/install.sh | sudo bash
#
# Fetches the main script, puts it in /usr/local/bin/unbar-server
# and opens the interactive menu.
#
# Pinned release (item 7, 1.0.4): the installer and the script it fetches
# are pinned to the release tag v1.0.6, never to the moving "main" branch,
# and the downloaded script's SHA-256 is checked against the SHA256SUMS
# file published in the repo at that same tag before anything is installed
# or executed. Any mismatch aborts the install and the previously installed
# version (if any) stays untouched. Tag this commit as v1.0.6 before
# publishing the installer — until the tag exists the installer refuses
# to install anything unverified. For the next release, update the tag
# name here, in unbar-server (SELF_PIN) and in the README one-liners,
# regenerate SHA256SUMS from the release tree
# (sha256sum unbar-server install.sh > SHA256SUMS), commit, and tag it.
set -euo pipefail

REPO="viahamed/unbar-server"
PINNED_REF="v1.0.6"
RAW="https://raw.githubusercontent.com/$REPO/$PINNED_REF"
INSTALL_PATH="/usr/local/bin/unbar-server"

# Installation needs root; if not run with sudo, either continue with sudo
# (when the install file has been downloaded) or say clearly how to run it.
if [[ "$(id -u)" -ne 0 ]]; then
    if command -v sudo >/dev/null 2>&1 && [[ -f "$0" ]]; then
        echo "Root access is required; continuing with sudo..."
        exec sudo bash "$0" "$@"
    fi
    echo "Error: installing unbar-server requires root access." >&2
    echo "Run it like this:" >&2
    echo "  curl -fsSL $RAW/install.sh | sudo bash" >&2
    exit 1
fi

command -v curl >/dev/null 2>&1 || {
    echo "Error: curl not found; install it first (e.g.: apt install curl)" >&2
    exit 1
}

command -v sha256sum >/dev/null 2>&1 || {
    echo "Error: sha256sum not found; install coreutils first" >&2
    exit 1
}

echo "Downloading unbar-server from $REPO@$PINNED_REF ..."
tmp="$(mktemp)"
sums_dir="$(mktemp -d)"
cleanup() { rm -f "$tmp"; rm -rf "$sums_dir"; }
# Download to a temp file first so that if the download fails, the currently
# installed version stays untouched.
curl -fsSL "$RAW/unbar-server" -o "$tmp" || {
    cleanup
    echo "Error: downloading unbar-server failed; check the internet connection or the repo address" >&2
    exit 1
}
head -n 1 "$tmp" | grep -q '^#!/usr/bin/env bash' || {
    cleanup
    echo "Error: the downloaded file is not a valid script" >&2
    exit 1
}
bash -n "$tmp" || {
    cleanup
    echo "Error: the downloaded script has a syntax error; refusing to install it" >&2
    exit 1
}
# Verify the SHA-256 of the downloaded script against the checksums
# published in the repo at the same pinned commit (SHA256SUMS). Fail closed:
# on any download or verification failure, abort and install nothing.
curl -fsSL "$RAW/SHA256SUMS" -o "$sums_dir/SHA256SUMS" || {
    cleanup
    echo "Error: could not download SHA256SUMS for $REPO@$PINNED_REF; refusing to install an unverified script" >&2
    exit 1
}
expected="$(grep -E '^[0-9a-f]{64}[[:space:]]+\*?unbar-server$' "$sums_dir/SHA256SUMS" | awk '{print $1}' | head -1 || true)"
actual="$(sha256sum "$tmp" | awk '{print $1}')"
if [[ -z "$expected" ]]; then
    cleanup
    echo "Error: SHA256SUMS has no entry for unbar-server; refusing to install an unverified script" >&2
    exit 1
fi
if [[ "$expected" != "$actual" ]]; then
    cleanup
    echo "Error: SHA-256 mismatch for the downloaded unbar-server script (expected $expected, got $actual); refusing to install it" >&2
    exit 1
fi
echo "SHA-256 verified against SHA256SUMS at $PINNED_REF"
install -m 755 "$tmp" "$INSTALL_PATH"
cleanup
echo "Installed: $INSTALL_PATH"
# Short command: bare `unbar` opens the menu, same as `unbar-server`
ln -sf "$INSTALL_PATH" /usr/local/bin/unbar

# The menu reads from the terminal; when installed via a pipe, stdin
# is no longer the terminal (EOF) — so I reconnect input to /dev/tty so
# the menu does not close immediately.
if [[ -e /dev/tty ]]; then
    exec "$INSTALL_PATH" < /dev/tty
else
    exec "$INSTALL_PATH"
fi
