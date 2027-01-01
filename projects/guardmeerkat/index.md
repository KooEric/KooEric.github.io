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

<figure class="gif">
  <img src="/assets/terminal/tablemate.gif" width="1450" height="1220" alt="guardmeerkat scan on a sample app lists 15 problems under NO-GO. The fixed files are copied in, and the second scan reports NO-GO to GO with 15 fixed and nothing new.">
  <figcaption>A sample restaurant-booking app with planted holes, scanned with guardmeerkat 1.1.0, fixed, and scanned again. The recording shows only the titles. The full report gives the file, the line and the fix for each one.</figcaption>
</figure>

Guardmeerkat checks an app before launch and answers GO or NO-GO. It looks for exposed keys, open database rules, payment webhooks that never check the sender, and routes that hand one user another user's data.

## First review

```text
/plugin marketplace add Meerkatia/skills
/plugin install guardmeerkat@meerkatia
```

Open a new session in your app folder and ask “Is my app safe to launch?” The agent checks each scanner lead against the code, then reads the routes and database rules that a scanner cannot judge. It gives the file and line behind every launch blocker.

To scan without an agent, run this in the project folder. It needs Python 3, installs nothing and sends nothing:

```bash
curl -fsSL https://raw.githubusercontent.com/Meerkatia/guardmeerkat/main/skills/guardmeerkat/scripts/scan.py | python3 - .
```

## Read the verdict

For **NO-GO**, fix the findings and repeat the review with the same scope. **GO** means the review found no launch blockers in scope. Check deployment settings and user permissions separately.

## While the agent works

In Claude Code the plugin also installs hooks:

- **Secrets on their way out.** When a command would send out a secret file, or a secret the agent read earlier, Claude Code stops and asks you first. [Nine commands and what the hook did](https://meerkatia.github.io/projects/guardmeerkat/blog/agent-sends-env-file/)
- **A fake key as a tripwire.** `guardmeerkat canary plant` adds one fake key to your env file. Nothing honest needs it, so a tool call that carries it stops and asks.
- **New skills.** Skills, plugins and MCP servers are checked at the start of a session and after you install one. To check a downloaded skill first, point to its folder and ask “Is this skill safe to install?”

The hooks see tool calls. They do not see what a script does after it starts.

## How much it finds

We ran it on apps that other people made vulnerable on purpose, chosen and frozen before the run.

| Apps | Scanner alone | With an agent | The same agent alone |
|---|---|---|---|
| 4 apps, 3 on Supabase | 12 of 37 | 29 of 37 | not run |
| 6 apps with their own backend | 8 of 73 | 66 of 73 | 72 of 73 |
| 7 apps, after we rewrote the prompt | 29 of 143 | 137 of 143 | 122 of 143 |
| 6 apps, version 1.0.0, three runs each | | 156 to 159 of 171 | not run |

Most of the finding is the model's work. The scanner alone misses most holes in a custom backend, so let an agent read there. In the third row, 11 of the 15 extra holes are in one app, and the reports were more than twice as long. Nobody outside the project graded these runs. Every hole and every grade is in the [benchmark folder](https://github.com/Meerkatia/guardmeerkat/tree/main/benchmark).

## On every pull request

```yaml
- uses: actions/checkout@v4
  with: { fetch-depth: 0 }
- uses: Meerkatia/guardmeerkat@v1.1.0
  with: { diff: "true", comment: "true" }
```

The Action judges only the files the pull request changes, posts one comment and updates it on every push. The comment needs `pull-requests: write`.
