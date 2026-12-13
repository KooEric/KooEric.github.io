---
layout: project
project: guardmeerkat
image: /assets/meerkatia/guardmeerkat.webp
lang: en
alt: /ko/projects/guardmeerkat/
title: "Guardmeerkat · App and skill security reviews"
description: "Review app code or a downloaded skill and see verified risks with suggested fixes."
canonical_url: https://meerkatia.github.io/projects/guardmeerkat/
sitemap: false
---

## First review

After installation, open a new thread in your app folder and ask “Is my app safe to launch?” The agent checks scanner leads against the code and points to the files and lines behind each launch blocker.

![Guardmeerkat reviewing a sample app and reporting results](/assets/guardmeerkat/demo.gif)

## Read the verdict

For **NO-GO**, address the findings and repeat the review with the same scope. **GO** means the review found no launch blockers in scope. Check deployment settings and user permissions separately.

To review a downloaded skill before installation, point to its folder and ask “Is this skill safe to install?”
