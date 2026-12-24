#!/bin/sh
# Removes Note Keeper from the applications menu of the current user.
# The notes and the folder of the app are not deleted.
set -eu

entry=${XDG_DATA_HOME:-$HOME/.local/share}/applications/com.grippaweb.note_keeper.desktop
if [ ! -e "$entry" ]; then
  echo "Note Keeper is not in the applications menu."
  exit 0
fi
rm -f -- "$entry"

echo "Note Keeper was removed from the applications menu. Your notes were not deleted."
