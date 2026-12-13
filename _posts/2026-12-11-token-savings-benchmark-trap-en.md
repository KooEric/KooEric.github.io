---
layout: post
project: fons
project_name: fons, arche
alt: /ko/projects/fons/blog/token-savings-benchmark-trap/
title: "66% fewer tokens, and 24% more, from the same tool"
date: 2026-12-11 22:10:00 +0900
lang: en
permalink: /projects/fons/blog/token-savings-benchmark-trap/
image: /assets/fons/agent-benchmark-en.png
description: "I measured the token use of my own MCP server and got -66% and +24% depending on how I counted. In one setup tokens fell while cost rose. Five things to check when a tool claims it saves N% of tokens."
---

Tools for AI agents often advertise "N% fewer tokens". I wanted that line for
[fons](https://github.com/Meerkatia/fons), the MCP server I build, so I measured it. The same tool at
the same version gave me -66% and +24%.

Both numbers are correct. They count different units.

## The numbers one tool produced

The baseline is an agent with a shell and `sqlite3` or `psql`. A negative number means the fons
agent used fewer input tokens.

| Setup | Input tokens vs shell | Cost vs shell |
|---|---|---|
| First version, 10 general analytics questions | +25% | +41% |
| After shorter output, local SQLite | -29% | +9% |
| After shorter output, Postgres | -21% | equal |
| fons 0.4, 200 models, six questions in one session | -66% | |
| fons 0.4, 200 models, a new session per question | +24% | |
| fons 0.5, TPC-H, a new session per question | -34 to -44% | -8 to -34% |
| fons 0.6, my own app's data | -78% | -72% |

I could put one row of this table in a README, and "66% fewer" or "78% fewer" would be a true
statement. A reader's own setup may land on a different row.

## 1. Per session or per question

The gap between -66% and +24% comes from this unit.

fons 0.4 sent about 2,200 tokens at the start of each session: tool definitions, instructions and a
list of model names. Six questions in one session pay that once, and the saving per question adds
up. A new session per question pays 2,200 tokens six times.

MCP servers carry a fixed cost of this kind, because their tool descriptions go into the prompt. A
benchmark that does not say "one long session" or "many short sessions" leaves you unable to map
its number to your own use.

fons 0.5 cut the tool definitions from 3,900 characters to 2,100 and replaced the model list with
one line. Since then fons uses fewer tokens than the shell with a new session per question too.

## 2. Tokens or cost

In the second row input tokens fell 29% and cost rose 9%.

Claude Code writes the start of the prompt to a cache. A token written to the cache costs more than
a regular input token, and a token read from the cache costs less. The schema fons sends early
in a session counted as a cache write, so the token count went down and the bill went up.

"Input tokens" is a sum of three kinds: new input, cache writes and cache reads, each at its own
price. Look for a dollar figure next to a percentage.

## 3. Compared with what

A local SQLite file with `sqlite3` is the best case for a shell agent. One `.schema` call returns
the whole structure in a short reply. On Postgres the `psql` agent spent five turns in the catalog,
and the gap to fons moved.

In a repository with 200 models the shell agent read more code with `grep` and `cat`, and the gap
widened. The -78% on my app's data has the same cause: the shell agent read a long analytics file
in full.

A weak baseline inflates the saving. Check which tools the baseline agent had and
whether anyone would run that setup.

## 4. Was the answer right

An agent can also use fewer tokens by doing less of the work.

I asked six questions that depend on company definitions. The agent with fons alone used 28% fewer
input tokens than the shell agent and got 0 of 18 right. Its queries all ran and its numbers looked
plausible. Nothing told it that revenue counts delivered orders only.

A benchmark that reports tokens without accuracy cannot rule this out. The other rows in the table
come from setups where both agents answered everything.

## 5. The version

The first version of fons lost to the shell, 10,897 input tokens to 8,699. Had I written "fons
saves tokens" that week, it would have been false.

The numbers improved after I changed the tool in response to them. fons now replies in a short
tab-separated format, sends a schema summary when the agent connects so the agent needs fewer
turns, and ships smaller tool definitions. A benchmark number needs a version next to it and a way
to rerun it on the current one.

## The README today

Since fons 0.5 and arche 1.9, tokens fell in each setup I measured. The first line of the README
still does not mention tokens. Accuracy and safety were the clearest effects, and the token number
moved with the setup.

When another tool says "N% fewer tokens", I check five things: the unit (session or question),
whether cost fell too, the baseline, the accuracy and the version. If one is missing, I measure it
myself.

The raw runs and scripts are in
[fons/bench/tokens](https://github.com/Meerkatia/fons/tree/main/bench/tokens). The story behind each
row is in [part 2 of the benchmark](/projects/fons/blog/ai-agent-accuracy-safety-tokens/).

## Limits

- One model, Sonnet, with two or three runs per question in each setup.
- The -66% and +24% come from a script that counted tokens on a separate machine. They are not
  repeated agent runs.
- The benchmark data is a small synthetic shop and TPC-H at scale factor 0.1. The real data is four
  tables from one small app.

_한국어판: [토큰 66% 절감, 같은 도구가 24% 더 쓰기도 했습니다](/ko/projects/fons/blog/token-savings-benchmark-trap/)_
