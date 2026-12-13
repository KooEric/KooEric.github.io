---
layout: post
title: "One line in stage.sql, eight columns downstream"
date: 2026-12-08 02:00:00 +0900
lang: en
project: arche
project_name: arche
permalink: /projects/arche/blog/pr-impact/
alt: /ko/projects/arche/blog/pr-impact/
redirect_from:
  - /en/arche-pr-impact/
image: /assets/arche/pr-comment-en.png
description: "A GitHub Action that tells the reviewer which SQL columns a pull request can reach before anyone merges it."
---
{% raw %}
<p>You open a pull request that changes one expression in a staging table. The amount column now comes in cents instead of dollars, so you divide by 100:</p>

<pre class="diff"><code>  CREATE TABLE stage.orders AS
<span class="del">- SELECT o.id AS order_id, o.cust_id, o.amt AS amount, o.status, o.ts</span><span class="add">+ SELECT o.id AS order_id, o.cust_id, o.amt / 100 AS amount, o.status, o.ts</span>  FROM raw.orders o
  WHERE o.deleted = false;</code></pre>

  <p>The diff shows one line in <code>dags/sql/stage.sql</code>. Your reviewer reads it, agrees with the arithmetic, and approves. Neither of you opens the seven SQL files that depend on it, and one of them ranks customers by a total built from that amount.</p>

  <p>arche reads both commits of the pull request and posts this comment.</p>

  <figure class="wide">
    <img src="/assets/arche/pr-comment-en.png" width="1660" height="1888" loading="lazy"
         alt="arche comment on the pull request: stage.orders.amount is redefined in dags/sql/stage.sql and may reach eight downstream columns. Five are marked verified and three inferred, needing review. mart.revenue uses the change as an order key. Seven files depend on stage.sql.">
    <figcaption>The comment arche left on the change above, run on the column-lineage sample in the arche repository.</figcaption>
  </figure>

  <h2>Reading the comment</h2>

  <ul class="legend">
    <li><strong>Changed column.</strong> <code>stage.orders.amount</code>, redefined, with the file that defines it. arche also reports new and removed columns.</li>
    <li><strong>Verified.</strong> arche traced the column through the SQL, step by step, to <code>mart.paid.amount</code> or <code>mart.balances.balance</code>. You can skim these.</li>
    <li><strong>Inferred · needs review.</strong> arche matched the name but could not trace every step. <code>mart.revenue.net_amount</code> reads <code>amount</code> through a CTE that reuses the name <code>orders</code>. Open these first.</li>
    <li><strong>Used as keys.</strong> <code>mart.revenue</code> orders a window by a total built from <code>amount</code>. A unit change there reorders <code>rank_in_region</code> even though none of the values a reviewer would usually check change.</li>
    <li><strong><code>{{…}}</code></strong> marks a name part that only exists at run time, such as a schema set by an Airflow variable. arche keeps the column and shows which part of the name is resolved at run time.</li>
  </ul>

  <p>Below the columns, the file section lists the seven files that depend on <code>stage.sql</code>. Those are candidates from static references, not proven execution paths, and the comment says so.</p>

  <h2>How it works</h2>

  <p>arche runs no SQL. It parses the files in the base commit and the head commit, builds column lineage for each, and compares the two graphs. The comment shows the difference.</p>

  <div class="two-col">
    <div>
      <h3>It follows</h3>
      <ul>
        <li>CTEs and subqueries</li>
        <li><code>UNION</code>, <code>INSERT … SELECT</code>, <code>MERGE</code></li>
        <li>dbt <code>ref()</code> and <code>source()</code></li>
        <li>Airflow and Hive SQL with Jinja templates</li>
      </ul>
    </div>
    <div>
      <h3>What it does not follow (the comment says so)</h3>
      <ul>
        <li>SQL built inside Python strings</li>
        <li>Columns a macro generates</li>
        <li>Default schemas and views defined outside the repo</li>
        <li>Renames done with <code>ALTER</code></li>
      </ul>
    </div>
  </div>

  <p>It runs on the Python 3.9 standard library that ships on GitHub runners. No package install, no warehouse credentials, and arche sends nothing outside GitHub: the comment goes through the GitHub API and the report stays a workflow artifact.</p>

  <h2>Setup</h2>

  <p>Add one workflow file. <code>fetch-depth: 0</code> gives arche the base commit to compare against.</p>

<pre><code>name: arche
on:
  pull_request:
concurrency:
  group: arche-${{ github.event.pull_request.number }}
  cancel-in-progress: true
permissions:
  contents: read
  pull-requests: write
jobs:
  impact:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
        with:
          fetch-depth: 0
      - uses: Meerkatia/arche@v1</code></pre>

  <ul>
    <li>One comment per pull request. Each push edits it in place.</li>
    <li>A failed analysis leaves a warning and never blocks the merge.</li>
    <li>Pull requests from forks get a read-only token, so the result goes to the Job Summary.</li>
    <li>The full HTML report uploads as the <code>arche-report</code> artifact. Set <code>upload-report: false</code> to skip it.</li>
    <li><code>lang: ko</code> writes the comment in Korean. <code>columns: false</code> turns column lineage off and keeps the file section.</li>
  </ul>

  <h2>Background</h2>

  <p>arche started as an Agent Skill for mapping a repository you didn't write: key files, dependencies, feature flows and column lineage, each finding tied to a source line, in an offline HTML report. The PR comment runs the same scan on two commits. You can try the skill in Claude Code with two lines:</p>

<pre><code>/plugin marketplace add Meerkatia/skills
/plugin install arche@meerkatia</code></pre>

  <p>The <a href="https://meerkatia.github.io/arche/">example reports</a> show what the skill produces on two small sample repositories.</p>

  <p class="end">arche is MIT licensed. If lineage stops early on your dbt or Airflow repository, <a href="https://github.com/Meerkatia/arche/issues">open an issue</a> with an example of the SQL that broke it.</p>
{% endraw %}
