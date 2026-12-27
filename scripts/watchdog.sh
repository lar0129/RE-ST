#!/bin/bash
set -eu
action=${1:-start}
app=${2:-/Applications/Pomotroid.app}
dir="$HOME/Library/Application Support/com.splode.pomotroid"
stamp="$dir/absent-since"
script="$dir/watchdog.sh"
label="com.splode.pomotroid.watchdog"
plist="$HOME/Library/LaunchAgents/$label.plist"
domain="gui/$(id -u)"

case "$action" in
  status) exec launchctl print "$domain/$label" ;;
  uninstall)
    launchctl bootout "$domain/$label" 2>/dev/null || true
    rm -f "$plist" "$stamp" "$script"
    exit 0 ;;
  install|start|check) ;;
  *) echo "Usage: bash watchdog.sh {start|install|status|uninstall} [path/to/Pomotroid.app]" >&2; exit 2 ;;
esac

app=$(cd "$app" && pwd -P)
exe=$(/usr/libexec/PlistBuddy -c 'Print :CFBundleExecutable' "$app/Contents/Info.plist")
test -x "$app/Contents/MacOS/$exe"
if [[ "$action" == install ]]; then
  mkdir -p "$dir" "$HOME/Library/LaunchAgents"
  if [[ "$0" != "$script" ]]; then install -m 700 "$0" "$script"; fi
  launchctl bootout "$domain/$label" 2>/dev/null || true
  plutil -create xml1 "$plist"
  plutil -insert Label -string "$label" "$plist"
  plutil -insert ProgramArguments -json '[]' "$plist"
  index=0
  for arg in /bin/bash "$script" check "$app"; do
    plutil -insert "ProgramArguments.$index" -string "$arg" "$plist"
    index=$((index + 1))
  done
  plutil -insert StartInterval -integer 60 "$plist"
  plutil -insert RunAtLoad -bool YES "$plist"
  plutil -lint "$plist"
  exec launchctl bootstrap "$domain" "$plist"
fi

if pgrep -u "$(id -u)" -ix "$exe" >/dev/null; then
  rm -f "$stamp"
  exit 0
fi
if [[ "$action" == check ]]; then
  mkdir -p "$dir"
  now=$(date +%s)
  since=$(cat "$stamp" 2>/dev/null || true)
  if ! [[ "$since" =~ ^[1-9][0-9]{0,10}$ ]] || (( since > now )); then
    echo "$now" > "$stamp"
    exit 0
  fi
  if (( now - since < 3600 )); then exit 0; fi
fi
open "$app"
rm -f "$stamp"
