#!/usr/bin/env bash
# Syncs JoyMapper's live settings.bin with this repo clone.
#
#   save   Copy the live settings into this repo and regenerate
#          settings.readable.json, so `git diff`/`git log` show what changed.
#   apply  Copy this repo's settings.bin onto the live path (e.g. settings
#          pulled from another account). Backs up the live file first.
#
# JoyMapper is sandboxed, so its settings file must stay a real file at its
# container path (do not replace it with a symlink into this repo — that has
# broken purchase/trial state before).
set -euo pipefail

readonly LIVE="$HOME/Library/Containers/com.diaohs.joym/Data/Library/Application Support/com.diaohs.joym/settings.bin"
# Resolve symlinks so the root shortcut finds the repo.
readonly REPO_DIR="$(dirname -- "$(readlink -f "${BASH_SOURCE[0]}")")"
readonly REPO_BIN="$REPO_DIR/settings.bin"
readonly READABLE="$REPO_DIR/settings.readable.json"

usage() {
  printf 'Usage: %s {save|apply}\n' "${0##*/}" >&2
}

# Decodes a settings.bin into one JSON array on stdout, preserving the order of
# the printable strings in the file. Embedded JSON blobs (mappings, device
# lists, etc.) become nested JSON, so the whole output is diffable. Raw binary
# values (int64, bool, ...) are shown as a placeholder after their type name.
decode_settings() {
  python3 - "$1" <<'PY'
import json
import re
import sys

STRING_RE = re.compile(rb"[\x20-\x7e]{4,}")

# Type names observed in this format whose values are raw binary (not
# printable text), so no value ever appears for them in the string stream.
NO_VISIBLE_VALUE_TYPES = {"int64", "int", "bool", "float64"}
PLACEHOLDER = "<binary value, not decoded>"


def try_parse_json(s: str):
    """Return (prefix, value) if s is prefix-bytes + a JSON value consuming
    the rest of s exactly, else None. prefix is '' when there's no prefix."""
    idx = min((i for i in (s.find("["), s.find("{")) if i != -1), default=-1)
    if idx == -1:
        return None
    prefix, rest = s[:idx], s[idx:]
    try:
        value, end = json.JSONDecoder().raw_decode(rest)
    except json.JSONDecodeError:
        return None
    if end != len(rest):
        return None
    return (prefix, value)


def main() -> None:
    with open(sys.argv[1], "rb") as f:
        data = f.read()

    tokens = []
    for m in STRING_RE.finditer(data):
        s = m.group().decode("ascii")
        parsed = try_parse_json(s)
        if parsed is None:
            tokens.append(s)
            if s in NO_VISIBLE_VALUE_TYPES:
                tokens.append(PLACEHOLDER)
        else:
            prefix, value = parsed
            if prefix:
                tokens.append(prefix)
            tokens.append(value)

    print(json.dumps(tokens, indent=2, sort_keys=True))


if __name__ == "__main__":
    main()
PY
}

check_live_is_not_symlink() {
  if [ -L "$LIVE" ]; then
    echo "error: live settings path is a symlink, refusing to sync:" >&2
    echo "  $LIVE" >&2
    echo "JoyMapper is sandboxed and can't reliably read/write through a symlink" >&2
    echo "that points outside its container — replace it with a real file first." >&2
    exit 1
  fi
}

save_settings() {
  if [ ! -f "$LIVE" ]; then
    echo "error: JoyMapper settings not found at:" >&2
    echo "  $LIVE" >&2
    exit 1
  fi

  cp -p "$LIVE" "$REPO_BIN"
  decode_settings "$REPO_BIN" > "$READABLE"
  echo "Saved live settings into $REPO_BIN and regenerated $READABLE"

  if [ -z "$(git -C "$REPO_DIR" status --porcelain -- settings.bin settings.readable.json)" ]; then
    echo "No changes since last commit."
  else
    echo
    echo "Changed. Review and commit when ready:"
    echo "  git -C \"$REPO_DIR\" diff -- settings.readable.json"
    echo "  git -C \"$REPO_DIR\" add settings.bin settings.readable.json && git -C \"$REPO_DIR\" commit -m 'Update settings'"
  fi
}

apply_settings() {
  if [ ! -f "$REPO_BIN" ]; then
    echo "error: no settings.bin in repo to apply:" >&2
    echo "  $REPO_BIN" >&2
    exit 1
  fi

  local reply backup
  read -r -p "Quit JoyMapper first. This will overwrite the live settings at:
  $LIVE
with the repo's settings.bin. Continue? [y/N] " reply
  case "$reply" in
    [yY]|[yY][eE][sS]) ;;
    *) echo "Aborted."; exit 1 ;;
  esac

  if [ -f "$LIVE" ]; then
    backup="$LIVE.bak.$(date +%Y%m%d%H%M%S)"
    cp -p "$LIVE" "$backup"
    echo "Backed up live settings to $backup"
  fi

  cp -p "$REPO_BIN" "$LIVE"
  echo "Applied $REPO_BIN to live settings at $LIVE"
}

if (( $# == 0 )); then
  printf 'JoyMapper action [save/apply] (default: save): '
  if ! read -r action; then
    printf '\nNo action selected.\n' >&2
    exit 2
  fi
  action="${action:-save}"
elif (( $# == 1 )); then
  action="$1"
else
  usage
  exit 2
fi

case "$action" in
  save) check_live_is_not_symlink; save_settings ;;
  apply) check_live_is_not_symlink; apply_settings ;;
  *) usage; exit 2 ;;
esac
