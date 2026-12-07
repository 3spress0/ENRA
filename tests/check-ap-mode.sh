#!/usr/bin/env bash
set -Eeuo pipefail

ROOT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
ENRA_SCRIPT="$ROOT_DIR/enra.sh"
tmp_dir="$(mktemp -d)"
trap 'rm -rf "$tmp_dir"' EXIT
mkdir -p "$tmp_dir/bin"

awk '
    /^interface_uses_rtl8821au\(\) \{/ { active = 1 }
    active { print }
    active && /^}/ { exit }
' "$ENRA_SCRIPT" > "$tmp_dir/interface-uses-rtl8821au.sh"

awk '
    /^supports_ap_mode\(\) \{/ { active = 1 }
    active { print }
    active && /^}/ { exit }
' "$ENRA_SCRIPT" > "$tmp_dir/supports-ap-mode.sh"

awk '
    /^check_ap_mode\(\) \{/ { active = 1 }
    active { print }
    active && /^}/ { exit }
' "$ENRA_SCRIPT" > "$tmp_dir/check-ap-mode.sh"

grep -q '^interface_uses_rtl8821au() {
grep -q '^check_ap_mode() {$' "$tmp_dir/check-ap-mode.sh"

cat > "$tmp_dir/bin/iw" <<'EOF'
#!/usr/bin/env bash
printf '%s\n' "$*" >> "$ENRA_TEST_CALLS"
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
    "phy phy0 info")
        if [[ "${ENRA_TEST_AP_SUPPORTED:-yes}" == "yes" ]]; then
            if [[ "${ENRA_TEST_AP_FORMAT:-indented}" == "unindented" ]]; then
                printf 'Supported interface modes:\n* IBSS\n* managed\n* AP\n'
            else
                printf 'Supported interface modes:\n * IBSS\n * managed\n * AP\n'
            fi
        else
            printf 'Supported interface modes:\n * IBSS\n * managed\n'
        fi
        ;;
    *)
        printf 'Unexpected iw call: %s\n' "$*" >&2
        exit 2
        ;;
esac
EOF

cat > "$tmp_dir/bin/ip" <<'EOF'
#!/usr/bin/env bash
printf 'Unexpected ip call: %s\n' "$*" >> "$ENRA_TEST_CALLS"
exit 99
EOF

chmod +x "$tmp_dir/bin/iw" "$tmp_dir/bin/ip"

cat > "$tmp_dir/helpers.sh" <<'EOF'
die() {
    printf '[ERROR] %s\n' "$*" >&2
    exit 1
}
success() {
    printf '[PASS] %s\n' "$*"
}
log() {
    printf '[INFO] %s\n' "$*"
}
EOF
cat "$tmp_dir/interface-uses-rtl8821au.sh" >> "$tmp_dir/helpers.sh"
cat "$tmp_dir/supports-ap-mode.sh" >> "$tmp_dir/helpers.sh"
cat "$tmp_dir/check-ap-mode.sh" >> "$tmp_dir/helpers.sh"

cat > "$tmp_dir/run-check.sh" <<'EOF'
#!/usr/bin/env bash
set -Eeuo pipefail
source "$ENRA_TEST_HELPERS"
check_ap_mode wlan0
EOF
chmod +x "$tmp_dir/run-check.sh"

export PATH="$tmp_dir/bin:$PATH"
export ENRA_TEST_MODE="$tmp_dir/mode"
export ENRA_TEST_CALLS="$tmp_dir/calls"
export ENRA_TEST_HELPERS="$tmp_dir/helpers.sh"
mkdir -p "$tmp_dir/sys-empty/class/net" "$tmp_dir/sys/class/net/wlan0/device/driver" "$tmp_dir/sys/module/8821au"
export ENRA_SYS_CLASS_NET="$tmp_dir/sys-empty/class/net"

printf 'managed\n' > "$ENRA_TEST_MODE"
: > "$ENRA_TEST_CALLS"
output="$("$tmp_dir/run-check.sh" 2>&1)"
grep -q 'passed ENRA.s AP capability check' <<< "$output"
grep -q 'hostapd performs the actual switch' <<< "$output"
if grep -Eq 'set type|Unexpected ip call' "$ENRA_TEST_CALLS"; then
    printf '[FAIL] AP capability check attempted to change the interface or IP link state.\n' >&2
    cat "$ENRA_TEST_CALLS" >&2
    exit 1
fi
printf '[PASS] AP capability check is non-invasive and delegates mode switching to hostapd.\n'

# Some drivers emit the Supported interface modes list without indentation.
: > "$ENRA_TEST_CALLS"
ENRA_TEST_AP_FORMAT=unindented "$tmp_dir/run-check.sh" > "$tmp_dir/unindented.out" 2>&1
grep -q 'passed ENRA.s AP capability check' "$tmp_dir/unindented.out"
printf '[PASS] Unindented iw interface-mode output is parsed correctly.\n'

printf 'managed\n' > "$ENRA_TEST_MODE"
: > "$ENRA_TEST_CALLS"
set +e
ENRA_TEST_AP_SUPPORTED=no "$tmp_dir/run-check.sh" > "$tmp_dir/unsupported.out" 2>&1
status=$?
set -e
if (( status == 0 )) || ! grep -q 'does not advertise AP mode' "$tmp_dir/unsupported.out"; then
    printf '[FAIL] AP capability check did not reject an interface without advertised AP support.\n' >&2
    cat "$tmp_dir/unsupported.out" >&2
    exit 1
fi
if grep -Eq 'set type|Unexpected ip call' "$ENRA_TEST_CALLS"; then
    printf '[FAIL] Unsupported interface check unexpectedly changed interface state.\n' >&2
    exit 1
fi
printf '[PASS] Unsupported AP capability is reported without modifying the interface.\n'

# The upstream 8821au DKMS driver documents AP/hostapd support even when
# its iw capability listing omits AP. Let hostapd perform the real test.
ln -s "$tmp_dir/sys/module/8821au" "$tmp_dir/sys/class/net/wlan0/device/driver/module"
export ENRA_SYS_CLASS_NET="$tmp_dir/sys/class/net"
: > "$ENRA_TEST_CALLS"
ENRA_TEST_AP_SUPPORTED=no "$tmp_dir/run-check.sh" > "$tmp_dir/8821au.out" 2>&1
grep -q 'Deferring the definitive check to hostapd startup' "$tmp_dir/8821au.out"
grep -q 'passed ENRA.s AP capability check' "$tmp_dir/8821au.out"
if grep -Eq 'set type|Unexpected ip call' "$ENRA_TEST_CALLS"; then
    printf '[FAIL] RTL8821AU fallback unexpectedly changed the interface state.\n' >&2
    exit 1
fi
printf '[PASS] Upstream 8821au driver is allowed through to hostapd runtime validation.\n'

printf 'managed\n' > "$ENRA_TEST_MODE"
: > "$ENRA_TEST_CALLS"
set +e
ENRA_TEST_CONNECTED=yes "$tmp_dir/run-check.sh" > "$tmp_dir/connected.out" 2>&1
status=$?
set -e
if (( status == 0 )) || ! grep -q 'currently connected to another Wi-Fi network' "$tmp_dir/connected.out"; then
    printf '[FAIL] AP capability check did not reject an associated Wi-Fi interface.\n' >&2
    cat "$tmp_dir/connected.out" >&2
    exit 1
fi
if grep -Eq 'set type|Unexpected ip call' "$ENRA_TEST_CALLS"; then
    printf '[FAIL] Associated interface check unexpectedly changed interface state.\n' >&2
    exit 1
fi
printf '[PASS] An interface connected to another network is rejected without changing its mode.\n'

printf 'ENRA AP capability checks passed.\n'
 "$tmp_dir/interface-uses-rtl8821au.sh"
grep -q '^supports_ap_mode() {
grep -q '^check_ap_mode() {$' "$tmp_dir/check-ap-mode.sh"

cat > "$tmp_dir/bin/iw" <<'EOF'
#!/usr/bin/env bash
printf '%s\n' "$*" >> "$ENRA_TEST_CALLS"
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
    "phy phy0 info")
        if [[ "${ENRA_TEST_AP_SUPPORTED:-yes}" == "yes" ]]; then
            printf 'Supported interface modes:\n * IBSS\n * managed\n * AP\n'
        else
            printf 'Supported interface modes:\n * IBSS\n * managed\n'
        fi
        ;;
    *)
        printf 'Unexpected iw call: %s\n' "$*" >&2
        exit 2
        ;;
esac
EOF

cat > "$tmp_dir/bin/ip" <<'EOF'
#!/usr/bin/env bash
printf 'Unexpected ip call: %s\n' "$*" >> "$ENRA_TEST_CALLS"
exit 99
EOF

chmod +x "$tmp_dir/bin/iw" "$tmp_dir/bin/ip"

cat > "$tmp_dir/helpers.sh" <<'EOF'
die() {
    printf '[ERROR] %s\n' "$*" >&2
    exit 1
}
success() {
    printf '[PASS] %s\n' "$*"
}
log() {
    printf '[INFO] %s\n' "$*"
}
EOF
cat "$tmp_dir/supports-ap-mode.sh" >> "$tmp_dir/helpers.sh"
cat "$tmp_dir/check-ap-mode.sh" >> "$tmp_dir/helpers.sh"

cat > "$tmp_dir/run-check.sh" <<'EOF'
#!/usr/bin/env bash
set -Eeuo pipefail
source "$ENRA_TEST_HELPERS"
check_ap_mode wlan0
EOF
chmod +x "$tmp_dir/run-check.sh"

export PATH="$tmp_dir/bin:$PATH"
export ENRA_TEST_MODE="$tmp_dir/mode"
export ENRA_TEST_CALLS="$tmp_dir/calls"
export ENRA_TEST_HELPERS="$tmp_dir/helpers.sh"

printf 'managed\n' > "$ENRA_TEST_MODE"
: > "$ENRA_TEST_CALLS"
output="$("$tmp_dir/run-check.sh" 2>&1)"
grep -q 'advertises AP support' <<< "$output"
grep -q 'hostapd performs the actual switch' <<< "$output"
if grep -Eq 'set type|Unexpected ip call' "$ENRA_TEST_CALLS"; then
    printf '[FAIL] AP capability check attempted to change the interface or IP link state.\n' >&2
    cat "$ENRA_TEST_CALLS" >&2
    exit 1
fi
printf '[PASS] AP capability check is non-invasive and delegates mode switching to hostapd.\n'

printf 'managed\n' > "$ENRA_TEST_MODE"
: > "$ENRA_TEST_CALLS"
set +e
ENRA_TEST_AP_SUPPORTED=no "$tmp_dir/run-check.sh" > "$tmp_dir/unsupported.out" 2>&1
status=$?
set -e
if (( status == 0 )) || ! grep -q 'does not advertise AP mode' "$tmp_dir/unsupported.out"; then
    printf '[FAIL] AP capability check did not reject an interface without advertised AP support.\n' >&2
    cat "$tmp_dir/unsupported.out" >&2
    exit 1
fi
if grep -Eq 'set type|Unexpected ip call' "$ENRA_TEST_CALLS"; then
    printf '[FAIL] Unsupported interface check unexpectedly changed interface state.\n' >&2
    exit 1
fi
printf '[PASS] Unsupported AP capability is reported without modifying the interface.\n'

printf 'managed\n' > "$ENRA_TEST_MODE"
: > "$ENRA_TEST_CALLS"
set +e
ENRA_TEST_CONNECTED=yes "$tmp_dir/run-check.sh" > "$tmp_dir/connected.out" 2>&1
status=$?
set -e
if (( status == 0 )) || ! grep -q 'currently connected to another Wi-Fi network' "$tmp_dir/connected.out"; then
    printf '[FAIL] AP capability check did not reject an associated Wi-Fi interface.\n' >&2
    cat "$tmp_dir/connected.out" >&2
    exit 1
fi
if grep -Eq 'set type|Unexpected ip call' "$ENRA_TEST_CALLS"; then
    printf '[FAIL] Associated interface check unexpectedly changed interface state.\n' >&2
    exit 1
fi
printf '[PASS] An interface connected to another network is rejected without changing its mode.\n'

printf 'ENRA AP capability checks passed.\n'
 "$tmp_dir/supports-ap-mode.sh"
grep -q '^check_ap_mode() {$' "$tmp_dir/check-ap-mode.sh"

cat > "$tmp_dir/bin/iw" <<'EOF'
#!/usr/bin/env bash
printf '%s\n' "$*" >> "$ENRA_TEST_CALLS"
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
    "phy phy0 info")
        if [[ "${ENRA_TEST_AP_SUPPORTED:-yes}" == "yes" ]]; then
            printf 'Supported interface modes:\n * IBSS\n * managed\n * AP\n'
        else
            printf 'Supported interface modes:\n * IBSS\n * managed\n'
        fi
        ;;
    *)
        printf 'Unexpected iw call: %s\n' "$*" >&2
        exit 2
        ;;
esac
EOF

cat > "$tmp_dir/bin/ip" <<'EOF'
#!/usr/bin/env bash
printf 'Unexpected ip call: %s\n' "$*" >> "$ENRA_TEST_CALLS"
exit 99
EOF

chmod +x "$tmp_dir/bin/iw" "$tmp_dir/bin/ip"

cat > "$tmp_dir/helpers.sh" <<'EOF'
die() {
    printf '[ERROR] %s\n' "$*" >&2
    exit 1
}
success() {
    printf '[PASS] %s\n' "$*"
}
log() {
    printf '[INFO] %s\n' "$*"
}
EOF
cat "$tmp_dir/supports-ap-mode.sh" >> "$tmp_dir/helpers.sh"
cat "$tmp_dir/check-ap-mode.sh" >> "$tmp_dir/helpers.sh"

cat > "$tmp_dir/run-check.sh" <<'EOF'
#!/usr/bin/env bash
set -Eeuo pipefail
source "$ENRA_TEST_HELPERS"
check_ap_mode wlan0
EOF
chmod +x "$tmp_dir/run-check.sh"

export PATH="$tmp_dir/bin:$PATH"
export ENRA_TEST_MODE="$tmp_dir/mode"
export ENRA_TEST_CALLS="$tmp_dir/calls"
export ENRA_TEST_HELPERS="$tmp_dir/helpers.sh"

printf 'managed\n' > "$ENRA_TEST_MODE"
: > "$ENRA_TEST_CALLS"
output="$("$tmp_dir/run-check.sh" 2>&1)"
grep -q 'advertises AP support' <<< "$output"
grep -q 'hostapd performs the actual switch' <<< "$output"
if grep -Eq 'set type|Unexpected ip call' "$ENRA_TEST_CALLS"; then
    printf '[FAIL] AP capability check attempted to change the interface or IP link state.\n' >&2
    cat "$ENRA_TEST_CALLS" >&2
    exit 1
fi
printf '[PASS] AP capability check is non-invasive and delegates mode switching to hostapd.\n'

printf 'managed\n' > "$ENRA_TEST_MODE"
: > "$ENRA_TEST_CALLS"
set +e
ENRA_TEST_AP_SUPPORTED=no "$tmp_dir/run-check.sh" > "$tmp_dir/unsupported.out" 2>&1
status=$?
set -e
if (( status == 0 )) || ! grep -q 'does not advertise AP mode' "$tmp_dir/unsupported.out"; then
    printf '[FAIL] AP capability check did not reject an interface without advertised AP support.\n' >&2
    cat "$tmp_dir/unsupported.out" >&2
    exit 1
fi
if grep -Eq 'set type|Unexpected ip call' "$ENRA_TEST_CALLS"; then
    printf '[FAIL] Unsupported interface check unexpectedly changed interface state.\n' >&2
    exit 1
fi
printf '[PASS] Unsupported AP capability is reported without modifying the interface.\n'

printf 'managed\n' > "$ENRA_TEST_MODE"
: > "$ENRA_TEST_CALLS"
set +e
ENRA_TEST_CONNECTED=yes "$tmp_dir/run-check.sh" > "$tmp_dir/connected.out" 2>&1
status=$?
set -e
if (( status == 0 )) || ! grep -q 'currently connected to another Wi-Fi network' "$tmp_dir/connected.out"; then
    printf '[FAIL] AP capability check did not reject an associated Wi-Fi interface.\n' >&2
    cat "$tmp_dir/connected.out" >&2
    exit 1
fi
if grep -Eq 'set type|Unexpected ip call' "$ENRA_TEST_CALLS"; then
    printf '[FAIL] Associated interface check unexpectedly changed interface state.\n' >&2
    exit 1
fi
printf '[PASS] An interface connected to another network is rejected without changing its mode.\n'

printf 'ENRA AP capability checks passed.\n'
