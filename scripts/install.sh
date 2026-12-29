#!/bin/sh
# Install the already-built artifact for the current user. Never run as root.
set -eu
if [ "$(id -u)" = 0 ]; then printf 'Run as your desktop user, not with sudo.\n' >&2; exit 1; fi
root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
source="$root/files/cinnametrics@mykesarria"
base="${XDG_DATA_HOME:-$HOME/.local/share}/cinnamon/applets"
target="$base/cinnametrics@mykesarria"
backup="${XDG_DATA_HOME:-$HOME/.local/share}/cinnametrics-backups/$(date +%Y%m%d-%H%M%S)-$$"
staging="$base/.cinnametrics@mykesarria.stage.$$"
old="$base/.cinnametrics@mykesarria.old.$$"
[ -f "$source/applet.js" ] || { printf 'Build first: npm run build\n' >&2; exit 1; }
mkdir -p "$base" "$backup"
if [ -d "$target" ]; then cp -a "$target" "$backup/applet"; fi
if [ -d "${XDG_CONFIG_HOME:-$HOME/.config}/cinnamon/spices/cinnametrics@mykesarria" ]; then
    cp -a "${XDG_CONFIG_HOME:-$HOME/.config}/cinnamon/spices/cinnametrics@mykesarria" "$backup/settings"
fi
if [ -d "$HOME/.cinnamon/configs/cinnametrics@mykesarria" ]; then
    cp -a "$HOME/.cinnamon/configs/cinnametrics@mykesarria" "$backup/legacy-settings"
fi
rm -rf "$staging" "$old"
trap 'rm -rf "$staging"; if [ -d "$old" ] && [ ! -e "$target" ]; then mv "$old" "$target"; fi' EXIT HUP INT TERM
mkdir -p "$staging"
cp -a "$source/." "$staging/"
# Swap complete trees instead of copying over a live directory. This removes
# obsolete files and avoids exposing a partially upgraded applet on failure.
if [ -d "$target" ]; then mv "$target" "$old"; fi
if ! mv "$staging" "$target"; then
    [ ! -d "$old" ] || mv "$old" "$target"
    exit 1
fi
rm -rf "$old"
trap - EXIT HUP INT TERM
if ! "$target/tools/install-translations.sh"; then
    printf '%s\n' 'Warning: global translation catalog install failed; applet-local translations remain available.' >&2
fi
printf 'Installed CinnaMetrics 0.9.0. Backup: %s\n' "$backup"
printf 'Save your work, then log out and log in to load the new code.\n'
