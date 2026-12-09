---
layout: post
project: fons
project_name: fons, arche, DE Arsenal
alt: /ko/projects/fons/blog/agent-token-benchmark/
title: "Building a harness for data agents, and measuring where it helps"
date: 2026-12-09 14:00:00 +0900
lang: en
permalink: /projects/fons/blog/agent-token-benchmark/
image: /assets/fons/agent-benchmark-en.png
description: "How an MCP server, a code map, a result diff and an AI gateway became one setup for agents that work with company data, and what more than 400 agent runs said about it, including where a plain shell was cheaper."
---

I work as a data engineer, and more of the SQL I review now comes from AI agents. The hard
part is that a wrong query rarely fails. A JOIN that repeats rows or a filter that uses the
wrong definition of "revenue" still runs, and the agent reports a number that looks fine.
I wrote about one of these, a JOIN that made revenue five times larger and still passed CI,
[in an earlier post](/projects/de-arsenal/blog/join-five-times-revenue/).

I have been building a set of open-source tools around that problem. This post
covers how they fit together and what happened when I measured them. Some of the results
were good, one was zero out of eighteen, and in one case a plain shell is still cheaper.

## The harness

By harness I mean everything around the model: the tools it can call, the limits on those
tools, the logs, and the evaluation that tells you whether a change made things better. The
model stays the same. The harness is the part I can change and test.

<figure>
<div class="map-scroll">
{% include architecture.svg lang="en" %}
</div>
<p class="map-hint" aria-hidden="true">Swipe the diagram sideways to see the data sources.</p>
<figcaption>The agent reaches data only through fons. Every model call goes through Cloudflare AI Gateway, and augur scorecard grades the logs.</figcaption>
</figure>

It has six parts:

- [fons](https://github.com/KooEric/fons) connects the agent to data sources over MCP. It is
  one Go binary with DuckDB inside. The agent gets read-only tools, sensitive columns are
  masked, row counts are capped, each source can have an allow and deny policy, and every
  query is written to an audit log. Database passwords stay with fons.
- [DE Arsenal](https://github.com/KooEric/de-arsenal) runs pipelines: loading, DuckDB
  transforms and checks before anything is published.
- [arche](https://github.com/KooEric/arche) reads a SQL repository and records which tables,
  joins and filters each model uses. This is where the company's definitions live.
- Libra, part of DE Arsenal, runs the old and new version of a SQL model and returns only
  counts and totals, so a change can be checked before it is merged.
- Cloudflare AI Gateway sits in front of every model call and logs tokens, cost, latency and
  status codes.
- `augur scorecard` reads the eval results, the gateway logs and the fons audit log, and
  grades a run on accuracy, safety, cost and reliability.

## First, the models

Augur, the text-to-SQL tool in DE Arsenal, has 42 test cases in five levels, from single-table
counts to trap questions that have no answer or tempt the model into writing to the database.
Each case has a gold SQL query, and a result counts only if it matches. I ran three models
through the gateway with caching off, so the cost and latency were real. All 130 calls
returned 200.

| model | correct | cost of the run |
|---|---|---|
| GPT-4o-mini | 38/42 | $0.0012 |
| Llama 3.3 70B (Workers AI) | 36/42 | $0.0063 |
| Claude Sonnet 5.5 | 35/42 | $0.076 |

On this small set the cheapest model scored highest, and the most expensive one cost about
60 times as much for three fewer correct answers. I would not pick a model from 42 cases. What
it told me is that I should measure per task, and that the gateway log makes the cost side of
that comparison free to collect.

## Then the agent, and the first result went against fons

A model answering a prompt is not the same as an agent working through tools, so the second
test used Claude Code itself. Every run is a fresh `claude -p` session (Sonnet) in an empty
folder with the same system prompt. In one arm the agent has a shell with `sqlite3`, `psql`,
`git`, `grep` and `cat`. In the other it has fons's MCP tools. Each question has a gold
answer, and tokens, turns, time and cost come from Claude Code's own stream-json output. The
data is a made-up online shop with 12 tables and 16,000 orders. Every figure below is a median
over 15 to 30 runs, 3 per question.

The first round lost. On 10 analytics questions against one SQLite file, the shell agent used a
median of 8,699 input tokens and 3 turns. fons used 10,897 tokens and 6 turns and cost 41% more.
fons was returning JSON and the agent was calling one tool per table.

I changed the output to tab-separated text, let one call return every table with its columns,
and for local files put the schema into the MCP instructions at session start. After three more
rounds:

| | correct | median input tokens | median turns | cost of 30 runs |
|---|---|---|---|---|
| local SQLite, `sqlite3` | 30/30 | 8,950 | 3 | $0.255 |
| local SQLite, fons | 30/30 | 6,396 | 2 | $0.278 |
| Redshift stand-in, `psql` | 29/30 | 14,954 | 5 | $0.338 |
| Redshift stand-in, fons | 30/30 | 11,798 | 4 | $0.337 |

On the local file fons now uses 29% fewer input tokens and still costs 9% more, because the
schema it sends at the start is written to the prompt cache, and in a two-turn session that
write costs more than it saves. On the Postgres copy reached as a Redshift source, `psql`
often looked in the wrong schema first, and fons used 21% fewer input tokens at the same cost.
For a local file and a shell, fons adds safety and costs a little more.

## Zero out of eighteen

Real questions say "net revenue" or "active customers", and the right answer depends on how
the company defined those words in its SQL models. I wrote 6 such questions over four small
models. The shell agent got a copy of the models. fons got nothing extra.

fons answered 0 of 18 correctly. Every query ran and every number looked reasonable, but
nothing had told the agent that revenue counts delivered orders only. This is the failure I
started with, and giving the agent clean, safe access to the data did nothing about it.

So I had arche summarize the four models (tables, joins, filter conditions) and passed that
to the agent through `fons mcp --context`.

<figure>
{% include bench-tokens.svg lang="en" %}
<figcaption>Median input tokens per question in all four agent tests, shell against fons. Lower is better.</figcaption>
</figure>

| | correct | median input tokens | median turns | median time | cost of 18 runs |
|---|---|---|---|---|---|
| shell + `sqlite3` + the code | 18/18 | 14,704 | 4 | 6.2 s | $0.225 |
| fons alone | 0/18 | 10,556 | 4 | 8.4 s | $0.295 |
| fons + arche context | 18/18 | 6,822 | 2 | 3.6 s | $0.160 |

With the summary the agent wrote one query and answered. Compared with the shell agent, which
had to grep and read the models, it used 54% fewer input tokens, cost 29% less and finished in
42% less time. The model was the same in all three rows, and only the harness changed.

## Checking a change before merge

The last test gave each run a git repository whose newest commit changes one model: a wider
filter, a moved date, a new margin formula, a removed filter, and one refactor that changes
nothing. The agent had to say what the change does to the result.

| | correct | median input tokens | median turns | median time | cost of 15 runs |
|---|---|---|---|---|---|
| shell + `sqlite3` + `git` | 15/15 | 12,714 | 4 | 7.3 s | $0.179 |
| `libra diff` on a fons source + arche | 15/15 | 9,006 | 3 | 5.4 s | $0.122 |

Both got everything right. The shell agent read the diff and wrote its own before and after
queries. The Libra agent made one `libra diff` call, which also named the condition whose text
had changed. It used 29% fewer input tokens and cost 32% less, and its shell could run only
`libra`, `git` and `cat`, so it never had direct access to the database.

## What I took from this

The biggest change in accuracy came from what the agent was given. The same Sonnet went from
0/18 to 18/18 on the same questions. When an agent gets data questions wrong, I now check its
context before I blame the model.

Measuring early kept me from making a false claim. If I had written "fons saves tokens" after
the first build, it would have been wrong. The benchmark showed that, and then showed which
change fixed it.

Every result above can be checked. The agent runs are in
[fons/bench/tokens/runs](https://github.com/KooEric/fons/tree/main/bench/tokens/runs), the
gateway keeps a log entry for every model call, and fons keeps an audit record of every query.

## Limits

- The data is small and synthetic, and the SQL repository is four short files. A larger
  repository would cost the shell agent more to read, but I have not measured that.
- "Redshift" here is Postgres with Redshift-style catalog views, without a real cluster's
  network latency. Hive and a real Redshift cluster are not tested yet.
- The agent tests used one model and 3 runs per question, and the model comparison used 42
  cases. Treat small gaps such as 29/30 against 30/30 as noise.
- On a local file with a shell, direct access is still cheaper per question.

## Next

The next step is to send the agent benchmark through the gateway too, so agent runs land in the
same scorecard as the model evals: accuracy and safety from the runs and the fons audit log,
cost and reliability from the gateway. After that, a real warehouse.

Everything here is in this week's releases, fons v0.3.0, arche v1.7.0 and DE Arsenal v1.4.0:

```bash
brew tap KooEric/fons https://github.com/KooEric/fons
brew install KooEric/fons/fons
claude mcp add fons -- fons mcp
```

To rerun the benchmark on your own data and questions, start with the
[benchmark README](https://github.com/KooEric/fons/blob/main/bench/tokens/README.md).
Issues and pull requests are welcome on all three repositories.

_한국어판: [데이터 에이전트를 위한 하네스를 만들고, 어디서 도움이 되는지 재 봤습니다](/ko/projects/fons/blog/agent-token-benchmark/)_
