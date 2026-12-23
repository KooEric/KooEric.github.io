---
layout: post
project: arche
project_name: arche
alt: /ko/projects/arche/blog/dbt-data-flow-map/
title: "Fivetran's Stripe dbt package builds 69 tables. arche now draws them from source to report without running a query"
date: 2026-12-23 23:30:00 +0900
lang: en
permalink: /projects/arche/blog/dbt-data-flow-map/
image: /assets/arche/data-flow-en.png
description: "arche 1.11.0 adds a Data flow tab to its map: the tables a repository's SQL builds, laid out from sources at the top to result tables at the bottom, with what each SQL does and the line that does it. It reads the SQL and never runs it."
---

Until now, arche's map showed a repository as parts: folders and files, with arrows for
imports and table reads. That works for an app. In a dbt project you want to see the tables
in the order the data moves through them, and arche's map did not show that order.

arche 1.11.0 adds a **Data flow** tab for any repository whose SQL or dbt files build tables.

## A small project first

<figure>
<img src="/assets/arche/data-flow-en.png" alt="Data flow tab on dbt-labs/jaffle_shop_duckdb: three CSV seeds of 100, 99 and 113 rows at the top, three staging models below, and the customers and orders results at the bottom. customers is selected, its three inputs light up, and the side panel shows its join at models/customers.sql:42 and its aggregate at line 29." loading="lazy">
<figcaption>dbt Labs' sample shop on DuckDB, with <code>customers</code> selected.</figcaption>
</figure>

[jaffle_shop_duckdb](https://github.com/dbt-labs/jaffle_shop_duckdb) is dbt Labs' sample shop.
The tab puts its 8 tables in three bands. Sources sit at the top: three CSV seeds, with row
counts that arche counted from the files (100, 99 and 113). The three staging models come next,
and at the bottom are the two result tables, `customers` and `orders`, which nothing else
reads.

Each card names what its SQL does. `customers` has a join and an aggregate, along with 7
columns and 2 dbt tests. When I select it, the three tables it reads light up and the side
panel lists the evidence: the join on `payments.order_id = orders.order_id` at
`models/customers.sql:42` and the aggregate at line 29.

## A real package

<figure>
<img src="/assets/arche/data-flow-stripe-en.png" alt="Data flow tab on fivetran/dbt_stripe, opened on stripe__daily_overview: 15 source tables folded into a grid of names, then a column of transform cards with filter, join and aggregate chips, one of them marked SQL not read. The side panel lists the 12 result tables." loading="lazy">
<figcaption>Fivetran's Stripe package, opened on <code>stripe__daily_overview</code> and the 37 tables it is made from.</figcaption>
</figure>

[fivetran/dbt_stripe](https://github.com/fivetran/dbt_stripe) is a production package. Its SQL
builds 69 tables and 12 of them are results. One screen cannot hold that, so with more than 40
tables the tab opens on one result and the tables it is made from: `stripe__daily_overview`,
37 tables, 15 of them sources. The 15 sources would not fit in one row, so they fold into a
grid of names, and selecting a name lights its path. A menu switches to any of the other 11
results.

In this view, `invoice`, `subscription` and `int_stripe__date_spine` say **SQL not read**.
arche's parser could not read those statements, and the map says so instead of guessing what
they do.

## How it reads the SQL

The tab uses what arche already extracts during a scan: which tables each SQL file reads and
writes, and for each column, where it comes from and how (join key, aggregate, group key,
filter, window or rename). The labels on a card come from those column relations, each with a
`file:line`. arche connects to no database and runs no SQL. That is why row counts appear only
for CSV files inside the repository, such as dbt seeds. It does not know how many rows a
warehouse table holds.

## Try it

The four maps in the [gallery](https://meerkatia.github.io/arche/gallery/) have the tab. Open
the [jaffle_shop map](https://meerkatia.github.io/arche/gallery/jaffle_shop_duckdb/map.html#tables)
and select a card.

On your own repository, install the skill and run `/arche:arche`, or use the command line:

```sh
uv tool install meerkatia-arche
arche run path/to/repo --out /tmp/arche-run --lang en
```

Open `map.html` from the output and choose **Data flow**. The address keeps what you selected
(`map.html#tables/...`), so a link takes a reviewer to the same view.
