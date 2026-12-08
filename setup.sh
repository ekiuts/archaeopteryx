#!/usr/bin/env bash
# setup.sh - one-command bootstrap for a FRESH ARCH LINUX install.
#
# Idempotent: safe to re-run. Clone the repo, cd into it, then run ./setup.sh.
# It installs packages, installs dotfiles (via install.sh), enables services,
# configures system files (snapper/zram), sets up git/SSH identity, and asks
# whether to run the optional post-install.
#
# Git identity (name/email/signing key) is not stored in this repo. If an
# `arch_install/` USB key backup (or a `secrets/` bundle built with
# `build-usb.sh --with-secrets`) is present, identity is read from its
# `.gitconfig` and SSH/commit-signing are set up. Without it, those steps are
# skipped (a plain desktop install). See section 8.
set -euo pipefail

ARCHAEOPTERYX_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# ─────────────────────────────────────────────
# OPTIONS
# ─────────────────────────────────────────────
COPY_ARCHAEOPTERYX=0
POST_INSTALL_ACTION="${ARCHAEOPTERYX_POST_INSTALL:-ask}"
POST_INSTALL_ONLY=0

usage() {
    cat <<'EOF'
Usage: ./setup.sh [options]

  --copy-archaeopteryx Copy repo files into $HOME (replace + back up existing
                       files) instead of symlinking them.
  --run-post-install   Run post-install.sh without asking.
  --skip-post-install  Skip post-install.sh without asking.
  --post-install-only  Only run post-install.sh (skip the base setup).
  -h, --help           Show this help.

Without a post-install option, setup.sh asks after the base install.
EOF
}

while [ $# -gt 0 ]; do
    case "$1" in
        --copy-archaeopteryx) COPY_ARCHAEOPTERYX=1 ;;
        --run-post-install) POST_INSTALL_ACTION="run" ;;
        --skip-post-install) POST_INSTALL_ACTION="skip" ;;
        --post-install-only) POST_INSTALL_ONLY=1 ;;
        -h|--help) usage; exit 0 ;;
        *) echo "setup.sh: unknown option: $1" >&2; usage >&2; exit 2 ;;
    esac
    shift
done

case "$POST_INSTALL_ACTION" in
    ask|run|skip) ;;
    *) echo "setup.sh: invalid ARCHAEOPTERYX_POST_INSTALL value: $POST_INSTALL_ACTION" >&2; exit 2 ;;
esac

if [ "$POST_INSTALL_ONLY" = 1 ]; then
    exec "$ARCHAEOPTERYX_DIR/post-install.sh"
fi

# ─────────────────────────────────────────────
# CONFIG
# ─────────────────────────────────────────────
# Git identity (name/email/signing key) is NOT hardcoded here; it is read from
# an optional key backup's .gitconfig (see section 8).
SSH_KEY_TYPE="ed25519"

# Minimal packages for a bootable Arch + Hyprland desktop.
# Non-essential apps/tools live in ./post-install.sh.
PACKAGES=(
    amd-ucode base base-devel
    btrfs-progs efibootmgr grub grub-btrfs linux linux-firmware-amdgpu
    mkinitcpio snapper sudo zram-generator

    # Login manager + Hyprland desktop shell
    ly hyprland hypridle hyprlock hyprpicker hyprpolkitagent
    hyprpwcenter hyprshot hyprshutdown hyprsunset hyprlauncher hyprlang
    waybar mako wl-clipboard cliphist brightnessctl

    # Terminal + basic file manager + browser (desktop is usable out of the box)
    kitty thunar thunar-archive-plugin gvfs tumbler ffmpegthumbnailer udiskie lynx

    # Audio (PipeWire)
    pipewire pipewire-alsa pipewire-jack pipewire-pulse wireplumber
    gst-plugin-pipewire libpulse

    # Networking / bluetooth
    networkmanager network-manager-applet iwd wpa_supplicant bluez bluez-utils openssh

    # Firewall
    ufw

    # Portals / auth / keyring
    xdg-desktop-portal-hyprland xdg-desktop-portal-gnome xdg-user-dirs
    gnome-keyring gnupg

    # Fonts / theme (matches config)
    noto-fonts ttf-fira-sans ttf-jetbrains-mono-nerd woff2-font-awesome
    papirus-icon-theme qt5-wayland qt6-wayland

    # Small basics used by config/scripts/bootstrap
    git micro pacman-contrib
)

# AUR packages needed by the desktop shell.
AUR_ONLY_PACKAGES=(wlogout)

# System services to enable (and start). Snapper/grub-btrfs are enabled after
# their configs are created in section 6.
SERVICES=(
    bluetooth NetworkManager systemd-timesyncd
)

# User services.
USER_SERVICES=(
    pipewire.socket pipewire-pulse.socket wireplumber xdg-user-dirs
    gnome-keyring-daemon.socket p11-kit-server.socket
)

say()  { printf '\033[1;36m[setup]\033[0m %s\n' "$*"; }
have() { command -v "$1" >/dev/null 2>&1; }

# ─────────────────────────────────────────────
# 1. Base tooling + AUR helper (paru)
# ─────────────────────────────────────────────
say "Installing base-devel + git"
sudo pacman -S --needed --noconfirm base-devel git

if ! have paru; then
    say "Building paru (AUR helper)"
    PARU_BUILD_DIR="$(mktemp -d "${TMPDIR:-/tmp}/paru-build.XXXXXXXX")"
    trap 'rm -rf "$PARU_BUILD_DIR"' EXIT
    git clone https://aur.archlinux.org/paru.git "$PARU_BUILD_DIR"
    (cd "$PARU_BUILD_DIR" && makepkg -si --noconfirm)
    rm -rf "$PARU_BUILD_DIR"
    trap - EXIT
fi

# ─────────────────────────────────────────────
# 2. Packages
# ─────────────────────────────────────────────
say "Installing repo packages (${#PACKAGES[@]})"
sudo pacman -S --needed --noconfirm "${PACKAGES[@]}"

# Install AUR-only packages via paru (official repos handled by pacman above).
if [ ${#AUR_ONLY_PACKAGES[@]} -gt 0 ]; then
    say "Installing AUR packages: ${AUR_ONLY_PACKAGES[*]}"
    paru -S --needed --noconfirm "${AUR_ONLY_PACKAGES[@]}"
fi

# ─────────────────────────────────────────────
# 3. Dotfiles (symlink or copy configs into $HOME)
# ─────────────────────────────────────────────
INSTALL_ARGS=()
if [ "$COPY_ARCHAEOPTERYX" = 1 ]; then
    INSTALL_ARGS+=(--copy --no-adopt)
fi
"$ARCHAEOPTERYX_DIR/install.sh" "${INSTALL_ARGS[@]}"

# In the USB bundle flow the repo is extracted to a temp dir that is deleted on
# exit, so persist a copy under ~/Repositories/archaeopteryx for later re-runs/edits.
# A git-cloned checkout (or an existing copy) is left untouched.
if [ -n "${ARCHAEOPTERYX_BUNDLE:-}" ]; then
    REPO_HOME="$HOME/Repositories/archaeopteryx"
    if [ ! -d "$REPO_HOME" ]; then
        say "Copying repo to $REPO_HOME"
        mkdir -p "$HOME/Repositories"
        cp -a "$ARCHAEOPTERYX_DIR" "$REPO_HOME"
    fi
fi

# ─────────────────────────────────────────────
# 4. Services
# ─────────────────────────────────────────────
for s in "${SERVICES[@]}"; do
    sudo systemctl enable --now "$s" 2>/dev/null || true
done
systemctl --user enable --now "${USER_SERVICES[@]}" 2>/dev/null || true

# Firewall: enabling ufw.service alone does not turn the firewall on, so set
# defaults and enable it explicitly. SSH is allowed so a remote setup survives.
if have ufw; then
    say "Configuring ufw (deny incoming, allow outgoing + SSH)"
    sudo ufw default deny incoming
    sudo ufw default allow outgoing
    sudo ufw allow ssh
    sudo ufw --force enable
    # On Arch, `ufw enable` only sets ENABLED=yes; the unit must be enabled
    # separately or the rules will not be restored at boot.
    sudo systemctl enable --now ufw.service
else
    say "Warning: ufw is not installed; firewall not configured." >&2
fi

# Display manager: run ly on tty1 and disable getty on the same tty (Arch wiki).
sudo systemctl disable getty@tty1.service 2>/dev/null || true
if ! sudo systemctl enable ly@tty1.service 2>/dev/null; then
    say "Warning: could not enable ly@tty1.service (is ly installed?)"
fi

# ─────────────────────────────────────────────
# 5. Groups (wheel for sudo; input for /dev/input joystick access)
# ─────────────────────────────────────────────
sudo usermod -aG wheel "$USER"
sudo usermod -aG input "$USER"
say "Note: group changes apply on the next login."

# ─────────────────────────────────────────────
# 6. System files (ly login manager, snapper, zram)
# ─────────────────────────────────────────────
sudo install -Dm644 "$ARCHAEOPTERYX_DIR/system/ly/config.ini" /etc/ly/config.ini
sudo install -Dm644 "$ARCHAEOPTERYX_DIR/system/systemd/zram-generator.conf" /etc/systemd/zram-generator.conf
sudo install -Dm644 "$ARCHAEOPTERYX_DIR/system/systemd/grub-btrfsd.service.d/override.conf" \
    /etc/systemd/system/grub-btrfsd.service.d/override.conf

# Snapper configs for btrfs (skip hooks/timers if root isn't btrfs).
SNAPPER_ROOT_OK=0
if command -v snapper >/dev/null 2>&1; then
    sudo snapper -c root create-config / 2>/dev/null || true
    sudo snapper -c home create-config /home 2>/dev/null || true
    if sudo snapper -c root list >/dev/null 2>&1; then
        SNAPPER_ROOT_OK=1
    fi
fi

sudo systemctl daemon-reload

if [ "$SNAPPER_ROOT_OK" = 1 ]; then
    sudo install -Dm644 "$ARCHAEOPTERYX_DIR"/system/pacman.d/hooks/*.hook /etc/pacman.d/hooks/
    sudo systemctl enable --now snapper-cleanup.timer snapper-timeline.timer 2>/dev/null || true
    sudo systemctl enable --now grub-btrfsd 2>/dev/null || true
else
    say "Warning: root snapper config unavailable; skipping snapshot hooks, snapper timers, and grub-btrfsd." >&2
fi

# ─────────────────────────────────────────────
# 7. GTK theme / icons
# ─────────────────────────────────────────────
gsettings set org.gnome.desktop.interface gtk-theme Adwaita 2>/dev/null || true
gsettings set org.gnome.desktop.interface icon-theme Papirus-Dark 2>/dev/null || true
gsettings set org.gnome.desktop.interface color-scheme prefer-dark 2>/dev/null || true

# Restore GPG material from a .gnupg backup. Exporting secret keys would
# require unlocking them, so import the public keyring/ownertrust and copy the
# private-key files directly. Everything is staged in a writable temp homedir
# first because USB filesystems often lack POSIX permissions.
restore_gnupg() {
    local src="$1/.gnupg"
    local target="$HOME/.gnupg"
    local tmp

    [ -d "$src" ] || return 0
    if ! have gpg; then
        say "gpg is not installed; cannot restore GPG keys." >&2
        return 1
    fi

    say "Restoring GPG keys..."
    if ! tmp="$(mktemp -d "${TMPDIR:-/tmp}/gnupg-restore.XXXXXXXX")"; then
        say "Could not create a temporary directory for GPG restore." >&2
        return 1
    fi
    # Skip agent sockets/locks if the backup was taken from a live ~/.gnupg.
    if ! ( cd "$src" && tar --exclude='S.*' --exclude='*.lock' -cf - . ) \
            | ( cd "$tmp" && tar -xf - ); then
        say "Could not copy GPG backup from $src" >&2
        rm -rf "$tmp"
        return 1
    fi
    find "$tmp" -type d -exec chmod 700 {} +
    find "$tmp" -type f -exec chmod 600 {} +

    mkdir -p "$target/private-keys-v1.d"
    chmod 700 "$target" "$target/private-keys-v1.d"

    # Public keys + ownertrust (no passphrase needed).
    if GNUPGHOME="$tmp" gpg --batch --yes --export --armor \
            > "$tmp/public.asc" 2>/dev/null && [ -s "$tmp/public.asc" ]; then
        GNUPGHOME="$target" gpg --batch --import "$tmp/public.asc" >/dev/null 2>&1 || true
    fi
    if GNUPGHOME="$tmp" gpg --batch --export-ownertrust \
            > "$tmp/ownertrust.txt" 2>/dev/null && [ -s "$tmp/ownertrust.txt" ]; then
        GNUPGHOME="$target" gpg --batch --import-ownertrust "$tmp/ownertrust.txt" >/dev/null 2>&1 || true
    fi

    # Secret keys are keygrip-addressable files; copy them straight in.
    if [ -d "$tmp/private-keys-v1.d" ]; then
        cp -f "$tmp"/private-keys-v1.d/*.key "$target/private-keys-v1.d/" 2>/dev/null || true
        chmod 600 "$target"/private-keys-v1.d/*.key 2>/dev/null || true
    fi

    # Make any running agent re-read the restored key material.
    GNUPGHOME="$tmp" gpgconf --kill gpg-agent >/dev/null 2>&1 || true
    GNUPGHOME="$target" gpgconf --kill gpg-agent >/dev/null 2>&1 || true

    if GNUPGHOME="$target" gpg --list-secret-keys --with-colons 2>/dev/null | grep -q '^sec'; then
        say "GPG secret keys restored"
        if [ -n "$GPG_KEY_ID" ]; then
            say "Set trust with: gpg --edit-key $GPG_KEY_ID  (then: trust -> 5 -> save)"
        fi
        rm -rf "$tmp"
    else
        say "No GPG secret keys found after restore" >&2
        rm -rf "$tmp"
        return 1
    fi
}

# ─────────────────────────────────────────────
# 8. Key restore (optional): look for arch_install on a mounted USB and import keys
# ─────────────────────────────────────────────
USB_ROOT=""
USB_SEARCH_BASES=()
# The USB bundle exports its own directory so an arch_install folder next to
# the executable is found even if the USB is mounted somewhere unusual.
if [ -n "${ARCHAEOPTERYX_USB_ROOT:-}" ]; then
    USB_SEARCH_BASES+=("$ARCHAEOPTERYX_USB_ROOT")
fi
USB_SEARCH_BASES+=(/run/media "$HOME" /media /mnt)
for base in "${USB_SEARCH_BASES[@]}"; do
    if [ -d "$base" ]; then
        while IFS= read -r -d '' dir; do
            if [ -d "$dir/arch_install" ]; then
                USB_ROOT="$dir/arch_install"
                break 2
            fi
        done < <(find "$base" -maxdepth 3 -type d -name 'arch_install' -print0 2>/dev/null)
    fi
done

# A bundle built with --with-secrets has secrets/ in the extracted repo.
if [ -z "$USB_ROOT" ] && [ -d "$ARCHAEOPTERYX_DIR/secrets" ]; then
    USB_ROOT="$ARCHAEOPTERYX_DIR/secrets"
    say "Using GPG/SSH keys bundled with this installer."
fi

HAVE_KEYS=0
if [ -n "$USB_ROOT" ]; then
    HAVE_KEYS=1
    say "Found key backup at: $USB_ROOT"

    # Derive git identity from the backup's .gitconfig (required for the
    # key-backup flow). This keeps personal identity out of the repo; it
    # travels on the USB instead.
    if [ ! -f "$USB_ROOT/.gitconfig" ]; then
        say "Missing $USB_ROOT/.gitconfig (required for git identity)." >&2
        exit 1
    fi
    GIT_NAME="$(git config --file "$USB_ROOT/.gitconfig" --get user.name || true)"
    GIT_EMAIL="$(git config --file "$USB_ROOT/.gitconfig" --get user.email || true)"
    GPG_KEY_ID="$(git config --file "$USB_ROOT/.gitconfig" --get user.signingkey || true)"
    if [ -z "$GIT_NAME" ] || [ -z "$GIT_EMAIL" ]; then
        say "user.name / user.email missing from $USB_ROOT/.gitconfig." >&2
        exit 1
    fi

    # Restore GPG keys
    if [ -d "$USB_ROOT/.gnupg" ]; then
        restore_gnupg "$USB_ROOT" || true
    fi

    # Restore SSH keys
    if [ -d "$USB_ROOT/.ssh" ]; then
        say "Copying SSH keys..."
        mkdir -p "$HOME/.ssh"
        chmod 700 "$HOME/.ssh"
        for keyfile in "$USB_ROOT"/.ssh/*; do
            [ -e "$keyfile" ] || continue
            cp "$keyfile" "$HOME/.ssh/$(basename "$keyfile")"
        done
        chmod 600 "$HOME/.ssh"/* 2>/dev/null || true
        chmod 644 "$HOME"/.ssh/*.pub 2>/dev/null || true
        [ -f "$HOME/.ssh/config" ] && chmod 600 "$HOME/.ssh/config"
        [ -f "$HOME/.ssh/known_hosts" ] && chmod 644 "$HOME/.ssh/known_hosts"
        say "SSH keys restored."
    fi

    # Restore git config (identity, signing, aliases, ...). Never write
    # through the symlink that install.sh may have created.
    if [ -f "$USB_ROOT/.gitconfig" ]; then
        say "Copying .gitconfig..."
        [ -L "$HOME/.gitconfig" ] && rm -f "$HOME/.gitconfig"
        cp "$USB_ROOT/.gitconfig" "$HOME/.gitconfig"
        chmod 600 "$HOME/.gitconfig"
        say ".gitconfig restored."
    fi
else
    say "No key backup found - skipping git identity, SSH, and commit-signing setup."
    say "Configure them manually later, or re-run with an arch_install/ USB."
fi

# ─────────────────────────────────────────────
# 9. Git identity + commit signing (only when a key backup was found)
# ─────────────────────────────────────────────
if [ "$HAVE_KEYS" = 1 ]; then
    git config --global user.name "$GIT_NAME"
    git config --global user.email "$GIT_EMAIL"
    git config --global init.defaultBranch main

    if [ -n "$GPG_KEY_ID" ] && have gpg && gpg --list-secret-keys "$GPG_KEY_ID" >/dev/null 2>&1; then
        git config --global user.signingkey "$GPG_KEY_ID"
        git config --global commit.gpgSign true
        say "GPG secret key $GPG_KEY_ID present"
    else
        git config --global commit.gpgSign false
        if [ -z "$GPG_KEY_ID" ]; then
            say "No user.signingkey set in .gitconfig; commit signing is disabled." >&2
        elif have gpg; then
            say "GPG key $GPG_KEY_ID not present. Import it, e.g.:"
            say "  gpg --import <backup-of-secret-key>   # then re-run this script"
            say "Commit signing is disabled until the key is available."
        else
            say "gpg not installed - install gnupg to sign commits; commit signing is disabled." >&2
        fi
    fi
fi

# ─────────────────────────────────────────────
# 10. SSH key (generate if missing; only when a key backup was found)
# ─────────────────────────────────────────────
if [ "$HAVE_KEYS" = 1 ]; then
    SSH_KEY="$HOME/.ssh/id_${SSH_KEY_TYPE}"
    # Skip generation if any private key already exists (e.g. restored from USB)
    if [ ! -f "$SSH_KEY" ] && [ -z "$(find "$HOME/.ssh" -maxdepth 1 -type f ! -name '*.pub' ! -name 'config' ! -name 'known_hosts' 2>/dev/null)" ] && have ssh-keygen; then
        mkdir -p "$HOME/.ssh"
        chmod 700 "$HOME/.ssh"
        ssh-keygen -t "$SSH_KEY_TYPE" -C "$GIT_EMAIL" -f "$SSH_KEY" -N ""
    fi
    if [ -f "$SSH_KEY" ]; then
        say "SSH key ready; add the pubkey to GitHub:"
        cat "$SSH_KEY.pub" 2>/dev/null || true
    fi
fi

# ─────────────────────────────────────────────
# 11. Optional post-install
# ─────────────────────────────────────────────
RUN_POST_INSTALL=0
case "$POST_INSTALL_ACTION" in
    run)
        RUN_POST_INSTALL=1
        ;;
    skip)
        say "Skipping optional post-install."
        ;;
    ask)
        if [ -t 0 ]; then
            printf '\033[1;36m[setup]\033[0m Run the optional post-install now? [y/N] '
            read -r reply || reply=""
            case "$reply" in
                [yY]|[yY][eE][sS]) RUN_POST_INSTALL=1 ;;
                *) say "Skipping optional post-install." ;;
            esac
        else
            say "Non-interactive session: skipping optional post-install."
            say "Use --run-post-install to include it next time."
        fi
        ;;
esac

if [ "$RUN_POST_INSTALL" = 1 ]; then
    say "Running optional post-install..."
    if ! "$ARCHAEOPTERYX_DIR/post-install.sh"; then
        say "post-install failed (the basic setup is still complete)." >&2
    fi
fi

# ─────────────────────────────────────────────
# 12. Verification summary
# ─────────────────────────────────────────────
say "Done. Verifying:"
git config --global --list | grep -E "user\.(name|email)|user\.signingkey|commit\.gpgSign|init\.defaultBranch" || true
ls -l "$HOME/.config" 2>/dev/null | grep '^l' || true
say "Reboot, then log in at the ly prompt and choose the Hyprland session."
if [ "$RUN_POST_INSTALL" = 0 ]; then
    if [ -n "${ARCHAEOPTERYX_BUNDLE:-}" ]; then
        say "Optional extras can be installed later by re-running the USB installer with --post-install-only."
    else
        say "Optional extras can be installed later with: ./setup.sh --post-install-only"
    fi
fi
