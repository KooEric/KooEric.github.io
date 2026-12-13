---
layout: post
project: de-arsenal
project_name: DE Arsenal, Libra
alt: /ko/projects/de-arsenal/blog/libra-check-sql-change/
title: "Libra: see what a SQL change does to the result before you merge it"
date: 2026-12-10 14:30:00 +0900
lang: en
permalink: /projects/de-arsenal/blog/libra-check-sql-change/
image: /assets/de-arsenal/libra-diff.png
description: "A commit removes one filter line. Row counts and keys stay the same, and revenue goes up by 393 million. Libra runs the old and new SQL in your database, shows the difference as numbers, and points at the line that caused it."
---

An agent cleans up a revenue model and removes one line:

```diff
 WHERE o.o_orderdate >= DATE '1995-01-01'
-  AND l.l_returnflag <> 'R'
 GROUP BY o.o_custkey;
```

The SQL still runs. On TPC-H (scale 0.1) the model has 9,978 customers before and after, no
duplicate keys and no empty keys, so a row-count test and a uniqueness test both pass. Revenue
went from 10.80 billion to 11.20 billion, because returned line items now count as sales.

<figure>
<img src="/assets/gifs/libra-diff.gif" width="1000" height="470" alt="A terminal runs git diff, which shows one removed filter line, then libra diff, which reports the same row count, 4,402 rows with changed values, revenue up by 393,546,450.91, and the removed filter on line 9 as the likely cause.">
<figcaption>A real run of <code>libra diff</code> on TPC-H, with arche runs of both commits.</figcaption>
</figure>

## What Libra does

Libra is the part of [DE Arsenal](https://github.com/Meerkatia/de-arsenal) that checks a SQL
change by its result. You give it a SQL model and the git commit to compare with, or two SQL
files. It runs both versions in the database that holds the data (DuckDB, SQLite, Databricks or
Snowflake) and returns numbers only:

- row counts before and after
- empty and duplicate keys, and keys that exist on only one side
- how many rows changed in each column, and the column totals
- columns added, removed or retyped

No rows leave the database, so you do not sample, copy or translate anything between SQL
dialects. In the run above, 4,402 of 9,978 customers changed, the `orders` total went up by 685
and `revenue` by 393,546,450.91.

## Which line caused it

[arche](https://github.com/Meerkatia/arche) reads a SQL repository and records each model's
tables, joins, filters and columns with their line numbers. Give Libra arche runs of both
commits and it names the filter, JOIN or GROUP BY whose text changed next to the difference it
likely caused. Here it is line 9, `removed: filter lineitem.l_returnflag`. Libra calls this a
likely cause, because it comes from static analysis of the SQL.

```bash
python3 arche/scripts/arche.py . --out .arche/head
git worktree add /tmp/base HEAD~1 && python3 arche/scripts/arche.py /tmp/base --out .arche/base
python3 arche/scripts/changes.py --out .arche/head --base HEAD~1 --head HEAD --base-out .arche/base

libra diff models/customer_revenue.sql --git HEAD~1 --key o_custkey \
    --database tpch.duckdb --arche .arche/head --arche-base .arche/base
```

## On a pull request, and for an agent

The DE Arsenal repository is also a GitHub Action. It runs `libra diff` on the SQL file a pull
request changes and posts the report as a comment, which later pushes edit in place.
`fail-on` turns a condition into a failing check, for example `dup_keys>0` for a JOIN that
repeats rows, or `changed_rows>0` for a refactor that should change nothing.

An agent reads the same report with `--format json`. In the
[agent benchmark](/projects/fons/blog/ai-agent-accuracy-safety-tokens/), an agent that could run only
`libra`, `git` and `cat` explained 15 of 15 model changes correctly, with 29% fewer input tokens
and 32% lower cost than an agent with `sqlite3` and `git`. On my own app's data it checked three
real report changes 9 of 9 times, at $0.26 against the shell agent's $0.41, without touching
the database directly.

## What changed since the first post

[The first Libra post](/projects/de-arsenal/blog/join-five-times-revenue/) showed a JOIN that
made revenue five times larger. Since then:

- arche runs name the likely cause, as above.
- `--engine sqlite` runs SQLite's own SQL, for example a local copy of a Cloudflare D1 database.
  This came in DE Arsenal 1.5.0.
- Model files can be `CREATE TABLE ... AS` or `INSERT` statements, as they sit in a repository.
- Without `--key`, Libra still compares row counts, column totals and the schema.
- `--contract` scores both results against rules such as "unique" or "not null" and names the
  rules the change broke.

## Try it

In a git repository where the model above is committed before and after the change:

```bash
pip install de-libra duckdb
python3 -c "import duckdb; c = duckdb.connect('tpch.duckdb'); c.execute('INSTALL tpch; LOAD tpch; CALL dbgen(sf=0.1)')"
libra diff models/customer_revenue.sql --git HEAD~1 --key o_custkey --database tpch.duckdb
```

Libra is marked experimental, so its options may change within 1.x. The full option list is in
the [Libra README](https://github.com/Meerkatia/de-arsenal/tree/main/packages/libra). Issues and
pull requests are welcome.

_한국어판: [Libra: SQL을 바꾸면 결과가 어떻게 달라지는지 머지 전에 확인하기](/ko/projects/de-arsenal/blog/libra-check-sql-change/)_
