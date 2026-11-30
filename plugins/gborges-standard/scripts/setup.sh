#!/bin/bash
# Writes the per-machine config file the gborges-standard hooks read,
# ~/.claude/gborges-standard.json. One key lives there. 'fable' says whether
# this account can run the Claude Fable 5.2 model. When it is false, a hook
# rewrites the plugin's fable-xhigh subagent to opus-xhigh.
#
# A second flag, --attribution, sets the 'attribution' key in
# ~/.claude/settings.json. Claude Code reads that key when it builds the
# prompt. Unset, the prompt tells the model to add a Co-Authored-By trailer
# to every commit, a 'Generated with Claude Code' line to every PR body, and
# a claude.ai session link to both in cloud sessions. 'off', the default,
# writes empty strings for the commit and PR text and false for the link, so
# the instruction never reaches the model. 'on' deletes the key, so Claude
# Code's own default applies again.
#
# Run it with all flags and it writes the files without asking anything.
# Leave a flag out and it asks, or falls back to the default when nothing
# is there to answer.

set -u

usage() {
  cat <<'EOF'
Write ~/.claude/gborges-standard.json, the config the gborges-standard hooks read.

Usage: setup.sh [--fable on|off] [--attribution on|off]

  --fable on|off         This account can run the Claude Fable 5.2 model. Default on.
  --attribution on|off   Let Claude Code add its AI-attribution trailer to commits
                         and its footer to PR bodies. Default off, which writes the
                         'attribution' key in ~/.claude/settings.json with empty
                         text and no session link. On deletes the key.
  -h, --help             Print this text.

A flag you leave out is asked for when a terminal is attached. Otherwise the
default applies and the script says so on stderr. Keys already in the file
other than 'fable' are kept. In ~/.claude/settings.json only the
'attribution' key changes.
EOF
}

fable=""
attribution=""

parse_onoff() {
  case "$2" in
    on|off) printf '%s' "$2" ;;
    *)
      printf 'setup.sh: %s takes on or off, got %s\n' "$1" "$2" >&2
      exit 2
      ;;
  esac
}

while [ $# -gt 0 ]; do
  case "$1" in
    --fable)
      if [ $# -lt 2 ]; then
        printf 'setup.sh: --fable needs a value\n' >&2
        usage >&2
        exit 2
      fi
      fable=$(parse_onoff --fable "$2") || exit 2
      shift 2
      ;;
    --attribution)
      if [ $# -lt 2 ]; then
        printf 'setup.sh: --attribution needs a value\n' >&2
        usage >&2
        exit 2
      fi
      attribution=$(parse_onoff --attribution "$2") || exit 2
      shift 2
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      printf 'setup.sh: unknown flag %s\n' "$1" >&2
      usage >&2
      exit 2
      ;;
  esac
done

# Ask for a value the flags did not supply. With no terminal on stdin there is
# nobody to ask, so take the default and print which one was taken.
ask() {
  local name="$1" default="$2" question="$3" answer=""
  if [ -t 0 ]; then
    printf '%s [%s]: ' "$question" "$default" >&2
    read -r answer || answer=""
    case "$answer" in
      "") printf '%s' "$default" ;;
      y|Y|yes|YES|on|ON) printf 'on' ;;
      n|N|no|NO|off|OFF) printf 'off' ;;
      *)
        printf 'setup.sh: %s takes on or off, got %s\n' "$name" "$answer" >&2
        exit 2
        ;;
    esac
  else
    printf 'setup.sh: no terminal to ask on, using %s=%s\n' "$name" "$default" >&2
    printf '%s' "$default"
  fi
}

if [ -z "$fable" ]; then
  fable=$(ask fable on 'Can this account run the Claude Fable 5.2 model? (on/off)') || exit 2
fi
if [ -z "$attribution" ]; then
  attribution=$(ask attribution off 'Let Claude Code add AI attribution to commits and PR bodies? (on/off)') || exit 2
fi

config_dir="${HOME}/.claude"
config_file="${config_dir}/gborges-standard.json"
settings_file="${config_dir}/settings.json"

mkdir -p "$config_dir" || exit 1

# Claude Code reads the 'attribution' key from settings.json when it builds
# the prompt, so this is the one write that stops the trailer at the source
# instead of stripping it after the model has written it. Off writes empty
# text for both places and turns the session link off. On deletes the key
# and leaves Claude Code's default in charge. Every other key in the file
# stays as it was. A file that is missing or is not an object starts over
# as an empty object.
ATTRIBUTION="$attribution" SETTINGS_FILE="$settings_file" python3 - <<'PY' || exit 1
import json
import os

path = os.environ["SETTINGS_FILE"]
data = {}
try:
    with open(path) as handle:
        loaded = json.load(handle)
    if isinstance(loaded, dict):
        data = loaded
except (OSError, ValueError):
    data = {}

if os.environ["ATTRIBUTION"] == "on":
    data.pop("attribution", None)
else:
    data["attribution"] = {"commit": "", "pr": "", "sessionUrl": False}

tmp = path + ".tmp"
with open(tmp, "w") as handle:
    handle.write(json.dumps(data, indent=2) + "\n")
os.replace(tmp, path)
PY

printf 'Wrote %s: attribution %s\n' "$settings_file" "$attribution"

# Read what the file already holds, replace the 'fable' key, write it back.
# Anything else in the file survives. A file that is missing or is not an
# object starts over as an empty object.
FABLE="$fable" CONFIG_FILE="$config_file" python3 - <<'PY' || exit 1
import json
import os

path = os.environ["CONFIG_FILE"]
data = {}
try:
    with open(path) as handle:
        loaded = json.load(handle)
    if isinstance(loaded, dict):
        data = loaded
except (OSError, ValueError):
    data = {}

data["fable"] = os.environ["FABLE"] == "on"

with open(path, "w") as handle:
    handle.write(json.dumps(data) + "\n")
PY

printf 'Wrote %s: %s\n' "$config_file" "$(tr -d '\n' < "$config_file")"
