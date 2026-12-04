#!/usr/bin/env bash
# Verification harness for ClipboardManager (macOS menu-bar app). See SKILL.md.
# Usage: cm.sh <doctor|launch|stop|copy-text|copy-rich|copy-image|clip|clip-types|history|key|type|shot|snapshot|evidence>
set -euo pipefail

REPO="$(cd "$(dirname "$0")/../../.." && pwd)"
SKILL="$REPO/.claude/skills/verify-clipboard-manager"
DATA="$HOME/Library/Application Support/ClipboardManager"
STATE="$HOME/.cache/cm-verify"          # pid file + backup of the user's real data dir
BACKUP="$STATE/data-backup"
PIDFILE="$STATE/pid"
INSTALLED="/Applications/ClipboardManager.app"
ART="${CM_ARTIFACTS:-$SKILL/artifacts/latest}"   # evidence; never deleted by stop
mkdir -p "$STATE"

our_pid() { [[ -f "$PIDFILE" ]] && kill -0 "$(cat "$PIDFILE")" 2>/dev/null && cat "$PIDFILE" || true; }
running_pids() { pgrep -x ClipboardManager || true; }

cmd="${1:-}"; shift || true
case "$cmd" in
doctor)  # read-only
  echo "repo:      $REPO"
  echo "binary:    $(swift build --show-bin-path 2>/dev/null)/ClipboardManager"
  ours="$(our_pid)"; echo "our pid:   ${ours:-none}"
  for p in $(running_pids); do
    [[ "$p" == "$ours" ]] && tag="ours" || tag="NOT OURS (user's instance? do not drive)"
    echo "process:   $p $(ps -o comm= -p "$p") [$tag]"
  done
  [[ -z "$(running_pids)" ]] && echo "process:   none running"
  echo "data dir:  $DATA ($(python3 -c "import json,sys;print(len(json.load(open(sys.argv[1]))))" "$DATA/history.json" 2>/dev/null || echo '?') items)"
  echo "backup:    $([[ -d $BACKUP ]] && echo "PRESENT at $BACKUP (a previous run did not stop cleanly; run: cm.sh stop)" || echo none)"
  echo "ax trust:  $(osascript -l JavaScript -e 'ObjC.import("ApplicationServices"); $.AXIsProcessTrusted()' 2>&1) (shell/osascript can send keys only if true)"
  ;;

launch)  # build debug, back up + replace the user's data, start our instance
  [[ -d "$BACKUP" ]] && { echo "refusing: $BACKUP exists; a previous run left the user's data aside. Run 'cm.sh stop' first." >&2; exit 1; }
  [[ -n "$(our_pid)" ]] && { echo "already running as $(our_pid)"; exit 0; }
  (cd "$REPO" && swift build 2>&1 | tail -2)
  BIN="$(cd "$REPO" && swift build --show-bin-path)/ClipboardManager"
  if [[ -n "$(running_pids)" ]]; then
    # Gentle quit of the user's app so it saves; it is relaunched by 'stop'.
    echo "$INSTALLED" > "$STATE/relaunch"
    osascript -e 'tell application id "local.clipboardmanager.ClipboardManager" to quit' || true
    for _ in $(seq 20); do [[ -z "$(running_pids)" ]] && break; sleep 0.3; done
    [[ -n "$(running_pids)" ]] && { echo "user's instance would not quit; aborting" >&2; rm -f "$STATE/relaunch"; exit 1; }
  fi
  cp -R "$DATA" "$BACKUP"                      # back up before touching anything
  rm -rf "$DATA"; mkdir -p "$DATA"             # empty data dir = clean start
  mkdir -p "$ART"
  "$BIN" >"$ART/app.log" 2>&1 &
  echo $! > "$PIDFILE"
  # ready = process alive, hotkey registered (no warning logged), history file dir created
  for _ in $(seq 20); do [[ -d "$DATA/images" ]] && break; sleep 0.2; done
  sleep 0.5
  kill -0 "$(cat "$PIDFILE")" && ! grep -q "already registered" "$ART/app.log" && echo "ready: pid $(cat "$PIDFILE"), empty history, log $ART/app.log"
  ;;

stop)  # kill only our pid, restore the user's data, relaunch the user's app. Evidence is kept.
  if [[ -n "$(our_pid)" ]]; then
    kill "$(cat "$PIDFILE")"; sleep 0.5
  fi
  rm -f "$PIDFILE"
  if [[ -d "$BACKUP" ]]; then
    rm -rf "$DATA"; mv "$BACKUP" "$DATA"; echo "restored user data dir"
  fi
  if [[ -f "$STATE/relaunch" ]]; then open "$(cat "$STATE/relaunch")"; rm -f "$STATE/relaunch"; echo "relaunched user's app"; fi
  ;;

copy-text)  # cm.sh copy-text "string"  -> system clipboard, then wait for the 0.4s poll
  printf '%s' "$1" | pbcopy; sleep 0.8 ;;

copy-rich)  # cm.sh copy-rich "<b>html</b>" "plain"  -> string + html on the clipboard
  osascript -l JavaScript -e 'ObjC.import("AppKit");
    function run(a){var p=$.NSPasteboard.generalPasteboard;p.clearContents;
    p.setStringForType($(a[1]),"public.utf8-plain-text");p.setStringForType($(a[0]),"public.html");}' -- "$1" "$2"
  sleep 0.8 ;;

copy-image)  # cm.sh copy-image path.png
  osascript -l JavaScript -e 'ObjC.import("AppKit");
    function run(a){var p=$.NSPasteboard.generalPasteboard;p.clearContents;
    var d=$.NSData.dataWithContentsOfFile($(a[0]));p.setDataForType(d,"public.png");}' -- "$1"
  sleep 0.8 ;;

clip)  pbpaste ;;
clip-types)
  osascript -l JavaScript -e 'ObjC.import("AppKit"); ObjC.deepUnwrap($.NSPasteboard.generalPasteboard.types).join("\n")' ;;

history)  # read-only second view of what is stored (newest first). Waits past the 0.5s save debounce.
  sleep 0.8
  python3 - "$DATA/history.json" <<'PY'
import json,sys
for i,it in enumerate(json.load(open(sys.argv[1]))):
    body = (it.get("text") or "\n".join(it.get("filePaths") or []) or it.get("imageFileName") or "")[:60].replace("\n","\\n")
    print(i, it["kind"], "rich" if it.get("richTextFileName") else "-", it.get("sourceAppName"), repr(body))
PY
  ;;

key)  # cm.sh key <keycode> [modifiers, e.g. "command down, shift down"]  (needs AX trust for the sender)
  mods="${2:-}"
  if [[ -n "$mods" ]]; then osascript -e "tell application \"System Events\" to key code $1 using {$mods}"
  else osascript -e "tell application \"System Events\" to key code $1"; fi ;;
type)  osascript -e "tell application \"System Events\" to keystroke \"$1\"" ;;

shot)  # cm.sh shot name  -> full-screen PNG in the evidence dir (the picker is a floating panel)
  mkdir -p "$ART"; screencapture -x "$ART/$1.png"; echo "$ART/$1.png" ;;

snapshot)  # cm.sh snapshot name -> renders the picker to PNG via the app's own --snapshot flag
  # (screencapture needs Screen Recording permission, which agents usually lack). Uses a SECOND
  # short-lived process: it only reads history, never mutates it. Writes name.1.png / name.2.png.
  mkdir -p "$ART"
  BIN="$(cd "$REPO" && swift build --show-bin-path)/ClipboardManager"
  "$BIN" --snapshot "$ART/$1" >/dev/null 2>&1 & SP=$!
  sleep 3; kill "$SP" 2>/dev/null || true
  ls "$ART"/"$1".*.png ;;

evidence) echo "$ART"; ls -la "$ART" ;;
*) echo "usage: cm.sh doctor|launch|stop|copy-text|copy-rich|copy-image|clip|clip-types|history|key|type|shot|snapshot|evidence" >&2; exit 2 ;;
esac
