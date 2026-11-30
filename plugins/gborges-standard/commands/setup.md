---
description: Ask whether this machine can run the Fable model and whether Claude Code may add AI attribution, then write the answers to ~/.claude/gborges-standard.json and ~/.claude/settings.json.
disable-model-invocation: true
---

# Setup

## Step 1: Ask

Call AskUserQuestion once with both questions in the one call.

Ask whether this account can run the Claude Fable 5.2 model. Offer "Yes" (the
account has Fable, so the fable-xhigh subagent runs as written) and "No" (the
hook rewrites fable-xhigh to opus-xhigh). Yes is the default.

Ask whether Claude Code may add AI attribution to commits and PR bodies.
Offer "No" (the script writes the `attribution` key in
`~/.claude/settings.json` with empty commit and PR text and the session link
off, so the prompt never asks for a trailer) and "Yes" (the script deletes
the key, so Claude Code adds its default Co-Authored-By trailer and
"Generated with Claude Code" footer). No is the default.

## Step 2: Write the files

Turn the two answers into `on` or `off` and run:

```bash
bash "${CLAUDE_PLUGIN_ROOT}/scripts/setup.sh" --fable <on|off> --attribution <on|off>
```

## Step 3: Report

Print the `Wrote ...` lines the script printed. Say nothing else.
