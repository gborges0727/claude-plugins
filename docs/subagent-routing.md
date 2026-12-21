# Subagent routing

How the orchestrating session picks a subagent, and the cost reasoning
behind the ladder. The rule itself lives in the output style's Subagents
section, `plugins/gborges-standard/output-styles/plain-english.md`. This
file holds the why, so the rule can stay short.

Prices and published numbers below are from Anthropic's API pricing, its
cost guidance, its Fable 5.1 prompting guide, and its Opus 5.5 migration
guide as of 2026-09-22. The prices were checked again on 2026-12-21. Haiku 5.5's
published numbers are from Anthropic's launch post and system card of
2026-10-07. The Fable 5.2 effort guidance is from Anthropic's prompting
guide on 2026-11-10. The Opus 5.6 and Sonnet 5.6 numbers are from
Artificial Analysis's Coding Agent Index, which runs the models inside
Claude Code, and from Anthropic's launch post, both read on 2026-12-21.

## The five agents

| Agent | Model | Effort | Takes |
|---|---|---|---|
| `haiku-medium` | Haiku 5.5 | medium | An edit or a run whose brief names the exact change and a command that checks it. Parallel copies of one such task across files. Fetching a named doc page outside the codebase. Never a task that must hold more than 100K tokens in view |
| `sonnet-medium` | Sonnet 5.6 | medium | Code written to a settled design, when the brief names existing tests that would catch a wrong result. A `haiku-medium` task that must hold more than 100K tokens in view |
| `opus-medium` | Opus 5.6 | medium | The default. The floor for any task that reads code to reach a conclusion. A task that failed once on `sonnet-medium` |
| `opus-xhigh` | Opus 5.6 | xhigh | A task that failed once on `haiku-medium` or `opus-medium`. A task that is one dependent chain the orchestrator cannot split. The stand-in for Fable on an account without it |
| `fable-xhigh` | Fable 5.2 | xhigh | Only when the user's message names Fable |

Each name states its model and effort so the orchestrator sees the cost of
a dispatch in the name it types.

`haiku-medium` replaced the Sonnet 5.5 agent at medium effort on
2026-10-08. The trial and the published numbers behind the move are in
`docs/model-routing.md`, under "Why the ladder changed on 2026-10-08".
`sonnet-medium` came back on 2026-12-21 with Sonnet 5.6 and a different
job, which "Why Sonnet writes code that tests check" below explains.

## Prices

| Model | Input, $ per million tokens | Cache hit, $ per million tokens | Output, $ per million tokens | Against Opus 5.6 (input, cache hit, output) |
|---|---|---|---|---|
| Haiku 5.5, prompt up to 100K tokens | 0.10 | 0.01 | 0.50 | 2.5%, 5%, 2.5% |
| Haiku 5.5, prompt over 100K tokens | 0.50 | 0.05 | 2.50 | 12.5%, 25%, 12.5% |
| Sonnet 5.6 | 2 | 0.10 | 10 | 50%, 50%, 50% |
| Opus 5.6 | 4 | 0.20 | 20 | 100%, 100%, 100% |
| Fable 5.2 | 8 | 0.20 | 40 | 200%, 100%, 200% |

Opus 5.6 and Sonnet 5.6 shipped on 2026-12-21 at the prices of Opus 5.5
and Sonnet 5.5. Opus 5.6 prices a cache hit at 5% of its input price and
Fable 5.2 at 2.5%, so a cache hit costs the same on both.

A subagent that reads many files sends its whole context back on every turn, and after the first turn most of
that input is cache hits. So a long dispatch on Fable costs between 100%
and 200% of what the same tokens cost on Opus 5.6. Nobody has measured
what share of a real dispatch's tokens are cache hits, so nobody knows
where in that range a real dispatch falls.

Haiku 5.5 bills a whole request at its higher row once the prompt passes
100K tokens, and that row costs five times the lower one. A subagent's
prompt grows with every file it reads, so `haiku-medium` takes no task that
must hold more than 100K tokens in view. Below 100K tokens a Haiku cache
hit costs 5% of an Opus 5.6 cache hit, and a Sonnet 5.6 cache hit costs
half of one. A task past 100K tokens goes to `sonnet-medium`, whose price
does not rise with the prompt's size.

Per-token price is an input to the analysis, not the ranking. The ranking
is cost per finished task, which counts the retry a cheap failure causes
and the orchestrator tokens spent writing the brief again.

## Why Opus at medium is the default

Anthropic's coding runs on Opus 5 put the effort curve like this. At
`medium`, Opus 5 gave up about 2 points of pass rate for half the cost of
its default (`high`). At `low` it gave up about 8 points for a quarter of
the cost. Two points is the price of halving the bill, and eight points is
not, so `medium` became the default and `low` appears nowhere in the
ladder.

On research and knowledge work the curve was nearly flat. `medium` matched
the default's accuracy at 70% to 85% of its cost across four benchmarks,
so nothing there argued for a higher default either.

Opus 5.5 keeps `medium` for a stronger reason. Anthropic's migration guide
sets `medium` as the API default on Opus 5.5 (Opus 5 defaulted to `high`),
and its testing has Opus 5.5 at `medium` matching or beating Opus 5 at
`high` on multistep coding in a real codebase, in fewer steps and with
about half the tokens. The same guide says `low` comes close on several
coding evaluations at much lower cost, and that at a given level Opus 5.5
thinks more per turn than Opus 5, most of all at `xhigh` and `max`. So
`opus-xhigh` turns run longer than they did on Opus 5.

Opus 5.6 keeps `medium` too, and it has full curves. Inside Claude Code it
scores 57.5 at `low`, 57.6 at `medium`, 58.7 at `high`, and 59.7 at
`xhigh`, for $1.56, $1.64, $2.06, and $3.11 per task. `low` would save 5%,
and it checks its own work less. `high` costs 26% more for 1 point.

## Why Haiku and Sonnet stay out of code investigation

Older Sonnet models reached wrong conclusions investigating codebases in
this user's own sessions more than once. Sonnet 5.6 is better but still
behind Opus. On SWE-Atlas-QnA, a test of questions about a codebase, it
scores 51.3 at `medium` against 57.3 for Opus 5.6.

Haiku 5.5 is no safer here. Its system card reports more hallucination
than the other Claude models current in October 2026, and
Anthropic's audit rates its instruction following "similar to or slightly
worse than Claude Sonnet 5.5". A wrong conclusion is the most expensive
failure a subagent can produce, because nothing downstream catches it and
the orchestrator builds on it. Anthropic's guidance says the same thing in
general terms. Price models on the hardest tenth of the work, because the
tasks a cheap model fails decide the bill. On one twenty-problem research
run two problems carried 43% of the spend.

So `haiku-medium` and `sonnet-medium` take only work whose result a command
can check. A test suite, a build, or a diff that applies is a checker that
costs no judgment. Code investigation has no such checker, and it goes to
Opus or higher.

## Why Sonnet writes code that tests check

A Sonnet 5.6 attempt at `medium` costs $0.66 inside Claude Code, against
$1.64 for Opus 5.6 at `medium`. Sonnet scores 7 points lower on the same
index, so it only saves money when something catches its failures and Opus
retries them. If every failure is caught, Sonnet first costs less on
average as long as Sonnet passes about 40% of its briefs. At an 80% pass
rate it costs 40% less.

That is why the brief must name existing tests. Tests the agent writes
itself can share its misreading of the brief, so they do not count. The
design must also be settled before the brief goes out, because no test
reports a poor design choice.

`sonnet-medium` replaces `opus-medium` for this work only. Raising Sonnet to
`xhigh` would tie Opus at `medium` on score and cost inside Claude Code and
take 62% longer, so there is no `sonnet-xhigh`.

## Why the ladder escalates instead of starting high

In Anthropic's coding runs, running every task at `low` and re-running
only the failures at the default passed 93% of tasks for about $0.70 per
task. Running everything at the default passed 91.7% for $1.39. Starting at
`medium` and escalating failures passed about 94% for $0.95. Escalating
after a failed check beats picking the strong setting up front, as long as
the task carries a failure signal.

The ladder here keeps three brakes so escalation stays rare:

- Only a failed check named in the brief, or the agent's own report that
  it could not finish, triggers a step. The orchestrator's opinion of the
  result does not.
- Before escalating, the orchestrator rereads the failure for a bad brief
  (wrong file, missing constraint, a request the repo cannot satisfy) and
  re-runs the fixed brief on the same agent. Most first failures on
  mechanical work are spec failures.
- A task escalates once. A failed `sonnet-medium` task goes to
  `opus-medium`, and a failed `haiku-medium` or `opus-medium` task goes to
  `opus-xhigh`. A second failure goes back to the user,
  because two failures in a row on checkable work usually mean the brief is
  wrong, not the model.

The escalated brief is the same brief plus the exact failure output. A
summary of what the first agent tried steers the stronger model into the
same dead end.

## Why there is no Haiku at a higher effort

Anthropic's guidance is to sweep effort on the current model before
dropping a tier, and it reports that the larger model at lower effort often
wins on cost per task. Fable 5 at `low` beat Sonnet 5 on a deep-research
benchmark while costing about 10% less per task.

On this repo's briefs, Haiku 5.5 at `high` passed the same ten checks as
at `medium`, took 47% longer, and once left the test result out of its
report. Anthropic's prompting guide says Haiku 5.5 at `low` and `medium`
sometimes reports a change as done without running a check. The agent's
prompt includes Anthropic's fix for that, and no run in the trial skipped a
check. A second Haiku agent would make every dispatch a harder choice. The
model
step is the one the published numbers say moves accuracy, so a failed
Haiku task goes to `opus-xhigh`, not to Haiku at a higher effort.

## Why Fable is user-only

Fable 5.2 costs twice what Opus 5.6 costs on uncached input and on
output, and on a coding subset Opus 5 matched Fable 5 (91.7% against
91.3%) at about 60% of its cost. Those are Opus 5 and Fable 5 numbers, and
Opus 5.5 at `medium` beats Opus 5 at `high` in Anthropic's own testing at
a lower price, so the gap Fable has to justify grew. Opus 5.6 widened it
again. Inside Claude Code it scores 57.6 at `medium` for $1.64 per task,
and Fable 5.2 scores 58.5 at `xhigh` for $15.47. Fable is still better at
questions about a codebase, 62.1 against 57.3 on SWE-Atlas-QnA.

Anthropic's Fable 5.1 prompting guide says the 5.1 gains over Fable 5 are largest at the higher effort levels,
that 5.1 at `medium` roughly matches Fable 5 at lower cost, and that 5.1
at `low` is often competitive with Opus and Sonnet on cost per task while
scoring higher. None of that is measured on this user's briefs.

The same guide says 5.1 at `low` calls search and retrieval tools less
often and answers from memory instead. On a code investigation that is a
wrong conclusion nobody catches, the failure that keeps Haiku and Sonnet out
of that work. So a `fable-low` or `fable-medium` rung waits on a measurement
against `opus-medium` on real briefs, and the rule stands until then.

The agent moved to Fable 5.2 (`claude-fable-5-2`) on 2026-11-10 and kept
its effort. Anthropic's Fable 5.2 prompting guide says to start at `high`,
where "most of the gain in capability is already present". It says that on
Anthropic's internal coding evaluations `xhigh` "raised scores slightly
and used many more tokens", and that 5.2 at `low` scored close to 5.1 at
higher effort levels. The guide gives no numbers for any of that, so a
`fable-high` agent waits on the same kind of measurement.

The orchestrator judging a task "hard enough for Fable" is the guess that
spends the most money when wrong, so no judgment is allowed. Cheaper cache
hits do not change that, because the guess is about which task deserves
the model, not about the per-token price. The user names Fable in their
message, in any form (fable, fable xhigh, an @-mention), and a hook refuses
every dispatch that did not follow such a message. The rule stops the
orchestrator from choosing Fable. It does not make the user type the full
agent name.

## What the dispatch history says

Across 34 sessions on this user's desktop, 242 subagent calls went out.
188 (78%) went to the old `default-agent`, 22 to Explore, 20 to the
built-in general-purpose agent, and the rest to one-off types. Only 11
calls passed a `model` override, all of them `opus`.

A keyword pass over the 188 `default-agent` briefs splits them as 102
edits (54%), 72 investigations (38%), 6 runs (3%), 1 doc fetch, and 7
unclassified. The median brief runs 2,763 characters.

So `haiku-medium` covers at most the 54% of edits that carry a command
check, and the 38% that investigate code stay on Opus by rule. The edits
that are too large or too open for Haiku but have tests go to
`sonnet-medium`. Nobody has measured how the 54% splits between the two.

Against per-token price, moving every eligible edit from Opus to Haiku 5.5
cuts those dispatches' cost by 97.5%. Haiku spent two to three times Sonnet's
tokens on this repo's briefs, and some of its runs will fail and escalate,
so the true saving on that slice sits below 97.5% and above zero until it
is measured on real briefs. On the five trial briefs Haiku cost 8% of what
Sonnet 5.5 cost.

## The setup file

`~/.claude/gborges-standard.json` holds one per-machine switch:

```json
{"fable": true}
```

`fable` false makes the dispatch hook rewrite `fable-xhigh` to
`opus-xhigh`, so an account without Fable never pays for a failed call.
A missing file means Fable on.

`/gborges-standard:setup` asks whether the account can run Fable and
writes the answer to the file.
`plugins/gborges-standard/scripts/setup.sh --fable off` writes it with no
model turn, which is the form a cloud environment's setup script can call.

## The hooks

`hooks/route-spawns.py` runs before every Agent dispatch, including the
ones a skill or a forked agent makes. It rewrites an unpinned type
(`general-purpose`, `claude`, `default-agent`, or none) to `opus-medium`,
so a built-in skill's spawns land on the default instead of the session's
model. It refuses a `fork` on a Fable session, since a fork copies the
whole transcript onto the session's model, with a reason that tells the
orchestrator to send the task to `opus-medium` with a brief. The fork
passes on any other session, and on Fable when the user's latest message
used the word fork or the session's model cannot be read from the
transcript.

The same hook refuses a `fable-xhigh` dispatch
unless the latest user message named the agent, with a reason that points
the orchestrator at `opus-xhigh`. When the setup file says Fable is off,
it rewrites the dispatch to `opus-xhigh` instead. It then appends the
writing rules, and on a spawn that does go to Fable it also appends
Anthropic's long-output note, which tells Fable at xhigh to write a long
deliverable once instead of drafting it in thinking and again as the reply.

`hooks/remind-writing-rules.py` runs on every user message. It records
whether the message named Fable, and whether it used the
word fork, in two per-session state files under
`~/.claude/gborges-standard/state/`.

`tests/test_hooks.py` covers both hooks and runs in CI.
