---
layout: post
project: de-arsenal
project_name: DE Arsenal, Libra
alt: /ko/projects/de-arsenal/blog/join-five-times-revenue/
title: "The JOIN that made revenue five times bigger and still passed CI"
date: 2026-12-08 01:00:00 +0900
lang: en
permalink: /projects/de-arsenal/blog/join-five-times-revenue/
redirect_from:
  - /en/join-five-times-revenue/
image: /assets/de-arsenal-social.png
description: "A one-line LEFT JOIN quadrupled the rows and made revenue five times larger. Code review and CI passed it. A result diff on the pull request caught it."
---

If you ask an AI assistant to add the return flag to an orders model, you will likely get this:

```sql
SELECT o.o_orderkey, o.o_custkey, o.o_orderdate, o.o_totalprice, l.l_returnflag
FROM orders o
LEFT JOIN lineitem l ON l.l_orderkey = o.o_orderkey
WHERE o.o_orderdate >= DATE '1995-01-01'
```

The query is easy to read and it runs. The new column has the right type, `o_orderkey` is never null,
the model builds, and CI passes. Most reviewers would approve it.

But the result is wrong. An order has several line items, so the JOIN repeats every order once per
line. On TPC-H (scale 0.1, orders since 1995) the model goes from 81,870 rows to 327,476.
Anything downstream that sums `o_totalprice` now reports 58.2 billion instead of 11.6 billion,
five times the real revenue. There is no error and no null, only a larger number on a dashboard.

This example was reproduced on public benchmark data rather than taken from a real incident, but the pattern is common:
a one-line change that is valid SQL and produces wrong data. Code review reads the SQL. Tests
check the properties someone thought to write down. Neither looks at how the result changed.

## Compare the results, not only the query

[libra](https://github.com/Meerkatia/de-arsenal/tree/main/packages/libra) runs the old and
the new version of a model inside your warehouse and reports how the result moved. Only
aggregates come back: row counts, empty and duplicate keys, keys that appear on one side
only, how many values changed, and columns added, removed or retyped.

```bash
pip install de-libra
libra diff models/orders.sql --git main --key o_orderkey --database warehouse.duckdb
```

For the JOIN above:

| | |
|---|---|
| rows | 81,870 -> 327,476 (+245,606) |
| o_orderkey duplicates | 0 -> 245,606 |
| keys only before | 0 |
| keys only after | 0 |
| rows with changed values | 0 / 11,696 |
| keys not compared | 70,174 (duplicated on a side) |
| column added | l_returnflag (VARCHAR) |

The problem is visible without reading the SQL: `o_orderkey` was unique and now has
245,606 duplicates.

Databricks and Snowflake work the same way (`--engine databricks`, `--engine snowflake`),
with credentials from the environment. Both queries run in the warehouse that holds the data, so
nothing is sampled, copied out or translated between SQL dialects.

## Put it on every pull request

The same check runs as a GitHub Action and posts the table as a PR comment, updated in place
on later pushes:

```yaml
name: libra
on:
  pull_request:
    paths: ["models/**.sql"]
permissions:
  contents: read
  pull-requests: write
jobs:
  diff:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
        with:
          fetch-depth: 0
      - uses: Meerkatia/de-arsenal@v1.0.3
        with:
          sql: models/orders.sql
          key: o_orderkey
          database: warehouse.duckdb
          fail-on: dup_keys>0
```

`fail-on: dup_keys>0` turns the comment into a failing check, so the JOIN above cannot merge
by accident. Other conditions include `rows_delta!=0`, `only_before>0` (rows that vanished)
and `columns_removed>0`.

[KooEric/libra-demo#1](https://github.com/KooEric/libra-demo/pull/1) makes this exact change,
and you can see the comment the Action posted.

## Why agents need this check

When a person writes the JOIN, they often know the grain of `lineitem` and add the GROUP BY.
An agent does not remember last quarter's incident. It writes a plausible query, runs it,
sees no error and reports success. Reading every line it writes more carefully does not scale.
A better check is a number that a reviewer, or the agent itself, can look at: whether the
grain changed, whether rows disappeared, whether a column changed type.

libra's JSON output (`--format json`) is for the agent. An agent that edits SQL
can run `libra diff` on its own change and see the 245,606 duplicates before it says "done".

## The rest of DE Arsenal

libra is part of [DE Arsenal](https://github.com/Meerkatia/de-arsenal), a set of data
pipeline tools that run on one machine. It includes ingestion that resumes after `kill -9` without duplicating
rows, DuckDB transforms written as YAML that you or an agent can edit, and checks that
run before anything is published. It also ships as a Claude Code plugin, so an agent can build
and check a pipeline from a request like "merge these Excel exports and drop duplicate IDs".

libra is marked experimental, so its options may change within 1.x. Issues and pull requests
are welcome. Some issues are labelled
[good first issue](https://github.com/Meerkatia/de-arsenal/labels/good%20first%20issue).

![The comment libra posted on the demo pull request](/assets/libra-pr-comment.png)

_한국어판: [매출을 다섯 배로 부풀리고도 CI를 통과한 JOIN 한 줄](/ko/projects/de-arsenal/blog/join-five-times-revenue/)_
