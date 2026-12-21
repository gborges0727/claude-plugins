---
name: model-routing-review
description: Re-check which Claude model takes which rung of the delegation ladder after Anthropic ships a model or moves a price. Rebuilds docs/model-routing.md and lists every file the ladder change touches.
disable-model-invocation: true
---

# Model routing review

The delegation ladder has five rungs (mechanical, coding, default,
escalation, summoned), and each rung names one Claude model at one effort.
This skill re-derives that table from today's model list, prices, and
published scores, and rewrites the files that name it. It runs by hand,
when Anthropic ships a model or changes a price.

The record of the last review is `docs/model-routing.md` in the
claude-plugins repo. Read it first. Every step below compares against it,
and the review is done when that file describes today and every file in
the checklist agrees with it.

## Step 1: List the current Claude models

Load the `claude-api` skill. It lists the current Claude model ids and
their prices. Note each id that is new since the last review, and each
model that gained a retirement date.

The step is done when every Claude model id the skill lists is either in
the last review's price table or on your list of new ones.

## Step 2: Fetch prices

Record input, cache hit, output, and any long-context surcharge, in
dollars per million tokens, with today's date. Take them from the
`claude-api` skill, and check them against Anthropic's pricing page at
https://platform.claude.com/docs/en/about-claude/pricing.

A page that returns 403 to a fetch is quoted through two independent
write-ups that agree. Say which in the source list. A promotional price
gets its end date in the table.

The step is done when every model on the ladder, plus every new model from
step 1, has a full price row dated today.

## Step 3: Fetch scores

For each new model, fetch Anthropic's launch post and one independent
review, and record the rows for these benchmarks where they exist:
Terminal-Bench (the newest version), SWE-Bench Pro, the Artificial
Analysis Coding Agent Index, OSWorld, BrowseComp, MRCR long-context recall,
and one security row. Record the effort each number ran at. Vendor tables
run at maximum effort unless they say otherwise.

For a model already in the table, keep last review's rows unless a source
reports a rerun.

The step is done when every new model has at least a coding row and a
long-context row with a source and an effort, or the table says the row
was not published.

## Step 4: Decide rung by rung

Work down the five rungs and, for each, keep the incumbent or name a
replacement. These rules decide it, in order:

1. A retired or retiring model leaves its rung. Anthropic's named
   successor takes the rung unless rule 3 says otherwise.
2. The summoned rung is Anthropic's most capable model at its highest list
   price. The orchestrator never picks it, so its price is not a reason to
   leave it off the ladder.
3. A model replaces an incumbent on the mechanical, coding, default, or
   escalation rung only when it beats the incumbent by three points or
   more on the rung's task class at the same or a lower price, or costs at
   most half as much within three points. Under three points is noise
   across different harnesses.
4. The mechanical rung never takes a model whose long-context recall past
   256K tokens is under 60%, and its brief cap stays at the model's
   surcharge line.
5. Effort stays at the value the last review set unless a published effort
   curve for the model says another level costs at most half for at most
   two points. Write the curve's numbers into the doc.
6. The coding rung stays on the ladder only while it saves money against
   the default rung. Take its cost per attempt, add the default rung's cost
   times the coding rung's published failure rate, and compare the sum with
   the default rung's cost alone.

Write one sentence of reason per rung, even when nothing changed.

The step is done when all five rungs have a model, an effort, and a dated
reason.

## Step 5: Rewrite the doc

Update `docs/model-routing.md` in place. Change the ladder table, the
price tables, the score tables, and the effort section. Add a new "Why the
ladder changed on <date>" section, or a line saying nothing moved. Update
the open questions and the sources. Set the "Last reviewed" line to today.

## Step 6: Carry the change into every file that names the ladder

When any rung changed, edit each of these files so they agree with the
doc. When nothing changed, confirm each still matches and say so.

| File | What names the ladder |
|---|---|
| `plugins/gborges-standard/output-styles/plain-english.md`, Subagents section | The five rung names and where a failed task goes |
| `plugins/gborges-standard/agents/*.md` | One agent per rung, with its model and effort |
| `plugins/gborges-standard/scripts/setup.sh` | The Fable model name in the `--fable` help line and question |
| `plugins/gborges-standard/hooks/route-spawns.py` | `FABLE_TYPES`, `FALLBACK_TYPE`, `DEFAULT_TYPE` for the summoned, escalation, and default rungs |
| `plugins/gborges-standard/hooks/plugin_config.py` | The word that counts as naming the summoned model, `FABLE_WORD` |
| `plugins/gborges-standard/.claude-plugin/plugin.json` | The agent names in `description` |
| `README.md` | The component table rows for the five agents, and "The routed subagents" section |
| `docs/subagent-routing.md` | The ladder and its prices |

Then run the suite from the repo root and paste its last three lines:

```sh
python3 -m unittest discover -s tests
```

Run the `writing-voice` passes on the doc and on every skill or README
file you edited.

The step is done when the test suite passes and a grep for each retired
model id across the repo finds only the "Why the ladder changed" history
in the doc.

## Step 7: Report

Reply with the ladder table as it stands now, one line per rung that moved
with its reason, the list of files edited, and the test tail. Do not
commit. The user decides whether the change ships.
