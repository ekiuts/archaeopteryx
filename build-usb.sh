#!/usr/bin/env bash
# build-usb.sh - build a self-extracting USB installer from this repo.
#
# The resulting executable contains the repo's working tree (tracked files plus
# untracked, non-ignored files). Copy it to a USB stick and run it on a fresh
# Arch install. It extracts to a temporary directory, copies the repo's version
# of the dotfiles into $HOME (backing up anything it replaces), installs the
# base system, and then asks whether to run the optional post-install.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
OUT="$ROOT/dist/archaeopteryx-usb.run"
WITH_SECRETS=0

usage() {
    cat <<'EOF'
Usage: ./build-usb.sh [options]

  --with-secrets     Include ./secrets (GPG/SSH keys) in the executable.
                     Only do this for a trusted, encrypted USB stick.
  --output PATH      Write the executable to PATH instead of
                     ./dist/archaeopteryx-usb.run.
  -h, --help         Show this help.
EOF
}

while [ $# -gt 0 ]; do
    case "$1" in
        --with-secrets) WITH_SECRETS=1 ;;
        --output)
            [ $# -ge 2 ] || { echo "build-usb.sh: --output needs a path" >&2; exit 2; }
            OUT="$2"
            shift
            ;;
        -h|--help) usage; exit 0 ;;
        *) echo "build-usb.sh: unknown option: $1" >&2; usage >&2; exit 2 ;;
    esac
    shift
done

for f in setup.sh install.sh post-install.sh config system .bashrc .bash_profile; do
    if [ ! -e "$ROOT/$f" ]; then
        echo "build-usb.sh: missing required repo path: $f" >&2
        exit 1
    fi
done

TMP="$(mktemp -d "${TMPDIR:-/tmp}/archaeopteryx-usb-build.XXXXXXXX")"
trap 'rm -rf "$TMP"' EXIT

LIST="$TMP/files"
PAYLOAD="$TMP/payload.tar.gz"
HEADER="$TMP/header.sh"
FINAL="$TMP/installer.run"

# Include the working-tree version of tracked files, plus untracked files that
# are not ignored. Exclude dist/ so an older build is never embedded.
git -C "$ROOT" ls-files -z -co --exclude-standard -- . ':(exclude)dist' > "$LIST"

if [ "$WITH_SECRETS" = 1 ]; then
    if [ -d "$ROOT/secrets" ]; then
        ( cd "$ROOT" && find secrets \( -type f -o -type l \) -print0 ) >> "$LIST"
        echo "WARNING: embedding secrets/ (private keys) in the executable." >&2
    else
        echo "WARNING: --with-secrets given but ./secrets does not exist." >&2
    fi
fi

tar --null -czf "$PAYLOAD" -C "$ROOT" -T "$LIST"

cat > "$HEADER" <<'HEADER_EOF'
#!/usr/bin/env bash
# Self-extracting Arch Linux archaeopteryx installer.
#
# Run this on a booted Arch Linux system as your normal user. It uses sudo for
# system packages and files. It is a system bootstrap, not a bootable Arch ISO.
set -euo pipefail

SELF="$(readlink -f "$0" 2>/dev/null || printf '%s' "$0")"

case "${1:-}" in
    -h|--help)
        cat <<'USAGE'
Usage: ./archaeopteryx-usb.run [setup.sh options]

Extracts this self-contained archaeopteryx bundle, then runs setup.sh with
--copy-archaeopteryx. Repo files are copied into $HOME; anything replaced is moved
to ~/.archaeopteryx-backup/<timestamp>-<pid>/.

Pass-through options:
  --run-post-install    install optional packages without asking
  --skip-post-install   skip optional packages without asking
  --post-install-only   only run the optional post-install
  -h, --help            show this help

Key restore:
  Put your existing secrets folder on the USB as "arch_install/" (containing
  .gitconfig, .ssh/, and .gnupg/) next to this executable. It is imported
  automatically. The .gitconfig is required (git identity comes from it).
USAGE
        exit 0
        ;;
esac

if [ "$(id -u)" -eq 0 ]; then
    echo "Run this as your normal user; it will call sudo when needed." >&2
    exit 1
fi

if ! command -v pacman >/dev/null 2>&1; then
    echo "pacman not found. Run this on a booted Arch Linux system." >&2
    exit 1
fi

PAYLOAD_LINE="$(LC_ALL=C awk '/^__ARCHAEOPTERYX_PAYLOAD_BELOW__$/ { print NR + 1; exit }' "$SELF")"
if [ -z "$PAYLOAD_LINE" ]; then
    echo "Could not find the embedded payload in $SELF." >&2
    exit 1
fi

TMP_DIR="$(mktemp -d "${TMPDIR:-/tmp}/archaeopteryx-usb.XXXXXXXX")"
cleanup() { rm -rf "$TMP_DIR"; }
trap cleanup EXIT

echo "[usb] Extracting bundle to $TMP_DIR"
tail -n +"$PAYLOAD_LINE" "$SELF" | tar -xz -C "$TMP_DIR"

export ARCHAEOPTERYX_USB_ROOT="${ARCHAEOPTERYX_USB_ROOT:-$(cd "$(dirname "$SELF")" && pwd)}"
export ARCHAEOPTERYX_BUNDLE=1

echo "[usb] Starting setup (copy mode; existing dotfiles are backed up)"
cd "$TMP_DIR"
bash ./setup.sh --copy-archaeopteryx "$@"

exit 0
__ARCHAEOPTERYX_PAYLOAD_BELOW__
HEADER_EOF

cat "$HEADER" "$PAYLOAD" > "$FINAL"
chmod 755 "$FINAL"

mkdir -p "$(dirname "$OUT")"
mv "$FINAL" "$OUT"

echo "Built: $OUT"
echo "Size:  $(du -h "$OUT" | cut -f1)"
echo "Copy it to a USB stick, boot the target Arch install, then run it."
