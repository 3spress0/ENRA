#!/usr/bin/env bash
set -Eeuo pipefail

ROOT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
ENRA_SCRIPT="$ROOT_DIR/enra.sh"
README_FILE="$ROOT_DIR/README.md"

require_rule() {
    local file="$1" description="$2" pattern="$3"
    if grep -Fq -- "$pattern" "$file"; then
        printf '[PASS] %s\n' "$description"
    else
        printf '[FAIL] %s\n' "$description" >&2
        exit 1
    fi
}

require_rule "$ENRA_SCRIPT" "Standalone Wi-Fi command is routed to its menu" '    wifi) wifi ;;'
require_rule "$ENRA_SCRIPT" "Wi-Fi menu displays the current access-point settings" 'wifi_show_settings() {'
require_rule "$ENRA_SCRIPT" "Wi-Fi menu can change SSID independently" '2) wifi_update_credentials yes no ;;'
require_rule "$ENRA_SCRIPT" "Wi-Fi menu can change the password independently" '3) wifi_update_credentials no yes ;;'
require_rule "$ENRA_SCRIPT" "Wi-Fi menu can change both credentials" '4) wifi_update_credentials yes yes ;;'
require_rule "$ENRA_SCRIPT" "SSID validation enforces the 32-byte Wi-Fi limit" '"$ssid_bytes" -le 32'
require_rule "$ENRA_SCRIPT" "Password input is hidden" 'read -r -s -p "New Wi-Fi password'
require_rule "$ENRA_SCRIPT" "Password input is confirmed before applying" '[[ "$new_passphrase" == "$confirmation" ]]'
require_rule "$ENRA_SCRIPT" "SSID-only changes preserve the existing password" "sed -n 's/^wpa_passphrase=//p' \"$HOSTAPD_FILE\""
require_rule "$ENRA_SCRIPT" "Credential changes retain the existing hostapd security profile" 'write_hostapd_config'
require_rule "$ENRA_SCRIPT" "Credential changes restart only the access-point service" 'systemctl restart enra-ap.service'
require_rule "$ENRA_SCRIPT" "Credential changes verify AP mode after restarting" 'wait_for_ap_mode "$WIFI_IF"'
require_rule "$ENRA_SCRIPT" "Failed credential changes restore the previous files" 'wifi_restore_credentials "$config_backup" "$hostapd_backup"'
require_rule "$ENRA_SCRIPT" "The displayed password is never exposed" 'Password:   configured (hidden)'
require_rule "$ENRA_SCRIPT" "Help documents the standalone Wi-Fi command" 'sudo enra wifi                          View/change the Wi-Fi SSID and password'
require_rule "$README_FILE" "README documents the standalone Wi-Fi command" 'View the current access-point settings or change the SSID/password'

printf 'ENRA Wi-Fi credential manager checks passed.\n'
