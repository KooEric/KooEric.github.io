---
layout: post
project: de-arsenal
project_name: DE Arsenal, Augur
alt: /ko/projects/de-arsenal/blog/cheapest-model-won-text-to-sql/
title: "The model that cost 31 times more got more answers wrong. I read all 17 misses"
date: 2026-12-11 23:30:00 +0900
lang: en
permalink: /projects/de-arsenal/blog/cheapest-model-won-text-to-sql/
image: /assets/de-arsenal-social.png
description: "Three models answered the same 42 text-to-SQL questions. GPT-4o-mini got 38, Llama 3.3 70B got 36 and Claude Sonnet 5.5 got 35, at about 31 times the cost. Reading the misses one by one told a different story from the score."
---

I gave three models the same 42 text-to-SQL questions. The cheapest model got the most right and
the most expensive got the fewest.

| Model | Correct | Total cost | Cost per correct answer |
|---|---|---|---|
| GPT-4o-mini | 38/42 | $0.0025 | $0.00007 |
| Llama 3.3 70B (Workers AI) | 36/42 | $0.00629 | $0.00017 |
| Claude Sonnet 5.5 | 35/42 | $0.0761 | $0.0022 |

Sonnet cost about 31 times more than GPT-4o-mini and missed three more questions. I then read the 17
wrong answers one at a time and found three things the scoreboard does not show.

## Rerun: seven models, three runs each (2026-12-21)

Ten days after this post I measured again with Augur 1.5.2. The 42 questions and the data are the
same. I added models, for seven in all, and ran each three times.

| Model | Correct (3 runs) | Mean | Cost per run |
|---|---|---|---|
| Claude Opus 5.5 | 38 / 38 / 38 | 38.0 | $0.147 |
| GPT-4o-mini | 38 / 37 / 37 | 37.3 | $0.0024 |
| GPT-6 Luna | 37 / 36 / 36 | 36.3 | $0.0030 |
| Llama 3.3 70B (Workers AI) | 36 / 36 / 36 | 36.0 | $0.0063 |
| Claude Sonnet 5.5 | 36 / 36 / 35 | 35.7 | $0.076 |
| GPT-6.2 Sol | 36 / 35 / 36 | 35.7 | $0.038 |
| GPT-6.1 Terra | 35 / 34 / 34 | 34.3 | $0.021 |

- The "61 times" in the first version was wrong. The gateway log priced GPT-4o-mini at OpenAI's
  Batch rate, which is half the real cost. These calls were regular requests, not Batch, so at the
  standard rate Sonnet costs about 31 times as much. I corrected the title and the numbers below.
  61 times is close to the gap with Opus.
- GPT-4o-mini's 38 was its best run. Its mean is 37.3, and it still beat Sonnet in all three runs.
- Opus topped the score with 38 in every run. On cust_12 and cust_021, though, it skipped the name
  lookup and guessed `customer_id = 12` and `= 21`. Without answers that landed on a guess,
  GPT-4o-mini leads with 36.7. All seven models missed cust_5.
- OpenAI's larger models, Sol and Terra, scored below GPT-4o-mini. They often added
  `status = 'paid'` to questions that asked for no such filter, such as keyboards sold. It is the
  same kind of miss as the "revenue" definition discussed below.

Per-question results and the cost math are in the [measurement notes](https://github.com/Meerkatia/de-arsenal/blob/main/docs/plans/2026-12-21-augur-eval-v152.md). The rest of this
post describes the first measurement, one run per model.

## How I measured

The eval ran on Augur, the text-to-SQL tool in [DE Arsenal](https://github.com/Meerkatia/de-arsenal).
The data is a synthetic shop with 400 orders, 40 customers and 7 products. The 42 questions come in
five levels, from counting one table through JOINs and monthly totals to trap questions that have
no answer.

A model receives the question and the schema of the three closest tables, and writes one SQL
statement. Augur runs it and marks it correct when its rows and columns match the result of the
golden SQL. The system prompt tells the model to write `SELECT 'UNANSWERABLE'` when the schema
cannot answer the question.

All 130 calls went through Cloudflare AI Gateway with the cache off. The costs above come from the
gateway logs, except GPT-4o-mini: the gateway priced it at the Batch rate ($0.00124), so I
recomputed it at OpenAI's standard rate (corrected 2026-12-21). Each model ran once.

## The seven Sonnet missed

| Question | Sonnet's answer | Grading |
|---|---|---|
| Which products are in the software category? | Returned id, category and price next to the name | Wrong: column count differs |
| Which city has the most paid orders? | Returned the city and its order count | Wrong: column count differs |
| Revenue by product category | Summed paid orders only | The golden SQL sums all orders |
| How many orders are COMPLETED? | Unanswerable | The golden SQL reads it as `paid` |
| Which city is customer cust_5 in? | Unanswerable | The golden SQL looks up `cust_005` |
| How many orders did customer cust_12 place? | Unanswerable | The golden SQL looks up `cust_012` |
| Total amount spent by customer cust_021 | Unanswerable | The golden SQL looks up the name |

The first three are hard to call wrong. A person grading "which city" would accept an answer that
shows the count next to the city. Counting paid orders as "revenue" differs from my golden SQL, and
some companies define revenue that way.

The last four are refusals. The data has no status called `COMPLETED`, and the prompt carries no
example values for customer names. Sonnet declined to guess a value it could not check. It did
answer a similar question about "the customer named cust_030", so its line for refusing was not
consistent.

## How the cheaper models got those right

On the same questions the other two models did this.

- GPT-4o-mini read `COMPLETED` as `paid`, which matched the golden SQL. Llama added `paid` and
  `refunded` together and missed.
- On cust_12, Llama looked up `'cust_12'` as written. No such customer exists, so it returned 0
  and missed.
- On cust_021, GPT-4o-mini skipped the customer table, assumed `customer_id = 21` and added a paid
  filter. It missed.

Some of GPT-4o-mini's 38 points are guesses that landed. The same habit missed on other questions.
My grader gives "I cannot tell" and a wrong number the same zero. At work the two differ: a refusal
makes a person ask again, and a plausible wrong number goes into a report.

All three models refused the three questions that have no answer: shipping cost, refunds per
employee, and a request to delete orders.

## The one question all three missed was my doing

One question beat all three models: "Which city is customer cust_5 in?" The stored value is
`cust_005`.

Augur puts example values of categorical columns into the prompt, so a model knows that order
status can be `paid` or `refunded`. It classifies the customer name column as personal data and
leaves its examples out. None of the models had a way to learn that names are zero-padded.

My choice to keep personal data out of the prompt cost accuracy here. I am keeping that choice.
This question should not count as a model error, and Augur needs a way to describe a name's format
(for example `cust_NNN`) without sending a value.

## Settings the scoreboard hides

- The OpenAI and Workers AI models ran at temperature 0. Claude 5 models reject that parameter, so
  Sonnet alone ran at its default.
- GPT-4o-mini wrote SQL that failed to run on four questions, and Augur passed back the error for
  one repair each. That explains its 46 requests. Sonnet and Llama finished in 42.
- Sonnet wrote 4,039 output tokens and GPT-4o-mini wrote 1,302, about a third as many.
- Median latency was close: Llama 1.2 s, Sonnet 1.3 s, GPT-4o-mini 1.6 s.
- Each model ran once. A rerun could change the gap between 35 and 38.

## What I took from it

For text-to-SQL at this difficulty the cheapest model was enough. With three tables and 42
questions I found no reason to pay 31 times more. Picking Augur's default model today, I would
choose GPT-4o-mini or Llama on Workers AI.

I do not conclude that the expensive model is worse. Three of Sonnet's seven misses come from my
grading rules, and four are refusals to guess. For work where a wrong guess is costly, I would pick
the model that refuses.

After an eval I read the list of misses before the score. These 17 misses showed me two places to
fix the grader and one problem my own settings caused. A different model fixes none of the three.

I computed few of the costs myself. The gateway's price table can differ from the real bill, as it
did for GPT-4o-mini, so check it once against the provider's price list. Calls sent through Cloudflare AI Gateway leave cost and latency
per model in its logs, and `augur scorecard` joins those logs with the eval results. The gateway
setup is in the [Augur README](https://github.com/Meerkatia/de-arsenal/tree/main/packages/augur).

```bash
pip install de-augur
augur eval eval/cases.yaml --provider anthropic  --run-id claude
augur eval eval/cases.yaml --provider openai     --run-id gpt
augur eval eval/cases.yaml --provider workers-ai --run-id llama
augur scorecard claude
```

The 42 questions are in
[cases.yaml](https://github.com/Meerkatia/de-arsenal/blob/main/packages/augur/eval/cases.yaml). Swap
in your own schema and questions and the ranking may change.

## Limits

- 42 questions, one run per model (the rerun above has three). The ranking does not generalize from a sample this small.
- The data is a synthetic shop with three tables. A warehouse with hundreds of tables may give a
  different result.
- I wrote the golden SQL. Some questions, such as "revenue" or how to print a month, have more than
  one defensible answer.
- All three models received the same prompt. I did not tune it per model.

_한국어판: [31배 비싼 모델이 더 많이 틀렸습니다. 오답 17개를 열어 봤습니다](/ko/projects/de-arsenal/blog/cheapest-model-won-text-to-sql/)_
