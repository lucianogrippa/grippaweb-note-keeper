#!/bin/sh
# Adds Note Keeper to the applications menu of the current user, with its icon.
# Run it again after moving the folder or extracting a new version.
set -eu

app_id=com.grippaweb.note_keeper
folder=$(CDPATH='' cd -- "$(dirname -- "$0")" && pwd -P)
executable=$folder/note_keeper
icon=$folder/data/app_icon.png

if [ "$(id -u)" -eq 0 ]; then
  echo "Run this script as a normal user, without sudo." >&2
  exit 1
fi
if [ ! -x "$executable" ] || [ ! -f "$icon" ]; then
  echo "Note Keeper was not found in $folder. Extract the whole package first." >&2
  exit 1
fi
case $folder in
  # GNOME ignores the entries of programs with "%" in their path
  *[[:cntrl:]]* | *%*)
    echo "The path contains characters that are not supported, such as %: $folder" >&2
    exit 1
    ;;
esac

# Escaping rules of the Desktop Entry Specification: Exec is also quoted
escape_value() { printf '%s' "$1" | sed 's/\\/\\\\/g'; }
escape_exec() { printf '%s' "$1" | sed 's/[\\"`$]/\\&/g; s/\\/\\\\/g'; }

menu=${XDG_DATA_HOME:-$HOME/.local/share}/applications
mkdir -p -- "$menu"
# The name must be the application id: the desktop uses it to find the icon
entry=$menu/$app_id.desktop
cat > "$entry.new" <<EOF
[Desktop Entry]
Type=Application
Name=Note Keeper
Comment=Store notes and secrets in an encrypted database
Comment[it]=Conserva note e segreti in un database cifrato
Exec="$(escape_exec "$executable")"
TryExec=$(escape_value "$executable")
Icon=$(escape_value "$icon")
Terminal=false
Categories=Utility;
StartupWMClass=$app_id
EOF
mv -f -- "$entry.new" "$entry"

echo "Note Keeper was added to the applications menu."
echo "Keep this folder: the menu starts the app from here."
