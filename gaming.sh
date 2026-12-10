#!/usr/bin/env bash
# gaming.sh - gaming tools: Steam, Lutris, Vice, and xpadneo-dkms.
#
# Safe to re-run. Enables the multilib repository (required for Steam's
# 32-bit libraries), then installs Steam, Lutris, and Vice from the official
# repos, plus xpadneo-dkms from the AUR for Bluetooth controller support.
# Edit the lists to taste before running.
set -euo pipefail

say()  { printf '\033[1;36m[gaming]\033[0m %s\n' "$*"; }
have() { command -v "$1" >/dev/null 2>&1; }

# ─────────────────────────────────────────────
# Gaming packages (pacman / official repos)
# ─────────────────────────────────────────────
PACKAGES=(
    steam      # Valve Steam client (requires multilib)
    lutris     # Open-source game manager
    vice       # Versatile Commodore emulator
)

# Gaming packages (AUR - requires paru)
AUR_PACKAGES=(
    xpadneo-dkms  # DKMS driver for Bluetooth Xbox One/Series controllers
)

# ─────────────────────────────────────────────
# 1. Enable multilib (required by Steam)
# ─────────────────────────────────────────────
if ! have pacman; then
    echo "pacman not found; this script is for Arch Linux." >&2
    exit 1
fi

if ! grep -q '^\[multilib\]' /etc/pacman.conf 2>/dev/null; then
    say "multilib is not enabled in /etc/pacman.conf; Steam will not work."
    say "Add these lines to /etc/pacman.conf, then re-run:"
    say "  [multilib]"
    say "  Include = /etc/pacman.d/mirrorlist"
    exit 1
fi

if ! grep -q '^Include = /etc/pacman.d/mirrorlist' /etc/pacman.conf 2>/dev/null; then
    say "multilib section exists but mirrorlist Include is missing."
    say "Add 'Include = /etc/pacman.d/mirrorlist' under [multilib], then re-run."
    exit 1
fi

say "multilib is enabled."

# ─────────────────────────────────────────────
# 2. Sync package databases (pick up multilib)
# ─────────────────────────────────────────────
say "Syncing package databases"
sudo pacman -Sy --noconfirm

# ─────────────────────────────────────────────
# 3. Install official-repo packages
# ─────────────────────────────────────────────
say "Installing gaming packages (${#PACKAGES[@]})"
sudo pacman -S --needed --noconfirm "${PACKAGES[@]}"

# ─────────────────────────────────────────────
# 4. Install AUR packages
# ─────────────────────────────────────────────
if [ ${#AUR_PACKAGES[@]} -gt 0 ]; then
    if have paru; then
        say "Installing AUR gaming packages: ${AUR_PACKAGES[*]}"
        paru -S --needed --noconfirm "${AUR_PACKAGES[@]}"
    else
        say "paru not found; skipping AUR packages: ${AUR_PACKAGES[*]}" >&2
        say "Install paru first, then re-run this script."
    fi
fi

# ─────────────────────────────────────────────
# 5. Done
# ─────────────────────────────────────────────
say "Gaming setup complete."
say "  - Launch Steam from your app menu (first run downloads the client)."
say "  - Launch Lutris to manage games from GOG, Epic, etc."
say "  - Launch Vice for Commodore 64/128 emulation."
say "  - xpadneo-dkms enables Xbox One/Series controllers over Bluetooth."
say ""
say "Note: You may need to add your user to the 'input' group for controller"
say "      access (setup.sh does this during the base install)."
