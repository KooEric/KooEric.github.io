---
layout: post
project: arche
project_name: arche
alt: /ko/projects/arche/blog/code-map-in-browser/
title: "I mapped a 139-file repository in a browser tab in 9 seconds"
date: 2026-12-25 22:30:00 +0900
lang: en
permalink: /projects/arche/blog/code-map-in-browser/
image: /assets/arche/web-map-en.png
description: "Paste a GitHub address and your browser downloads the files and draws the arche map. How I ran arche's Python in the browser unchanged, times on four repositories, and the limits."
---

Until now you had to install a skill or a PyPI package to see an arche map. For a public repository,
you can now paste its GitHub address into [a web page](https://meerkatia.github.io/arche/web/?lang=en).

<figure>
<img src="/assets/arche/web-start-en.png" alt="arche web start page: the heading 'Paste a repository, get a map of its code' above a github.com/owner/repo box and a Draw the map button, with Tabula the meerkat holding a map on the right.">
<figcaption>Type an address and select <strong>Draw the map</strong>. The analysis runs in this tab.</figcaption>
</figure>

You can also start from a link:

- [dbt-labs/jaffle_shop_duckdb](https://meerkatia.github.io/arche/web/?lang=en#dbt-labs/jaffle_shop_duckdb), dbt's sample shop. The **Data flow** tab shows how its CSV seeds become result tables.
- [pallets/click](https://meerkatia.github.io/arche/web/?lang=en#pallets/click), a Python command line library. The **Hotspots** tab puts `src/click/core.py` at the top.

The part after `#` is the repository name. Send someone the link and their browser maps the same
repository.

<figure>
<img src="/assets/arche/web-map-en.png" alt="Data flow of jaffle_shop_duckdb drawn in the browser: three CSV seeds at the top, three staging models below, and the customers and orders results at the bottom. customers is selected and the side panel lists the lines of its join and aggregate." loading="lazy">
<figcaption>jaffle_shop_duckdb, drawn in the browser. Select <code>customers</code> and the side panel lists the lines where it joins and aggregates.</figcaption>
</figure>

## I ran the Python in the browser

arche is a Python program that uses the standard library and nothing else, so it runs unchanged on
[Pyodide](https://pyodide.org/), which is Python compiled to WebAssembly. The page works in this order:

1. It calls the GitHub API three times for the repository, the commit and the file list.
2. It downloads the files from `raw.githubusercontent.com`, 16 at a time. Images and archives become empty files.
3. It writes the files to a virtual folder in Pyodide and calls `arche.main`, the same entry point as the command line.
4. It opens the `map.html` and `report.html` that arche wrote.

The code goes from GitHub to your browser. I run no server in between.

I compared the result with the command line on arche's own repository, at version 1.11.0. Both read 553
files and found the same number of verified links, 754. The browser had 92 inferred links and the command
line had 88. I ran the command line again on a copy with no Git history and got 92 there too. Git's file list includes the
repository's three symlinks, their names clash with other modules, and arche drops four guesses.

## The links between map and report broke

arche writes `map.html` and `report.html` into one folder and links them to each other. A browser tab
has no such folder. Both pages get a `blob:` address, and a link to `report.html` leads nowhere.

I swapped in the `blob:` addresses, and then the second page's script did not run. When you follow a link
from the map to the report, the browser applies the map's content security policy to the report, and that
policy allows the map's script alone. The outer page now catches the click and changes the frame's address.

## Times

| Repository | Files read | Time |
|---|---|---|
| dbt-labs/jaffle_shop_duckdb | 10 | 5 s |
| fivetran/dbt_stripe | 139 | 9 s |
| pallets/click | 100 | 10 s |
| django/django | 2,934 of 7,109 | 131 s |

I ran each once in Chromium on a cloud machine with 4 CPU cores. The times include the file downloads.
Pyodide sat on the same machine, so add the time to download about 13 MB on your first visit. Django took
90 seconds to download and about 40 to analyze.

## Limits

- You can map public repositories only.
- GitHub answers 60 requests an hour from a signed-out browser, and a map takes 3.
- The page reads up to 3,000 files and 40 MB, code first. It left out more than half of Django, and it says so on the map.
- It has no Git history, so hotspots leave out how often a file changes.
- Parts keep their folder names. An agent writes the names and descriptions, and that needs the installed skill.

For private code, install the skill in Claude Code:

```text
/plugin marketplace add Meerkatia/skills
/plugin install arche@meerkatia
```

The page's code is in [docs/web](https://github.com/Meerkatia/arche/tree/main/docs/web) in the arche
repository. If it draws a map wrong, please [open an issue](https://github.com/Meerkatia/arche/issues)
with the repository name.
