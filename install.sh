#!/usr/bin/env bash
# install.sh - install tracked dotfiles into $HOME.
#
# Modes:
#   (default)     Symlink tracked files into $HOME. Existing real files are
#                 first copied into this repo ("adopted") so nothing is lost.
#   --copy        Copy the repo's version into $HOME instead of linking.
#                 Existing targets are moved to a backup directory first.
#   --no-adopt    With symlink mode, back up existing targets instead of
#                 copying them into this repo.
#
# Idempotent - safe to re-run.
set -euo pipefail

ARCHAEOPTERYX_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
HOME_DIR="${HOME:?HOME is not set}"
MODE="link"
ADOPT=1
BACKUP_DIR="$HOME_DIR/.archaeopteryx-backup/$(date +%Y%m%d-%H%M%S)-$$"

usage() {
    cat <<'EOF'
Usage: ./install.sh [--copy] [--no-adopt]

  --copy       Copy repo files into $HOME (replace + back up existing targets).
  --no-adopt   In symlink mode, back up existing targets instead of adopting
               them into this repo.
  -h, --help   Show this help.
EOF
}

while [ $# -gt 0 ]; do
    case "$1" in
        --copy) MODE="copy" ;;
        --no-adopt) ADOPT=0 ;;
        -h|--help) usage; exit 0 ;;
        *) echo "install.sh: unknown option: $1" >&2; usage >&2; exit 2 ;;
    esac
    shift
done

say() { printf '\033[1;36m[archaeopteryx]\033[0m %s\n' "$*"; }

# The archaeopteryx repo lives under ~/Repositories; make sure the folder exists.
if [ ! -d "$HOME_DIR/Repositories" ]; then
    mkdir -p "$HOME_DIR/Repositories"
    say "MKDIR $HOME_DIR/Repositories"
fi

backup_target() {
    local target="$1"
    local rel="$2"
    local dest="$BACKUP_DIR/$rel"
    [ -e "$target" ] || [ -L "$target" ] || return 0
    mkdir -p "$(dirname "$dest")"
    mv "$target" "$dest"
    say "BACKUP $target -> $dest"
}

adopt_target() {
    local target="$1"
    local source="$2"
    say "ADOPT $target -> $source"
    mkdir -p "$(dirname "$source")"
    if [ -d "$target" ] && [ ! -L "$target" ]; then
        mkdir -p "$source"
        cp -a "$target/." "$source/"
    else
        cp -a "$target" "$source"
    fi
    rm -rf "$target"
}

same_content() {
    local source="$1"
    local target="$2"
    [ -L "$target" ] && return 1
    if [ -d "$source" ] && [ -d "$target" ]; then
        diff -rq "$source" "$target" >/dev/null 2>&1
    elif [ -f "$source" ] && [ -f "$target" ]; then
        cmp -s "$source" "$target"
    else
        return 1
    fi
}

# link <repo-rel> <home-rel>
link() {
    local rel="$1"
    local target="$HOME_DIR/$2"
    local source="$ARCHAEOPTERYX_DIR/$rel"
    local current

    mkdir -p "$(dirname "$target")"

    # Already a symlink: refresh it if it points elsewhere.
    if [ -L "$target" ]; then
        current="$(readlink -f "$target" 2>/dev/null || true)"
        if [ "$current" = "$(readlink -f "$source" 2>/dev/null || true)" ]; then
            say "OK    $target"
            return
        fi
        backup_target "$target" "$2"
    fi

    # Real file/dir on disk: adopt it or back it up, then replace it.
    if [ -e "$target" ]; then
        if [ "$ADOPT" = 1 ]; then
            adopt_target "$target" "$source"
        else
            backup_target "$target" "$2"
        fi
    fi

    ln -s "$source" "$target"
    say "LINK  $target"
}

# copy <repo-rel> <home-rel>
copy() {
    local rel="$1"
    local target="$HOME_DIR/$2"
    local source="$ARCHAEOPTERYX_DIR/$rel"

    if [ ! -e "$source" ] && [ ! -L "$source" ]; then
        say "MISSING $source" >&2
        return 1
    fi

    if same_content "$source" "$target"; then
        say "OK    $target"
        return
    fi

    backup_target "$target" "$2"
    mkdir -p "$(dirname "$target")"
    cp -a "$source" "$target"
    say "COPY  $target"
}

install_path() {
    if [ "$MODE" = "copy" ]; then
        copy "$@"
    else
        link "$@"
    fi
}

# ── shell ─────────────────────────────────────────
install_path .bashrc        .bashrc
install_path .bash_profile  .bash_profile

# ── Hyprland desktop ──────────────────────────────
install_path config/hypr      .config/hypr
install_path config/waybar    .config/waybar
install_path config/wlogout   .config/wlogout
install_path config/yazi      .config/yazi
install_path config/mako      .config/mako
install_path config/gtk-3.0/settings.ini .config/gtk-3.0/settings.ini
install_path config/gtk-4.0/settings.ini .config/gtk-4.0/settings.ini
install_path config/applications/xgps.desktop      .local/share/applications/xgps.desktop
install_path config/applications/xgpsspeed.desktop .local/share/applications/xgpsspeed.desktop

say "Done. Reload the desktop:"
say "  hyprctl reload"
