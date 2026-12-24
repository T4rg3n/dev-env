#!/bin/bash
#
# GNOME 51 removed fingerprint from the boot login screen on purpose.
# Fingerprint still works for unlock / after sleep. Do not force it back
# into the login PAM stack: a fingerprint-only login leaves the keyring
# locked and apps keep asking for the password.
#
# Upstream note (gdm 51.0 NEWS):
#   "we've changed the behavior of the fingerprint sensor to only
#    function during re-authentication. The user can no longer log into
#    their system with a fingerprint sensor alone."
#
# This script removes the older fingerprint-before-gdm workaround if it
# is still installed, and turns off GDM debug if we left it on.

set -e

UNIT_NAME="fingerprint-before-gdm.service"
SCRIPT_PATH="/usr/local/sbin/fingerprint-before-gdm.sh"

if systemctl list-unit-files "$UNIT_NAME" &>/dev/null; then
    sudo systemctl disable --now "$UNIT_NAME" 2>/dev/null || true
fi
sudo rm -f "/etc/systemd/system/$UNIT_NAME" "$SCRIPT_PATH"
sudo systemctl daemon-reload

if [ -f /etc/gdm/custom.conf ] && grep -q '^Enable=true' /etc/gdm/custom.conf; then
    sudo sed -i 's/^Enable=true/#Enable=true/' /etc/gdm/custom.conf
    echo "Disabled GDM debug logging in /etc/gdm/custom.conf"
fi

echo "GNOME 51: fingerprint is unlock-only. Boot login stays password-only."
echo "No further action needed for the lock screen / after-sleep case."
