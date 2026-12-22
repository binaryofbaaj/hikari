#!/bin/sh
# hikari installer. Usage:
#   curl -fsSL https://raw.githubusercontent.com/binaryofbaaj/hikari/main/install.sh | sh
# Options (environment): PREFIX=~/.local (install location), HIKARI_FROM_SOURCE=1 (build instead of download).
set -eu

REPO="${HIKARI_REPO:-binaryofbaaj/hikari}"
PREFIX="${PREFIX:-$HOME/.local}"

say() { printf '\033[38;5;222mhikari\033[0m %s\n' "$1"; }
fail() { printf '\033[1;31mhikari\033[0m %s\n' "$1" >&2; exit 1; }

[ "$(uname -s)" = "Darwin" ] || fail "This installer is for macOS. On Windows, see install.ps1 in the README."
major=$(sw_vers -productVersion | cut -d. -f1)
[ "$major" -ge 13 ] || fail "hikari needs macOS 13 Ventura or later (this Mac runs $(sw_vers -productVersion))."

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

if [ "${HIKARI_FROM_SOURCE:-0}" != "1" ] &&
   curl -fsSL "https://github.com/$REPO/releases/latest/download/hikari-macos.tar.gz" -o "$tmp/hikari.tar.gz" 2>/dev/null; then
    tar -xzf "$tmp/hikari.tar.gz" -C "$tmp"
    say "Downloaded the latest release."
else
    if ! xcrun --find swiftc >/dev/null 2>&1; then
        xcode-select --install 2>/dev/null || true
        fail "Building needs Apple's Command Line Tools. Finish their install, then run this again."
    fi
    say "Building from source..."
    curl -fsSL "https://github.com/$REPO/archive/refs/heads/main.tar.gz" | tar -xz -C "$tmp"
    src=$(find "$tmp" -maxdepth 1 -type d -name 'hikari*' | head -n 1)
    (cd "$src" && make -s .build/hikari) || fail "Build failed."
    mkdir -p "$tmp/hikari/bin" && cp "$src/.build/hikari" "$tmp/hikari/bin/"
fi

[ -x "$tmp/hikari/bin/hikari" ] || fail "The download didn't contain hikari."
mkdir -p "$PREFIX/bin"
cp "$tmp/hikari/bin/hikari" "$PREFIX/bin/hikari"
xattr -d com.apple.quarantine "$PREFIX/bin/hikari" 2>/dev/null || true
"$PREFIX/bin/hikari" --help >/dev/null || fail "Installed, but hikari didn't start. Try HIKARI_FROM_SOURCE=1."

case ":$PATH:" in
    *":$PREFIX/bin:"*) ;;
    *)
        rc="$HOME/.zshrc"
        [ "${SHELL##*/}" = "bash" ] && rc="$HOME/.bash_profile"
        line="export PATH=\"$PREFIX/bin:\$PATH\""
        if ! grep -qsF "$line" "$rc"; then
            printf '\n# Added by the hikari installer\n%s\n' "$line" >> "$rc"
            say "Added $PREFIX/bin to your PATH in $rc. Open a new terminal tab to use it."
        fi
        ;;
esac

say "Installed. Run:  hikari"
say "Set your city once:  hikari --city YOUR_CITY"
say "Uninstall:  rm \"$PREFIX/bin/hikari\" && rm -rf ~/.config/hikari"
