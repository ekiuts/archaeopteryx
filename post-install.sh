#!/usr/bin/env bash
# post-install.sh - optional apps/tools for this dotfiles setup.
#
# Run after setup.sh on a working minimal desktop. Safe to re-run.
# Edit the lists to taste before running.
set -euo pipefail

say()  { printf '\033[1;36m[post-install]\033[0m %s\n' "$*"; }
have() { command -v "$1" >/dev/null 2>&1; }

# ─────────────────────────────────────────────
# Optional repo packages (pacman)
# ─────────────────────────────────────────────
PACKAGES=(
    # Daily apps / editors
    mpv zathura zathura-pdf-mupdf feh zed yazi

    # Wayland/desktop extras
    pavucontrol blueman seahorse nwg-displays

    # CLI / shell quality-of-life
    man-db bat btop eza fd fzf ripgrep git-delta htop

    # Dev tools / DKMS builds
    ccache just uv linux-headers

    # Archiving / utilities
    wget zip unzip

    # Virtualization / emulation (optional)
    libisoburn mtools vice

    # Hardware diagnostics (AMD/VAAPI/VDPAU)
    libva-utils vdpauinfo libvdpau-va-gl vulkan-radeon

    # Printing (enable cups services after install if you need them)
    cups cups-pk-helper system-config-printer
)

# Optional AUR packages
AUR_PACKAGES=(
    # xpadneo-dkms: DKMS driver for Bluetooth Xbox One/Series controllers.
    # Useful for Steam/controller use over Bluetooth.
    xpadneo-dkms zen-browser
)

if ! have pacman; then
    echo "pacman not found; this script is for Arch Linux." >&2
    exit 1
fi

say "Installing optional packages (${#PACKAGES[@]})"
sudo pacman -S --needed --noconfirm "${PACKAGES[@]}"

if [ ${#AUR_PACKAGES[@]} -gt 0 ]; then
    if have paru; then
        say "Installing optional AUR packages: ${AUR_PACKAGES[*]}"
        paru -S --needed --noconfirm "${AUR_PACKAGES[@]}"
    else
        say "paru not found; skipping AUR packages: ${AUR_PACKAGES[*]}" >&2
    fi
fi

# Optional services (only when the package/service exists).
if pacman -Q cups >/dev/null 2>&1; then
    say "Enabling printing services"
    sudo systemctl enable --now cups cups.path 2>/dev/null || true
fi

say "Optional post-install complete."
say "Notes:"
say "  - Default browser is Librewolf (W-B). Install another browser if you prefer."
say "  - Steam/lutris/rustup were intentionally left out; install separately if needed."
