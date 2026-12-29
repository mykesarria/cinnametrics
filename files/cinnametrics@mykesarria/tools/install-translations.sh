#!/bin/sh
# Install the stable UUID gettext catalog used by Cinnamon's external settings process.
set -eu
if [ "$(id -u)" = 0 ]; then
    printf '%s\n' 'Run as your desktop user, not with sudo.' >&2
    exit 1
fi
applet=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
domain=cinnametrics@mykesarria
locale_root="$applet/locale"
destination="${XDG_DATA_HOME:-$HOME/.local/share}/locale"
[ -d "$locale_root" ] || { printf '%s\n' 'No compiled CinnaMetrics catalogs found.' >&2; exit 1; }
installed=0
for language_dir in "$locale_root"/*; do
    [ -d "$language_dir/LC_MESSAGES" ] || continue
    language=$(basename "$language_dir")
    source="$language_dir/LC_MESSAGES/$domain.mo"
    [ -f "$source" ] || continue
    target_dir="$destination/$language/LC_MESSAGES"
    target="$target_dir/$domain.mo"
    temp="$target.tmp.$$"
    mkdir -p "$target_dir"
    cp "$source" "$temp"
    chmod 644 "$temp"
    mv -f "$temp" "$target"
    installed=$((installed + 1))
done
[ "$installed" -gt 0 ] || { printf '%s\n' 'No CinnaMetrics UUID catalog was installed.' >&2; exit 1; }
printf 'Installed %s CinnaMetrics translation catalog(s) in %s\n' "$installed" "$destination"
printf '%s\n' 'Close and reopen any CinnaMetrics settings window so cinnamon-settings reloads the updated UUID catalog.'
