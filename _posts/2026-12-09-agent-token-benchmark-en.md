---
layout: post
project: fons
project_name: fons, arche, DE Arsenal
alt: /ko/projects/fons/blog/agent-token-benchmark/
title: "An AI data agent over MCP, part 1: the harness and a test on real data"
date: 2026-12-09 14:00:00 +0900
lang: en
permalink: /projects/fons/blog/agent-token-benchmark/
image: /assets/fons/agent-real-en.png
description: "How I built a harness for an AI data agent (an MCP server, a code map, a SQL result diff and an AI gateway) and tested it with Claude Code on synthetic data and on my own app's production data: 24 of 24 correct, 78% fewer input tokens, no personal data leaked."
---

_Part 1 of 2. [Part 2](/projects/fons/blog/ai-agent-accuracy-safety-tokens/) covers accuracy, safety, SQL change review and tokens in detail._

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

- [fons](https://github.com/Meerkatia/fons) connects the agent to data sources over MCP. It is
  one Go binary with DuckDB inside. The agent gets read-only tools, sensitive columns are
  masked, row counts are capped, each source can have an allow and deny policy, and every
  query is written to an audit log. Database passwords stay with fons.
- [DE Arsenal](https://github.com/Meerkatia/de-arsenal) runs pipelines: loading, DuckDB
  transforms and checks before anything is published.
- [arche](https://github.com/Meerkatia/arche) reads a SQL repository and records which tables,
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
| GPT-4o-mini | 38/42 | $0.0025¹ |
| Llama 3.3 70B (Workers AI) | 36/42 | $0.0063 |
| Claude Sonnet 5.5 | 35/42 | $0.076 |

¹ The gateway log priced GPT-4o-mini at the Batch rate and showed $0.0012. This is the cost at
OpenAI's standard rate (corrected 2026-12-21). A rerun with three runs per model is in the
[measurement notes](https://github.com/Meerkatia/de-arsenal/blob/main/docs/plans/2026-12-21-augur-model-comparison-v152.md).

On this small set the cheapest model scored highest. I would not pick a model from 42 cases,
but I now measure per task, and the gateway log gave me the cost numbers without extra work.

The agent tests used Claude Code itself. Every run is a fresh `claude -p` session (Sonnet) in
an empty folder with the same system prompt. In one arm the agent has a shell with `sqlite3`,
`psql`, `git`, `grep` and `cat`. In the other it has fons's MCP tools, sometimes with arche or
Libra. Each question has a gold answer, and tokens, turns, time and cost come from Claude
Code's own stream-json output. The data is a made-up online shop with 12 tables and 16,000
orders, and the scripts and raw runs are in
[fons/bench/tokens](https://github.com/Meerkatia/fons/tree/main/bench/tokens).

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
  3 runs each. Both the shell agent and the Libra agent
  ([what Libra is](/projects/de-arsenal/blog/libra-check-sql-change/)) got 9/9. Libra cost $0.26 against the
  shell's $0.41.

## In part 2

[Part 2](/projects/fons/blog/ai-agent-accuracy-safety-tokens/) goes through each result in detail: why an agent with only a database
connection got definition questions wrong, how fons kept personal data and runaway queries away
from it, how Libra checked SQL changes before merge, and the two rounds it took for fons to read
fewer tokens than a shell. It also lists the limits of these tests and what I plan next.

_한국어판: [MCP로 연결한 AI 데이터 에이전트 1편: 하네스와 실제 데이터 테스트](/ko/projects/fons/blog/agent-token-benchmark/)_
