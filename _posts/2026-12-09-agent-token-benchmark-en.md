---
layout: post
project: fons
project_name: fons, arche, DE Arsenal
alt: /ko/projects/fons/blog/agent-token-benchmark/
title: "What an AI agent spends to answer data questions, measured"
date: 2026-12-09 14:00:00 +0900
lang: en
permalink: /projects/fons/blog/agent-token-benchmark/
image: /assets/fons/agent-benchmark-en.png
description: "I ran Claude Code against the same data with only a shell or with fons, arche and Libra. On questions that need the company's definitions, it used 54% fewer input tokens. On a plain local file, the shell was still cheaper."
---

I build three open-source tools for agents that work with SQL and data. fons gives an agent
read-only access to data sources. arche reads a SQL repository and works out which tables,
joins and filters each model uses. Libra, part of DE Arsenal, runs the old and the new
version of a SQL model and compares the results.

I wanted to know whether these tools make an agent cheaper, or only safer. I did not want to
write "saves tokens" on the project pages unless I had measured it, so I ran the comparison
with real agent runs.

## How it was measured

Every run is a fresh `claude -p` session (Claude Code, Sonnet) in an empty folder, with the
same short system prompt. Only the way to the data changes. In one arm the agent has a shell
and the usual command-line tools (`sqlite3`, `psql`, `git`, `grep`, `cat`). In the other arm
it has fons's MCP tools, and in some tests arche's summary or Libra.

Each question has a gold SQL query, and a run counts as correct only when its final answer
matches the gold result. Tokens, turns, time and cost are read from Claude Code's own
stream-json output. Every number below is a median over 15 to 30 runs (3 runs of each
question). The data is a made-up online shop: 12 tables, 16,000 orders, 40,000 order items
and 120,000 web events. The scripts, questions and raw run records are in
[fons/bench/tokens](https://github.com/KooEric/fons/tree/main/bench/tokens).

<figure>
{% include bench-tokens.svg lang="en" %}
<figcaption>Median input tokens per question, shell against fons. Lower is better.</figcaption>
</figure>

## Plain analytics questions

The first test asked 10 analytics questions against one SQLite file, and then against the same
data loaded into Postgres and reached as a Redshift source.

| | correct | median input tokens | median turns | cost of 30 runs |
|---|---|---|---|---|
| local SQLite, `sqlite3` | 30/30 | 8,950 | 3 | $0.255 |
| local SQLite, fons | 30/30 | 6,396 | 2 | $0.278 |
| Redshift stand-in, `psql` | 29/30 | 14,954 | 5 | $0.338 |
| Redshift stand-in, fons | 30/30 | 11,798 | 4 | $0.337 |

On the local file, fons used 29% fewer input tokens but cost 9% more. fons puts the table
and column list into its instructions at the start of the session, so the agent usually
answers with one query. That schema is written to the prompt cache, and a cache write costs
more than the cache reads it saves in a two-turn session. A local file with a shell is the
best case for direct access, and the shell still wins on cost there.

On the warehouse, `psql` often looked for tables in the wrong schema first. fons lists every
table with its columns in one call. Input tokens dropped 21%, the cost was the same, and fons
got one more answer right. The first fons version I measured was more expensive than the
shell. It became cheaper only after I shortened its output, so these numbers come from
fons v0.3.0.

## Questions that need the company's definitions

Real questions use words like "net revenue" or "active customers", and the answer depends on
how the company defines them in its SQL models. I wrote 6 such questions over four small
models. The shell agent got a copy of the models to read. The fons agent got arche's summary
of the same code through `fons mcp --context`.

| | correct | median input tokens | median turns | median time | cost of 18 runs |
|---|---|---|---|---|---|
| shell + `sqlite3` + the code | 18/18 | 14,704 | 4 | 6.2 s | $0.225 |
| fons without context | 0/18 | 10,556 | 4 | 8.4 s | $0.295 |
| fons + arche context | 18/18 | 6,822 | 2 | 3.6 s | $0.160 |

With arche's summary, the agent wrote one query and answered: 54% fewer input tokens, 29%
lower cost and 42% less time than the shell agent, which had to grep and read the models
first. fons alone got every answer wrong, because nothing told it that "revenue" means
delivered orders only. The query ran and returned a plausible number. Access to the data is
not enough on its own; the agent also needs the definitions.

## Checking a change before it is merged

In the last test, each run got a git repository whose last commit changes one SQL model: a
wider filter, a moved date, a new margin formula, a filter removed, and one refactor that
changes nothing. The agent had to say what the change does to the result.

| | correct | median input tokens | median turns | median time | cost of 15 runs |
|---|---|---|---|---|---|
| shell + `sqlite3` + `git` | 15/15 | 12,714 | 4 | 7.3 s | $0.179 |
| `libra diff` on a fons source + arche | 15/15 | 9,006 | 3 | 5.4 s | $0.122 |

Both got every answer right. The shell agent read the diff and wrote its own before and
after queries. The Libra agent made one `libra diff` call, which returns only counts and
totals and names the condition whose text changed. It used 29% fewer input tokens and cost
32% less. Its shell could run only `libra`, `git` and `cat`, so it never touched the database
directly.

## Limits

- The data is small and synthetic, and the SQL repository is four short files. A larger
  repository would cost the shell agent more to read, but I have not measured that.
- "Redshift" here is Postgres with Redshift-style catalog views. Network latency of a real
  cluster is not included. I have not run it against Hive or a real Redshift cluster yet.
- Every run used one model (Sonnet) and 3 runs per question. Treat small differences, such
  as 29/30 against 30/30, as noise.
- On a local file with a shell, direct access is still cheaper per question. The benefits
  there are the read-only lock, masking, source policy and the audit log, not cost.

## Try it

The releases from this week include everything used here: fons v0.3.0, arche v1.7.0 and
DE Arsenal v1.4.0.

```bash
brew tap KooEric/fons https://github.com/KooEric/fons
brew install KooEric/fons/fons
claude mcp add fons -- fons mcp
```

To rerun the benchmark, or to point it at your own data and questions, start with the
[benchmark README](https://github.com/KooEric/fons/blob/main/bench/tokens/README.md).
Issues and pull requests are welcome on
[fons](https://github.com/KooEric/fons), [arche](https://github.com/KooEric/arche) and
[DE Arsenal](https://github.com/KooEric/de-arsenal).

_한국어판: [AI 에이전트가 데이터 질문에 쓰는 토큰, 직접 재 봤습니다](/ko/projects/fons/blog/agent-token-benchmark/)_
