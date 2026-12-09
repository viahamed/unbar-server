#!/usr/bin/env bash
# install.sh — One-line installer for unbar-server (the link never changes):
#   curl -fsSL https://raw.githubusercontent.com/viahamed/unbar-server/latest/install.sh | sudo bash
#
# Fetches the main script, puts it in /usr/local/bin/unbar-server
# and opens the interactive menu.
#
# Always the latest release (1.0.7): the file LATEST on the `latest` branch
# names the newest release tag (e.g. v1.0.7). The script is downloaded from
# that TAG (never from a moving branch) and its SHA-256 is checked against
# the SHA256SUMS file published at that same tag before anything is
# installed or executed. Any mismatch aborts the install and the previously
# installed version (if any) stays untouched. If LATEST cannot be read, the
# installer falls back to its built-in PINNED_REF (and it never picks a
# release older than PINNED_REF). The installed script then keeps itself on
# the latest release on every run (see auto_self_update in unbar-server).
# Release steps: see the README (maintainers section).
set -euo pipefail

REPO="viahamed/unbar-server"
PINNED_REF="v1.0.10"
RAW_BASE="https://raw.githubusercontent.com/$REPO"
LATEST_URL="$RAW_BASE/latest/LATEST"
ONE_LINER="curl -fsSL $RAW_BASE/latest/install.sh | sudo bash"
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
    echo "  $ONE_LINER" >&2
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

# vX.Y.Z -> "X Y Z" (numbers), or non-zero
tag_triplet() {
    [[ "${1:-}" =~ ^v([0-9]{1,4})\.([0-9]{1,4})\.([0-9]{1,4})$ ]] || return 1
    echo "$((10#${BASH_REMATCH[1]})) $((10#${BASH_REMATCH[2]})) $((10#${BASH_REMATCH[3]}))"
}
tag_newer() {  # tag_newer A B -> 0 when A is strictly newer than B
    local -a x y
    read -r -a x <<< "$(tag_triplet "$1")" || return 1
    read -r -a y <<< "$(tag_triplet "$2")" || return 1
    [[ ${#x[@]} -eq 3 && ${#y[@]} -eq 3 ]] || return 1
    local i
    for i in 0 1 2; do
        (( x[i] > y[i] )) && return 0
        (( x[i] < y[i] )) && return 1
    done
    return 1
}

# Which release to install: the tag named by LATEST, or PINNED_REF when
# LATEST cannot be read, is malformed, or is older than PINNED_REF.
REF="$PINNED_REF"
latest="$(curl -fsSL --max-time 15 "$LATEST_URL" 2>/dev/null | head -n 1 | tr -d '[:space:]' || true)"
if tag_triplet "$latest" >/dev/null 2>&1; then
    tag_newer "$latest" "$PINNED_REF" && REF="$latest"
else
    echo "Note: could not read the latest release tag; installing the built-in release $PINNED_REF" >&2
fi
RAW="$RAW_BASE/$REF"

echo "Downloading unbar-server from $REPO@$REF ..."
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
    echo "Error: could not download SHA256SUMS for $REPO@$REF; refusing to install an unverified script" >&2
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
echo "SHA-256 verified against SHA256SUMS at $REF"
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
