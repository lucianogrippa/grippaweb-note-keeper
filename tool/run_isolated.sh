#!/bin/bash
# Runs the Linux app with its own data, preferences and keyring, so that the
# notes of the user are never read or changed:
#   ./tool/run_isolated.sh          test device "a"
#   ./tool/run_isolated.sh b        a second device, also at the same time
# The data stays in ~/note-keeper-test/<device> for the next run.
set -euo pipefail
cd "$(dirname "$0")/.."

device=${1:-a}
if [[ ! $device =~ ^[a-z0-9]{1,20}$ ]]; then
  echo "The device name can contain only lower case letters and digits." >&2
  exit 1
fi
app=$PWD/build/linux/x64/debug/bundle/note_keeper
if [[ ! -x $app ]]; then
  echo "Build the app first: flutter build linux --debug" >&2
  exit 1
fi
for program in dbus-run-session gnome-keyring-daemon xdg-user-dir; do
  command -v "$program" > /dev/null || {
    echo "Missing program: $program" >&2
    exit 1
  }
done

home=$HOME/note-keeper-test/$device
mkdir -p "$home"/{Documents,.config,.cache,.local/share}
printf 'XDG_DOCUMENTS_DIR="$HOME/Documents"\n' > "$home/.config/user-dirs.dirs"

exec 9> "$home/.lock"
flock -n 9 || {
  echo "The test device \"$device\" is already running." >&2
  exit 1
}

# Sockets need a short path. The folder is deleted at the end.
runtime=$(mktemp -d /tmp/note-keeper-test.XXXXXX)
trap 'rm -rf --one-file-system -- "${runtime:?}"' EXIT

# Without service folders nothing is started automatically on this bus, so the
# only keyring is the one below
cat > "$runtime/bus.conf" <<'XML'
<!DOCTYPE busconfig PUBLIC "-//freedesktop//DTD D-Bus Bus Configuration 1.0//EN"
 "http://www.freedesktop.org/standards/dbus/1.0/busconfig.dtd">
<busconfig>
  <type>session</type>
  <listen>unix:tmpdir=/tmp</listen>
  <auth>EXTERNAL</auth>
  <policy context="default">
    <allow send_destination="*" eavesdrop="true"/>
    <allow eavesdrop="true"/>
    <allow own="*"/>
  </policy>
</busconfig>
XML

wayland=${WAYLAND_DISPLAY:-}
if [[ -n $wayland && $wayland != /* ]]; then
  wayland=$XDG_RUNTIME_DIR/$wayland
fi

echo "Test device \"$device\", data in $home"
# Only these variables are passed: the others could lead to the real data
env -i PATH="$PATH" LANG="${LANG:-C.UTF-8}" USER="${USER:-}" \
  HOME="$home" TMPDIR="$runtime" XDG_RUNTIME_DIR="$runtime" \
  XDG_CONFIG_HOME="$home/.config" XDG_CACHE_HOME="$home/.cache" \
  XDG_DATA_HOME="$home/.local/share" \
  ${wayland:+WAYLAND_DISPLAY="$wayland"} ${DISPLAY:+DISPLAY="$DISPLAY"} \
  ${XAUTHORITY:+XAUTHORITY="$XAUTHORITY"} \
  dbus-run-session --config-file="$runtime/bus.conf" -- \
  bash -c '
    # The password only protects test data
    printf test | gnome-keyring-daemon --foreground --unlock \
      --components=secrets --control-directory="$XDG_RUNTIME_DIR/keyring" \
      > /dev/null &
    keyring=$!
    trap "kill $keyring 2> /dev/null" EXIT
    for _ in $(seq 50); do
      gdbus call --session --dest org.freedesktop.DBus \
        --object-path /org/freedesktop/DBus \
        --method org.freedesktop.DBus.NameHasOwner org.freedesktop.secrets \
        2> /dev/null | grep -q true && break
      sleep 0.1
    done
    "$@"
  ' isolated "$app"
