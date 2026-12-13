---
layout: project
project: guardmeerkat
image: /assets/guardmeerkat/icon.png
lang: en
alt: /ko/projects/guardmeerkat/
title: "Guardmeerkat · App and skill security reviews"
description: "Review app code or a downloaded skill and see verified risks with suggested fixes."
---

## First review

After installation, start a new conversation in your app folder (Claude Code or Codex) and ask “Is my app safe to launch?” The agent checks scanner leads against the code and points to the files and lines behind each launch blocker.

![Guardmeerkat reviewing a sample app and reporting results](/assets/guardmeerkat/demo.gif)

## Read the verdict

For **NO-GO**, address the findings and repeat the review with the same scope. **GO** means the review found no launch blockers in scope. Check deployment settings and user permissions separately.

To review a downloaded skill before installation, point to its folder and ask “Is this skill safe to install?”
