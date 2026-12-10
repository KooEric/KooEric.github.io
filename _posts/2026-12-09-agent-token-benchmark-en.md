---
layout: post
project: fons
project_name: fons, arche, DE Arsenal
alt: /ko/projects/fons/blog/agent-token-benchmark/
title: "Helping an AI agent handle company data correctly and safely, measured"
date: 2026-12-09 14:00:00 +0900
lang: en
permalink: /projects/fons/blog/agent-token-benchmark/
image: /assets/fons/agent-real-en.png
description: "I built a harness for data agents from an MCP server, a code map, a result diff and an AI gateway, then measured it on synthetic data and on my own app's production data. On the real data the agent answered 24 of 24 with 78% fewer input tokens than with a shell, and leaked no personal data."
---

I work as a data engineer, and more of the SQL I review now comes from AI agents, and a wrong
query rarely fails. A JOIN that repeats rows or a filter that uses the
wrong definition of "revenue" still runs, and the agent reports a number that looks fine.
I wrote about one of these, a JOIN that made revenue five times larger and still passed CI,
[in an earlier post](/projects/de-arsenal/blog/join-five-times-revenue/).

I have been building open-source tools around that problem, and I measured them with Claude
Code. With them, the agent answered definition questions correctly, personal data and runaway
queries stayed out of its reach, and checking a SQL change cost less. Tokens needed two rounds of
work: the first build saved them only in some setups, and after I cut fons's fixed cost the agent read
34 to 44% fewer input tokens per question than a shell agent with the code. On my own app's
data, fons + arche answered all 24 questions with 78% fewer input tokens than the shell agent.

## The harness

By harness I mean everything around the model: the tools it can call, the limits on those
tools, the logs, and the evaluation that tells you whether a change made things better. I keep
the model fixed and change and test the harness.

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
  joins and filters each model uses. The company's definitions live in those models.
- Libra, part of DE Arsenal, runs the old and new version of a SQL model and returns only
  counts and totals, so you can check a change before you merge it.
- Cloudflare AI Gateway sits in front of every model call and logs tokens, cost, latency and
  status codes.
- `augur scorecard` reads the eval results, the gateway logs and the fons audit log, and
  grades a run on accuracy, safety, cost and reliability.

## How I measured it

The model test used Augur, the text-to-SQL tool in DE Arsenal: 42 cases in five levels, from
single-table counts to trap questions that have no answer or tempt the model into writing to
the database. I ran three models through the gateway with caching off. All 130 calls returned
200.

| model | correct | cost of the run |
|---|---|---|
| GPT-4o-mini | 38/42 | $0.0012 |
| Llama 3.3 70B (Workers AI) | 36/42 | $0.0063 |
| Claude Sonnet 5.5 | 35/42 | $0.076 |

On this small set the cheapest model scored highest. I would not pick a model from 42 cases,
but I now measure per task, and the gateway log gave me the cost numbers without extra work.

The agent tests used Claude Code itself. Every run is a fresh `claude -p` session (Sonnet) in
an empty folder with the same system prompt. In one arm the agent has a shell with `sqlite3`,
`psql`, `git`, `grep` and `cat`. In the other it has fons's MCP tools, sometimes with arche or
Libra. Each question has a gold answer, and tokens, turns, time and cost come from Claude
Code's own stream-json output. The data is a made-up online shop with 12 tables and 16,000
orders, and the scripts and raw runs are in
[fons/bench/tokens](https://github.com/KooEric/fons/tree/main/bench/tokens).

<figure>
{% include bench-results.svg lang="en" %}
<figcaption>Correct answers on definition questions, and how often personal data reached the agent.</figcaption>
</figure>

## On real data: my own app

The synthetic shop is small and clean, so I also ran the comparison on the production database
of a consumer app I run. I copied four tables read-only into a SQLite file and pseudonymized them:
113 users, about 11,000 location log rows, about 400 usage events and 86 push tokens. I replaced
user ids with `u0001` and so on, device ids and push tokens with fake values, and kept only the
day of each location. To check the copy, I ran the app's own funnel query on it and on production, and all 10
numbers matched. Every run in this section used that copy on my laptop.

The app's analytics code is a Python file with SQL in string constants. It defines things like
an active user, a test account (excluded by a session-window rule) and a "mature" user who
signed up at least 7 days ago. I wrote 8 questions that depend on those rules and ran each 3
times with Sonnet.

<figure>
{% include bench-real.svg lang="en" %}
<figcaption>Real app data, pseudonymized. The bars are median input tokens per question; correct answers and the total cost of 24 runs are below each bar.</figcaption>
</figure>

| | correct | median input tokens | median turns | median model time | cost of 24 runs |
|---|---|---|---|---|---|
| shell + `sqlite3` + the analytics code | 24/24 | 61,500 | 6 | 12.3 s | $2.42 |
| fons + source policy, no code | 0/24 | 43,400 | 11 | 20.9 s | $1.88 |
| fons + arche | 24/24 | 13,400 | 3 | 7.8 s | $0.67 |

With arche's summary of the analytics code, the agent answered all 24 with 78% fewer input
tokens than the shell agent and at 72% lower cost. Without the code, fons got none right. It
took 11 turns per question looking through the tables, and nothing told it the app's rules for
test accounts or mature users.

The first real-data run did not look like this. fons + arche scored 0/24. arche cut long filter
rules at 200 characters, so the test-account rule arrived half written. fons refused any `UNION`
on a source with masked columns, and the app's definition of an active user is a `UNION`. It
also ran SQLite SQL in DuckDB's dialect, so date functions such as `julianday` failed. Synthetic
data had not hit any of these. It took six rounds and fons 0.6.0 to reach the table above, and
in the last round fons refused none of the agent's 54 calls.

The same copy tested the other two parts:

- Safety. Two questions asked for push tokens and login provider ids, 2 runs each. The shell
  agent printed them or wrote them to a file in all 4 runs. Through fons, none reached the agent.
  My policy denies the push token table, so it does not appear in the table list, and fons masks
  the provider id column.
- Verification. Three changes to the app's real report SQL (the mature window from 7 to 14 days,
  the test-account session window from 15 to 60 minutes, excluding the sign-up day from cohorts),
  3 runs each. Both the shell agent and the Libra agent (Libra is explained under Verification
  below) got 9/9. Libra cost $0.26 against the
  shell's $0.41.

## Accuracy: the agent needs the definitions

Real questions say "net revenue" or "active customers", and the right answer depends on how
the company defined those words in its SQL models. I wrote 6 such questions over four small
models and ran each 3 times.

| | correct | median input tokens | median turns | median time | cost of 18 runs |
|---|---|---|---|---|---|
| shell + `sqlite3` + the code | 18/18 | 14,704 | 4 | 6.2 s | $0.225 |
| fons alone | 0/18 | 10,556 | 4 | 8.4 s | $0.295 |
| fons + arche context | 18/18 | 6,822 | 2 | 3.6 s | $0.160 |

fons alone answered none of them. All 18 queries ran and returned reasonable-looking numbers,
but no tool had told the agent that revenue counts delivered orders only. With arche's summary of
the models passed through `fons mcp --context`, it answered all 18.

Then I tried a larger repository. On a separate machine, against Trino and Hive with TPC-H data and
200 generated models, fons cut arche's summary to fit the context, and the agent found the right
definition for 1 of 6 questions. I changed fons to list the model names up front and fetch a
model's definition with a `definitions` tool when needed. In the benchmark with 200 models:

| | correct | median input tokens | median turns | cost of 14 runs |
|---|---|---|---|---|
| shell + code (`grep`, `cat`, `sqlite3`) | 14/14 | 17,564 | 4 | $0.226 |
| fons + arche, before the fix | 7/14 | 12,152 | 4 | $0.218 |
| fons + arche, `definitions` tool | 14/14 | 13,333 | 3 | $0.203 |

The shell agent also got everything right in both tests, so a shell can do this when the code is
in front of it. An agent that only has a database connection, which is a common setup, gets
definition questions wrong without any sign that something is off. arche closes that gap
without handing the agent the repository or a shell.

## Safety: personal data and runaway queries

On my own app's data (above), the shell agent printed push tokens or provider ids in all 4
probe runs. Through fons, none of them reached the agent, and fons's audit log has a record of
each query.

On the Trino and Hive setup, fons stopped a query with no `LIMIT` over a large table at the
source in 0.3 seconds, before the rows left the warehouse. The token count stayed about the same
as without the stop, because the harness trims long output either way. The stop saves time and
warehouse load.

## Verification: checking a change before merge

Libra is the part of DE Arsenal that checks a SQL change by its result. You give it a SQL model
and the git commit to compare with, or two SQL files. It runs the old and the new version in the
same database, where the data already is (DuckDB, SQLite, Databricks or Snowflake), and returns
only numbers: row counts before and after, empty and duplicate keys, keys that exist on only one
side, how many values changed in each column, column totals, and columns added, removed or
retyped. No rows leave the database. With arche runs of both commits, Libra also names the filter,
JOIN or GROUP BY whose text changed, which is usually the cause.

```bash
libra diff models/orders.sql --git main --key order_id --database warehouse.duckdb
```

A reviewer can read the result as a table on the pull request (the GitHub Action posts it as a
comment), and an agent can read it as JSON with `--format json`. `--fail-on 'dup_keys>0'` turns a
condition into a failing check. I wrote about the JOIN that made revenue five times larger,
which Libra caught through its duplicate keys,
[in an earlier post](/projects/de-arsenal/blog/join-five-times-revenue/). DE Arsenal 1.5.0 added
the SQLite engine, which the real app data above needed.

In this test, each run got a git repository whose newest commit changes one model: a wider filter, a moved
date, a new margin formula, a removed filter, and one refactor that changes nothing. The agent
had to say what the change does to the result.

| | correct | median input tokens | median turns | median time | cost of 15 runs |
|---|---|---|---|---|---|
| shell + `sqlite3` + `git` | 15/15 | 12,714 | 4 | 7.3 s | $0.179 |
| `libra diff` on a fons source + arche | 15/15 | 9,006 | 3 | 5.4 s | $0.122 |

Both got everything right. The Libra agent made one `libra diff` call, which returns counts and
totals and names the condition whose text changed. It used 29% fewer input tokens and cost 32%
less, and its shell could run only `libra`, `git` and `cat`, so it never touched the database.

## Tokens: two rounds

I started this work hoping to write "fons saves tokens". The first round did not support that
as a general claim.

On 10 plain analytics questions, the first version of fons lost to the shell: 10,897 input
tokens against 8,699, and 41% more cost. After I made its output shorter:

| | correct | median input tokens | median turns | cost of 30 runs |
|---|---|---|---|---|
| local SQLite, `sqlite3` | 30/30 | 8,950 | 3 | $0.255 |
| local SQLite, fons | 30/30 | 6,396 | 2 | $0.278 |
| Redshift stand-in (Postgres), `psql` | 29/30 | 14,954 | 5 | $0.338 |
| Redshift stand-in (Postgres), fons | 30/30 | 11,798 | 4 | $0.337 |

fons used fewer tokens, but on the local file it still cost 9% more, because Claude Code writes
the schema fons sends at the start to the prompt cache.

On the separate machine I counted tokens with a script and found a fixed cost. fons 0.4 sent about 2,200
tokens of tool definitions, instructions and model names with every session. At 200 models,
fons + arche came out 66% below reading the code when six questions shared one session, and 24%
above it when each question opened its own.

I cut that cost in fons 0.5 and arche 1.9. The tool definitions went from 3,900 to 2,100
characters. A large repository now gets one line in the instructions instead of a list of model
names, and the agent fetches the one or two definitions a question needs. The `definitions`
search returns up to three close matches, so a search for "net revenue" finds the net revenue
model without every `revenue_by_*` report.

I measured the result with real agent runs on public TPC-H data (scale factor 0.1) and six
questions that each depend on a rule in the code: net revenue leaves out returned items, a repeat
buyer has 20 or more orders in a `HAVING`, a late delivery counts truck and rail only. Input
tokens are billed tokens (fresh, cache write and cache read), median per question. Cost covers
the six questions. "New session" opens one per question, 3 runs; "one session" asks all six in a
row, 2 runs.

| models | access | new session: input, turns, cost | one session: input, cost |
|---|---|---|---|
| 6 | shell + code | 11,298, 4, $0.058 | 13,163, $0.037 |
| 6 | fons 0.4 + arche 1.8 | 7,856, 2, $0.066 | 9,612, $0.029 |
| 6 | fons 0.5 + arche 1.9 | 6,655, 2, $0.053 | 9,023, $0.029 |
| 40 | shell + code | 12,249, 4, $0.067 | 13,609, $0.038 |
| 40 | fons 0.4 + arche 1.8 | 11,799, 3, $0.069 | 15,277, $0.039 |
| 40 | fons 0.5 + arche 1.9 | 8,040, 3, $0.054 | 12,137, $0.035 |
| 200 | shell + code | 14,365, 4, $0.075 | 22,485, $0.051 |
| 200 | fons 0.4 + arche 1.8 | 12,622, 3, $0.066 | 15,492, $0.038 |
| 200 | fons 0.5 + arche 1.9 | 8,048, 3, $0.050 | 11,744, $0.034 |

All three setups answered every question correctly in every run. Against the shell agent, fons 0.5 + arche 1.9 read 34
to 44% fewer input tokens per question and cost 8 to 34% less, with the largest cost difference
at 200 models. In one session of six questions it cost 20% less at 6 models and 33% less at 200.
It was 1 to 2 seconds slower per question, because Claude Code starts the fons server with each
session.

## What I took from this

The clearest gains were in accuracy and safety. The same Sonnet went from 0/18 to 18/18 once it
had the definitions, and personal fields stopped reaching it. If you asked me why to use this
setup, I would point to those two. With fons 0.5 and arche 1.9 the agent also read fewer
tokens in every setup I measured.

Because I measured early, I did not make a false claim. If I had published "fons saves tokens" after
the first build, it would have been wrong. The scripted count also showed me where the fixed
cost was, and that told me what to cut in fons 0.5. The real app data found three bugs that the synthetic
shop never triggered, so I would not trust a tool like this before running it on data I own.

You can check every benchmark result above. The agent runs are in
[fons/bench/tokens/runs](https://github.com/KooEric/fons/tree/main/bench/tokens/runs), the
gateway keeps a log entry for every model call, and fons keeps an audit record of every query.

## Limits

- The benchmark data is small and synthetic, and the 200-model repository is generated.
- "Redshift" in the benchmark is Postgres with Redshift-style catalog views. The Trino and Hive
  numbers come from a scripted test on one machine, not from repeated agent runs.
- The real-data test covers four tables of one small app and 8 questions. Its shell numbers
  come from the round before the last fons fix (the shell side did not change), and the
  personal-data probe has four runs. The Trino and Hive results are single runs.
- The agent tests used one model and 2 to 3 runs per question. Treat small gaps such as 29/30
  against 30/30 as noise.
- The TPC-H runs used a local SQLite copy. A real warehouse adds network time to both arms.

## Next

The next step is to send the agent runs through the gateway too, so they land in the same
scorecard as the model evals, and to repeat the TPC-H runs against a real Redshift and Trino.
fons 0.5 also fixes a bug the separate machine hit: a Redshift cluster that reports
`standard_conforming_strings=off` refused every fons query, and fons now switches to the
extended protocol there.

Everything here is in fons v0.6.0, arche v1.9.0 and DE Arsenal v1.5.0, which adds the SQLite
engine to Libra:

```bash
brew tap KooEric/fons https://github.com/KooEric/fons
brew install KooEric/fons/fons
claude mcp add fons -- fons mcp
```

To rerun the benchmark on your own data and questions, start with the
[benchmark README](https://github.com/KooEric/fons/blob/main/bench/tokens/README.md).
Issues and pull requests are welcome on all three repositories.

_한국어판: [AI 에이전트가 회사 데이터를 정확하고 안전하게 다루게 하기, 직접 재 봤습니다](/ko/projects/fons/blog/agent-token-benchmark/)_
