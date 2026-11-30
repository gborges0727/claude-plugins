# Model routing

Which Claude model takes which kind of delegated work, and the prices and
published scores behind each choice. The rule itself lives in the
Subagents section of the Plain English output style
(`plugins/gborges-standard/output-styles/plain-english.md`). This file
holds the numbers and the reasons, so the rule can stay short.

The plugin stopped delegating work to the OpenAI Codex CLI on 2026-11-30.
The Codex ladder and its OpenAI prices and scores are in this file's git
history before that date.

The `model-routing-review` skill rebuilds this file when Anthropic ships a
model or moves a price. Every number carries its date and source so the
next review can tell what moved.

Last reviewed 2026-10-08. Anthropic shipped Haiku 5.5 on 2026-10-07, and
it took the mechanical rung from Sonnet 5.5. The review before ran on
2026-09-22, when Opus 5.5 moved the ladder, and Sonnet 5.5 replaced
Sonnet 5 on the mechanical rung on 2026-09-28.

On 2026-11-10 the summoned rung moved from Fable 5.1 to Fable 5.2. That
change checked the Anthropic price page and the Fable 5.2 guides only. It
was not a full review, and no other rung was rechecked.

## The ladder

Each rung is one of the plugin's agents. A name states its model and
effort, so the orchestrator sees the cost of a dispatch in the name it
types.

| Rung | Agent | Takes |
|---|---|---|
| mechanical | `haiku-medium` | An edit or a run whose brief names the exact change and a command that checks it. Parallel copies of one such task. Fetching a named doc page. Never a task that must hold more than 100K tokens in view |
| default | `opus-medium` | Any task that reads code to reach a conclusion (an investigation, a diagnosis, a review, a design choice) |
| escalation | `opus-xhigh` | A task that failed once below it. One long dependent chain the orchestrator cannot split |
| summoned | `fable-xhigh` | Only when the user's own message names the model, in any form |

## Prices

The tables give standard API prices in dollars per million tokens.

| Model | Input | Cache hit | Output | Past 100K tokens of input | Source date |
|---|---|---|---|---|---|
| Claude Haiku 5.5 | 0.10 | 0.01 | 0.50 | 0.50 / 0.05 / 2.50 | launched 2026-10-07, checked 2026-10-08 |
| Claude Sonnet 5.5 | 2 | 0.10 | 10 | n/a | cache hit cut from 0.20 on 2026-10-07, checked 2026-10-08, off the ladder since 2026-10-08 |
| Claude Sonnet 5 | 2 | 0.20 | 10 | n/a | checked 2026-09-01, off the ladder since 2026-09-28 |
| Claude Opus 5.5 | 4 | 0.20 | 20 | n/a | launched 2026-09-22, checked 2026-10-08 |
| Claude Opus 5 | 5 | 0.50 | 25 | n/a | checked 2026-09-01, off the ladder since 2026-09-22 |
| Claude Fable 5.2 | 8 | 0.20 | 40 | n/a | checked 2026-11-10 |
| Claude Fable 5.1 | 10 | 0.25 | 50 | n/a | checked 2026-11-10, off the ladder since 2026-11-10 |

Haiku 5.5's higher row applies to the whole request once its prompt passes
100K tokens. It costs five times the lower row on every price.

| Rung | Model | Input / output |
|---|---|---|
| mechanical | Haiku 5.5 | 0.10 / 0.50 |
| default | Opus 5.5 | 4 / 20 |
| escalation | Opus 5.5 | 4 / 20 |
| summoned | Fable 5.2 | 8 / 40 |

The mechanical row's prices apply only while the prompt stays under 100K
tokens. Past that, Haiku 5.5 bills its higher row, so the rung takes no
such brief.

The escalation rung runs the default rung's model, so it pays the same
price per token. Fable 5.2 costs twice what Opus 5.5 costs on input and
output, and the same on a cache hit.

Per-token price is an input to the ranking, not the ranking. The ranking
is cost per finished task, which counts the retry a cheap failure causes
and the orchestrator tokens spent writing the brief again.

## Published scores

Scores compare safely only when the benchmark, the harness, and the effort
match. The vendor tables mix all three, so treat a gap under three points
as noise.

The first table holds the Claude rows from the 2026-09-04 review, before
Opus 5.5 shipped. No independent Opus 5.5 score had been published by
2026-09-22, so the Opus 5 rows stay as the record for the default and
escalation rungs. Anthropic's own Opus 5.5 claims sit in the "Why the
ladder changed on 2026-09-22, Opus 5.5" section.

| Benchmark | Claude scores | Source |
|---|---|---|
| Artificial Analysis Intelligence Index, 2026-09-04 snapshot | Fable 5.1 65.7, Opus 5 63.0, Sonnet 5 55.3 | Artificial Analysis, through BenchLM |
| Arena.ai Image-to-WebDev, Elo | Opus 5 at max 1,669 | Arena.ai |

Artificial Analysis rescaled its indexes between 2026-09-04 and
2026-09-22. The 2026-09-04 snapshot does not compare with its later
numbers.

Anthropic's Haiku 5.5 system card runs every Haiku row at max effort
unless a row says otherwise. The medium rows come from the effort charts
in Anthropic's launch post. Artificial Analysis ran Haiku 5.5 the day it
shipped, and its rows are the only independent ones so far.

| Benchmark | Haiku 5.5 | Sonnet 5.5 | Opus 5.5, same source | Source |
|---|---|---|---|---|
| SWE-Bench Pro, max | 64.8 | 81.3 | | Anthropic system card |
| Terminal-Bench 4.0, max | 39.2 | 70.6 | 66.4 at xhigh | Anthropic system card and launch post |
| Terminal-Bench 4.0, medium | 20.3, $0.68 per task | 28.8, $0.68 per task | | Anthropic launch post |
| OSWorld 2.1, max | 72.4 | 83.9 | | Anthropic launch post |
| OSWorld 2.1, medium | 53.3, $0.13 per task | 66.0, $0.93 per task | | Anthropic launch post |
| ProgramBench, long-context coding | 82.0 | 79.7 | 91.2 | Anthropic system card |
| Long-context recall past 256K tokens | not published | not published | | |
| ExploitBench, share of flags captured, plain arm | 38% | | | Anthropic system card, run in the authors' harness |
| AA Intelligence Index, max | 43 | 56 | | Artificial Analysis, 2026-10-07 |
| AA Intelligence Index, high | 38 | | | Artificial Analysis |
| AA Terminal-Bench 4.0, max | 33 | | | Artificial Analysis |
| AA-Omniscience hallucination rate, max, lower is better | 40 | | | Artificial Analysis |
| AA cost per Intelligence Index task, max | $0.21 | | | Artificial Analysis |

Artificial Analysis has published no Coding Agent Index or long-context
row for Haiku 5.5. Its Haiku run spent about 162K output tokens per index
task at max and about 55K at high.

Haiku 5.5 takes the mechanical rung. Every published row puts it under
Sonnet 5.5, by 8.5 to 12.7 points at medium and by 13 on the Intelligence
Index at max. On Terminal-Bench 4.0 at medium the two cost the same per
task, because long tasks push Haiku's prompts past its 100K-token price
line. The rung takes neither long nor unchecked work. On this repo's
briefs Haiku tied Sonnet at 8% of the cost, as the 2026-10-08 section
below shows.

## Effort

Rule 5 of the review, in the `model-routing-review` skill, lowers a rung's
effort only when a published curve shows the lower level costing at most
half for at most two points less.

Anthropic's Haiku 5.5 launch post plots score and cost per task at all
five efforts. Haiku 5.5 starts at `medium`, the effort Sonnet 5.5 ran at
on this rung.

| Haiku 5.5, benchmark | low | medium | high | xhigh | max |
|---|---|---|---|---|---|
| Terminal-Bench 4.0 | 12.7, $0.42 | 20.3, $0.68 | 24.8, $1.04 | 31.5, $1.75 | 39.2, $2.64 |
| OSWorld 2.1 | 42.0, $0.07 | 53.3, $0.13 | 61.3, $0.18 | 67.6, $0.28 | 72.4, $0.61 |
| Humanity's Last Exam, no tools | 30.9, $0.003 | 35.5, $0.007 | 39.7, $0.02 | 44.1, $0.06 | 45.9, $0.21 |

Low costs 62%, 54%, and 43% of medium on the three rows for 7.6, 11.3,
and 4.6 points less, so no row passes rule 5. High gains 4 to 8 points for
38% to 186% more cost per task. On this repo's briefs high passed the same
checks as medium and took 47% longer, so the rung stays at medium and a
failure climbs to Opus rather than to a higher Haiku effort.

On 2026-09-04 three briefs ran on Opus 5 through the plugin's
`opus-medium` and `opus-xhigh` agents, which pinned Opus 5 until
2026-09-22. Each brief ran once at each effort, in a separate scratch
worktree of this repo. The first brief added a unit test file against a
named function. The second found and fixed a planted bug that failed the
suite. The third answered four questions about the hooks with file and
line references. All six runs passed their check.

Token totals are what Claude Code billed for the three runs at each
effort. They include Claude Code's system prompt and the writing rules the
spawn hook appends. The API-equivalent cost takes 80% of tokens at the
input price and 20% at the output price.

| Opus 5, effort | Tokens, three briefs | Seconds | API-equivalent cost |
|---|---|---|---|
| medium | 128,054 | 71 | $1.15 |
| xhigh | 137,221 | 108 | $1.23 |

Both efforts finished every brief, so these briefs cannot rank accuracy.
At Opus 5.5's prices the same token counts would cost $0.92 at medium and
$0.98 at xhigh. Anthropic reports Opus 5.5 finishing agentic coding tasks
in about half the tokens, which would cut those figures again.

## Why the ladder changed on 2026-11-10, Fable 5.2

On 2026-11-10 Fable 5.2 (`claude-fable-5-2`) took the summoned rung from
Fable 5.1 at the same effort, `xhigh`. Rule 2 decides it. Claude Code's
`claude-api` skill calls Fable 5.2 Anthropic's most capable widely
released model. The orchestrator never picks this rung, so the lower
price is not what moved it. This was not a full review, and the other
three rungs stand as the 2026-10-08 table below gives them. The facts:

- Price. Fable 5.2 lists at 8 / 0.20 / 40 (input, cache hit, output),
  which is 80% of Fable 5.1's 10 / 0.25 / 50 on each price. Against Opus
  5.5's 4 / 0.20 / 20 it costs twice as much on input and output and the
  same on a cache hit. Fable 5.1 is still on Anthropic's price page.
- Effort. Anthropic's Fable 5.2 prompting guide says to start at `high`,
  and that on its internal coding evaluations `xhigh` "raised scores
  slightly and used many more tokens". It publishes no numbers for either
  level, so rule 5 keeps `xhigh`.
- Claude Code. Fable 5.2 needs version 2.1.321 or later. From that
  version the `fable` alias, which the agent file named before, resolves
  to Fable 5.2 everywhere except Claude apps gateway sessions, where it
  resolves to Fable 5. The agent file now pins `claude-fable-5-2` by id,
  as the Opus and Haiku agents pin theirs. On an older build the alias
  ran Fable 5.1, and Anthropic's model page says such a build cannot run
  Fable 5.2. When a `fable-xhigh` dispatch fails with a model error, the
  routing rule sends the brief to `opus-xhigh`.
- Behavior. Anthropic lists four breaking API changes from Fable 5.1. One
  applies to every request. The API rejects a request whose earlier turns
  were edited after the model wrote its thinking. Anthropic's page says
  that changes nothing when Claude Code builds the requests. The other
  three apply to a conversation that switches models, to the older
  computer use tool, and to the advisor tool.
- Scores. This change gathered no benchmark row for Fable 5.2.

## Why the ladder changed on 2026-10-08, Haiku 5.5

Anthropic shipped Haiku 5.5 (`claude-haiku-5-5`) on 2026-10-07. On
2026-10-08 it took the mechanical rung from Sonnet 5.5 at the same
effort, `medium`, and the agent became `haiku-medium`. Sonnet 5.5 has no
retirement date, so rule 1 of the review does not decide it. Rule 3 does,
on this repo's own briefs. The facts:

- Price. Below 100K tokens of prompt, Haiku 5.5 lists at 0.10 / 0.01 /
  0.50 (input, cache hit, output), which is 5%, 10%, and 5% of Sonnet
  5.5's 2 / 0.10 / 10. Past 100K the whole request pays 0.50 / 0.05 /
  2.50, which is 25%, 50%, and 25%. Rule 4 sets the brief cap at that
  line, so `haiku-medium` takes no task that must hold more than 100K
  tokens in view.
- The trial. On 2026-10-07 five briefs ran twice each on three arms, in
  scratch worktrees of this repo, as headless Claude Code sessions with
  the old `sonnet-medium` prompt. The first brief wrote a test file for
  `strip()` in `strip-attribution.py`, checked by a mutation the tests had
  to catch. The second fixed a one-line bug planted in one of the plugin's
  hook scripts, with the failing test named. The third renamed
  `read_mention` and `write_mention` across three hook files. The fourth
  fetched the Claude pricing page into a table. The fifth answered four
  questions about the hooks with file and line references. A separate
  check scored every run.

| Arm | Briefs 1 to 4 passed | Hook questions right | Cost | Seconds |
|---|---|---|---|---|
| Sonnet 5.5, medium | 8 of 8 | 8 of 8 | $1.31 | 199 |
| Haiku 5.5, medium | 8 of 8 | 8 of 8 | $0.10 | 202 |
| Haiku 5.5, high | 8 of 8 | 8 of 8 | $0.12 | 297 |

- What the trial shows. Haiku tied Sonnet on every check at 8% of the
  cost, or 13% counting only the runs where Sonnet's prompt cache was
  already warm. It took two to three times Sonnet's turns and tokens, so
  its faster output bought no wall time. That passes rule 3, which asks
  for half the cost within three points.
- Reports. Haiku's report misstated the work in 4 of its 20 runs, though
  the work itself passed. One report left out the test result the brief
  asked for, and three miscounted or invented edits in the rename. In 3
  runs Haiku ran the writing-voice passes on a Python test file. Sonnet's
  10 reports had no errors, and no run in any arm claimed a check passed
  that had failed. The `haiku-medium` prompt now includes the verification
  paragraph from Anthropic's Haiku 5.5 prompting guide, asks for the
  check's last lines and `git diff --stat` in the report, and tells the
  agent the writing-voice passes skip code.
- Published scores. Every published row puts Haiku 5.5 under Sonnet 5.5,
  as the score table above shows. Anthropic's launch post says the same,
  "Sonnet 5.5 and Opus 5.5 remain better choices for complex agentic
  coding tasks like those measured by Terminal-Bench 4.0". The trial
  briefs all passed on every arm, as the 2026-09-04 briefs did, so they
  cannot rank accuracy. The published rows measure long, open-ended work,
  which the rung never takes.
- Cost per finished task. The rung takes only work a command checks, so
  a Haiku failure costs one `opus-xhigh` retry, about $0.33 at Opus 5.5
  prices from the 2026-09-04 token counts. Haiku saves about $0.06 a
  brief against Sonnet with a warm cache. It stays cheaper per finished
  task unless about one brief in five fails on Haiku that would have
  passed on Sonnet.
- Claude Code. Version 2.1.293 is the first to run Haiku 5.5. It resolves
  the `haiku` alias to Haiku 5.5 on the Anthropic API only, and Bedrock,
  Google Cloud, and Claude Platform on AWS still resolve it to Haiku 4.5.
  The agent pins `claude-haiku-5-5`.
- Refusals. The Haiku 5.5 system card says it "over-refused more than any
  other model we tested", and Haiku 5.5 has no server-side fallback. A
  refusal reaches the orchestrator as an agent that could not finish,
  which escalates to `opus-xhigh` like any other failure.

Each rung of the ladder, with its reason on 2026-10-08:

| Rung | Model, effort | Reason |
|---|---|---|
| mechanical | Haiku 5.5, medium | It tied Sonnet 5.5 on every check of this repo's briefs at 8% of the cost, which passes rule 3, and its brief cap sits at its 100K-token price line |
| default | Opus 5.5, medium | No new Opus shipped and its price did not move |
| escalation | Opus 5.5, xhigh | No new Opus shipped and its price did not move |
| summoned | Fable 5.1, xhigh | Fable 5.1 is still Anthropic's most capable model at its highest list price, so rule 2 keeps it |

## Why the ladder changed on 2026-09-22, Opus 5.5

Anthropic shipped Opus 5.5 (`claude-opus-5-5`) on 2026-09-22 as the
successor to Opus 5, and it took both rungs Opus 5 held, at the same
efforts. Rule 1 of the review decides it, because the vendor's named
successor takes the rung. Rule 3 agrees on its own, since the price fell
and the vendor's numbers rose. The facts:

- Price. Opus 5.5 lists at 4 / 0.20 / 20 (input, cache hit, output)
  against Opus 5's 5 / 0.50 / 25, so 20% less on input and output and 60%
  less on cache hits. Fast mode is 8 / 40. Batch is 2 / 10.
- Effort. The API default is `medium` where Opus 5 defaulted to `high`,
  and the plugin's agents set the effort explicitly, so the change
  reaches neither rung. Anthropic's testing has Opus 5.5 at `medium`
  matching or beating Opus 5 at `high` on multistep coding in a real
  codebase, in fewer steps and with about half the tokens, and `low`
  close behind on several coding evaluations. At a given effort it thinks
  more per turn than Opus 5, most of all at `xhigh` and `max`, so
  `opus-xhigh` turns run longer.
- Behavior. Thinking cannot be turned off, forced tool choice returns an
  error, thinking blocks are bound to the model and the conversation, and
  computer use runs only through the 2026-08-01 toolset. Claude Code
  keeps the conversation prefix intact, so none of those reach a spawned
  agent. The agent files pin `claude-opus-5-5` by id rather than the
  `opus` alias, so a machine on an older Claude Code build that still
  resolves the alias to Opus 5 runs the same model as every other.
- Scores. No independent Opus 5.5 row was published on 2026-09-22. The
  claims above are Anthropic's migration guide's, run in its own harness.

## Open questions

- Fable 5.2 has no row in the score table, which still carries Fable
  5.1's numbers under Fable 5.1's name. The next full review should
  gather Fable 5.2's rows.
- Anthropic's Fable 5.2 prompting guide says `xhigh` gains little over
  `high` for many more tokens, and gives no numbers. Hard briefs run on
  Fable 5.2 at `high` and at `xhigh` would show whether the summoned rung
  should drop a level.
- The long-output note that `route-spawns.py` appends to a Fable dispatch
  comes from the Fable 5.1 prompting guide, and the Fable 5.2 guide has no
  such note. Nobody has checked whether Fable 5.2 still drafts a long
  deliverable in its thinking and then writes it again.
- The Haiku 5.5 trial ran two runs per brief on briefs every arm passed,
  so it cannot rank accuracy. Ten harder mechanical briefs, three runs
  each on `haiku-medium` and on Sonnet 5.5 at medium, would show whether
  the published gap reaches this rung's work.
- Haiku 5.5 misstated its own work in 4 of 20 trial reports. The
  `haiku-medium` prompt now asks for the check's output and `git diff
  --stat`. A rerun of the rename brief would show whether that stops it.
- Nobody has published Haiku 5.5's recall past 256K tokens. The
  100K-token cap keeps the rung well under that, but the cap rests on
  price, not on a recall measurement.
- Opus 5.5 has no independent score in this file and no point-by-point
  effort curve. Anthropic's claim that `medium` beats Opus 5 at `high` in
  half the tokens is the whole case for keeping `medium`. The three
  2026-09-04 briefs in the Effort section, rerun on Opus 5.5 at `medium`
  and at `xhigh`, would give the first measured token counts for Opus 5.5
  on this repo's work.

## Sources

- Anthropic prices, https://platform.claude.com/docs/en/about-claude/pricing,
  checked 2026-10-08, and the two Fable rows again on 2026-11-10
- Fable 5.2 price and breaking changes, https://platform.claude.com/docs/en/models/fable-5-2/whats-new-fable-5-2
- Fable 5.2 prompting guide, https://platform.claude.com/docs/en/build-with-claude/prompt-engineering/prompting-claude-fable-5-2
- Haiku 5.5 launch post and effort charts, https://www.anthropic.com/claude-haiku-5-5
- Haiku 5.5 system card, https://www.anthropic.com/document/claude-haiku-5-5-system-card
- Haiku 5.5 prompting guide, https://platform.claude.com/docs/en/build-with-claude/prompt-engineering/prompting-claude-haiku-5-5
- Haiku 5.5 in Claude Code, https://code.claude.com/docs/en/model-config
- Fable 5.2 in Claude Code and the `fable` alias, the same page, read
  2026-11-10
- Artificial Analysis on Haiku 5.5, https://artificialanalysis.ai/articles/claude-haiku-5-5
- Sonnet 5.5 on Artificial Analysis, https://artificialanalysis.ai/models/claude-sonnet-5-5
- The Haiku 5.5 trial, five briefs run 2026-10-07 in this session's
  scratch worktrees, results in the 2026-10-08 section above
- Opus 5.5 prices, effort default, and the `medium` against `high`
  claims, Anthropic's Opus 5.5 migration guide as shipped in Claude
  Code's `claude-api` skill, read 2026-09-22
- Arena.ai ranks, including the Image-to-WebDev Elo,
  https://x.com/arena/status/2081848778324320354 and
  https://x.com/arena/status/2083596490539511856
- Artificial Analysis index snapshot, https://benchlm.ai/benchmarks/artificialanalysis
