#!/usr/bin/env bash
# Regression test: the soar unit's key path must be valid on every systemd
# the script supports. LoadCredential exists from systemd 248, but the %d
# specifier only from 251; %d/key made the unit invalid on 248-250
# (Ubuntu 22.04 = 249). Older systemd (<248) reads the key file directly.
set -u
cd "$(dirname "$0")/.." || exit 1
fail=0
check() { # check <description> <condition...>
    local desc="$1"; shift
    if "$@"; then echo "ok: $desc"; else echo "FAIL: $desc"; fail=1; fi
}

# The generated unit must never contain the %d specifier.
check "no %d/key assignment in script" bash -c '! grep -q "key_arg=\"%d/key\"" unbar-server'
check "uses \${CREDENTIALS_DIRECTORY}/key" grep -qF "key_arg='\${CREDENTIALS_DIRECTORY}/key'" unbar-server
check "direct key-file fallback kept" grep -q 'key_arg="\$KEY_FILE"' unbar-server
check "credential gate stays at systemd 248" grep -q 'soar_uses_credential() { \[\[ "\$(systemd_version)" -ge 248 \]\]; }' unbar-server

# Behaviour per systemd version, using the script's own gate function.
eval "$(grep '^soar_uses_credential()' unbar-server)"
for pair in "204:Ubuntu 14.04" "229:Ubuntu 16.04" "237:Ubuntu 18.04" \
            "245:Ubuntu 20.04" "247:pre-credential" "248:first-credential" \
            "249:Ubuntu 22.04" "250:pre-%d" "251:first-%d" "255:Ubuntu 24.04" "259:newer"; do
    v="${pair%%:*}"; label="${pair#*:}"
    systemd_version() { echo "$v"; }
    if [[ "$v" -ge 248 ]]; then
        check "systemd $v ($label): credential used" soar_uses_credential
    else
        if soar_uses_credential; then echo "FAIL: systemd $v ($label): direct key file"; fail=1
        else echo "ok: systemd $v ($label): direct key file"; fi
    fi
done

bash -n unbar-server && echo "ok: bash -n unbar-server" || { echo "FAIL: bash -n"; fail=1; }
exit "$fail"
