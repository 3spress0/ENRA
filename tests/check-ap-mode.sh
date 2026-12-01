#!/usr/bin/env bash
set -Eeuo pipefail

ROOT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
ENRA_SCRIPT="$ROOT_DIR/enra.sh"
tmp_dir="$(mktemp -d)"
trap 'rm -rf "$tmp_dir"' EXIT
mkdir -p "$tmp_dir/bin"

awk '
    /^check_ap_mode\(\) \{/ { active = 1 }
    active { print }
    active && /^}/ { exit }
' "$ENRA_SCRIPT" > "$tmp_dir/check-ap-mode.sh"

grep -q '^check_ap_mode() {$' "$tmp_dir/check-ap-mode.sh" || {
    printf '[FAIL] Could not extract check_ap_mode().\n' >&2
    exit 1
}

cat > "$tmp_dir/bin/ip" <<'EOF'
#!/usr/bin/env bash
case "$*" in
    "-o link show dev wlan0")
        printf '3: wlan0: <BROADCAST,MULTICAST,UP,LOWER_UP> mtu 1500 state UP mode DORMANT\n'
        ;;
    "link set dev wlan0 down")
        printf 'ip down\n' >> "$ENRA_TEST_CALLS"
        ;;
    "link set dev wlan0 up")
        printf 'ip up\n' >> "$ENRA_TEST_CALLS"
        ;;
    *)
        printf 'Unexpected ip call: %s\n' "$*" >&2
        exit 2
        ;;
esac
EOF

cat > "$tmp_dir/bin/iw" <<'EOF'
#!/usr/bin/env bash
case "$*" in
    "dev wlan0 info")
        printf 'Interface wlan0\n ifindex 3\n wiphy 0\n type %s\n' "$(cat "$ENRA_TEST_MODE")"
        ;;
    "dev wlan0 link")
        if [[ "${ENRA_TEST_CONNECTED:-no}" == "yes" ]]; then
            printf 'Connected to 00:11:22:33:44:55 (on wlan0)\n'
        else
            printf 'Not connected.\n'
        fi
        ;;
    "dev wlan0 set type __ap")
        printf 'iw set __ap\n' >> "$ENRA_TEST_CALLS"
        if [[ "${ENRA_TEST_AP_FAIL:-no}" == "yes" ]]; then
            printf 'command failed: Device or resource busy (-16)\n' >&2
            exit 1
        fi
        printf 'AP\n' > "$ENRA_TEST_MODE"
        ;;
    "dev wlan0 set type managed")
        printf 'iw set managed\n' >> "$ENRA_TEST_CALLS"
        printf 'managed\n' > "$ENRA_TEST_MODE"
        ;;
    *)
        printf 'Unexpected iw call: %s\n' "$*" >&2
        exit 2
        ;;
esac
EOF

cat > "$tmp_dir/bin/rfkill" <<'EOF'
#!/usr/bin/env bash
exit 0
EOF

chmod +x "$tmp_dir/bin/ip" "$tmp_dir/bin/iw" "$tmp_dir/bin/rfkill"

cat > "$tmp_dir/helpers.sh" <<'EOF'
die() {
    printf '[ERROR] %s\n' "$*" >&2
    exit 1
}
success() {
    printf '[PASS] %s\n' "$*"
}
supports_ap_mode() {
    [[ "${ENRA_TEST_AP_SUPPORTED:-yes}" == "yes" ]]
}
EOF
cat "$tmp_dir/check-ap-mode.sh" >> "$tmp_dir/helpers.sh"

cat > "$tmp_dir/run-check.sh" <<'EOF'
#!/usr/bin/env bash
set -Eeuo pipefail
source "$ENRA_TEST_HELPERS"
check_ap_mode wlan0
EOF
chmod +x "$tmp_dir/run-check.sh"

export PATH="$tmp_dir/bin:$PATH"
export ENRA_TEST_HELPERS="$tmp_dir/helpers.sh"
export ENRA_TEST_MODE="$tmp_dir/mode"
export ENRA_TEST_CALLS="$tmp_dir/calls"

printf 'managed\n' > "$ENRA_TEST_MODE"
: > "$ENRA_TEST_CALLS"
"$tmp_dir/run-check.sh" >/dev/null

[[ "$(cat "$ENRA_TEST_MODE")" == "managed" ]] || {
    printf '[FAIL] Successful AP-mode probe did not restore managed mode.\n' >&2
    exit 1
}
grep -Fxq 'ip down' "$ENRA_TEST_CALLS"
grep -Fxq 'iw set __ap' "$ENRA_TEST_CALLS"
grep -Fxq 'iw set managed' "$ENRA_TEST_CALLS"
grep -Fxq 'ip up' "$ENRA_TEST_CALLS"
printf '[PASS] AP-mode probe switches to AP and restores the original interface state.\n'

printf 'managed\n' > "$ENRA_TEST_MODE"
: > "$ENRA_TEST_CALLS"
set +e
ENRA_TEST_AP_FAIL=yes "$tmp_dir/run-check.sh" > "$tmp_dir/failure.out" 2>&1
status=$?
set -e
output="$(cat "$tmp_dir/failure.out")"
if (( status == 0 )) || ! grep -q 'Device or resource busy' <<< "$output"; then
    printf '[FAIL] AP-mode probe did not report the kernel's driver error.\n' >&2
    printf '%s\n' "$output" >&2
    exit 1
fi
[[ "$(cat "$ENRA_TEST_MODE")" == "managed" ]] || {
    printf '[FAIL] Failed AP-mode probe did not restore managed mode.\n' >&2
    exit 1
}
grep -Fxq 'iw set managed' "$ENRA_TEST_CALLS"
grep -Fxq 'ip up' "$ENRA_TEST_CALLS"
printf '[PASS] Failed AP-mode probe reports the kernel error and restores the interface.\n'

printf 'managed\n' > "$ENRA_TEST_MODE"
: > "$ENRA_TEST_CALLS"
set +e
ENRA_TEST_CONNECTED=yes "$tmp_dir/run-check.sh" > "$tmp_dir/connected.out" 2>&1
status=$?
set -e
output="$(cat "$tmp_dir/connected.out")"
if (( status == 0 )) || ! grep -q 'currently connected to another Wi-Fi network' <<< "$output"; then
    printf '[FAIL] AP-mode probe did not reject an associated Wi-Fi interface.\n' >&2
    printf '%s\n' "$output" >&2
    exit 1
fi
[[ ! -s "$ENRA_TEST_CALLS" ]] || {
    printf '[FAIL] AP-mode probe changed an associated interface.\n' >&2
    exit 1
}
printf '[PASS] An interface connected to another network is rejected without changing its mode.\n'

printf 'ENRA AP-mode validation checks passed.\n'
