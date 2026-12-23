---
layout: post
project: de-arsenal
project_name: DE Arsenal, Hasta
alt: /ko/projects/de-arsenal/blog/kafka-crash-exactly-once/
title: "I crashed a Kafka stream eight times. All 20,000 orders landed once"
date: 2026-12-23 23:50:00 +0900
lang: en
permalink: /projects/de-arsenal/blog/kafka-crash-exactly-once/
image: /assets/de-arsenal-social.png
description: "A consumer that dies between writing a batch and committing its offset reads the same messages again. DE Arsenal 1.6.0 reads Kafka and Redpanda topics with Hasta. I stopped it eight times in that gap on a real Redpanda broker while a producer kept writing, and counted every offset."
---

A stream consumer can die after it writes a batch and before it commits the offset. The
next run reads the same messages again and writes them a second time. With a Kafka consumer
group that is the default, at-least-once behavior, and the duplicates end up in your tables.

DE Arsenal 1.6.0 adds a Kafka and Redpanda source to Hasta, its streaming tool. I tested it on
that gap.

## The test

- Redpanda v25.2.10 in Docker, one topic with three partitions.
- 10,000 synthetic orders written before the stream started, and 10,000 more from a producer
  that kept writing while it ran.
- Hasta read batches of up to 700 messages and wrote each batch to Parquet.
- After the Parquet write and before the checkpoint, the sink stopped the runner at random
  with an exit, for about 3 batches in 10, up to 8 times. A new runner then started on the same
  state, the way a restarted process would.

Run on 2026-12-23:

| Counted | Result |
|---|---:|
| Runner starts | 13 |
| Crashes between the write and the checkpoint | 8 |
| Batch writes | 37 (29 batches, 8 rewrites) |
| Rows in Parquet | 20,000 |
| Distinct (partition, offset) pairs | 20,000 |
| Order ids 0 to 19,999, each present | yes |
| Parquet files | 29 |

The 8 rewrites landed in the same 29 files. Each crashed batch came back with the same batch id,
and its file was replaced. No second copy appeared next to it.

A second test kills the `hasta run` command with `kill -9`, twice, while it reads 5,000
messages, then writes 1,000 more and runs it again. It ends with 6,000 rows, each once. Both
tests are in
[`test_kafka_redpanda.py`](https://github.com/Meerkatia/de-arsenal/blob/main/packages/hasta/tests/test_kafka_redpanda.py)
and run in CI on every change.

## Why it holds

- **Hasta keeps the offsets.** They live in its own checkpoint and move only after the sink has
  written the batch. Nothing is committed to the broker, so `hasta checkpoint show` is where you
  read the position of a stream.
- **A batch has an end.** A poll reads at most up to each partition's high watermark as it was
  when the poll started, and stops earlier at `max_records`, `max_bytes` or `max_wait_seconds`.
  A producer that never stops cannot make a batch grow.
- **A crash replays the same range.** Hasta records the offset range of a batch before writing
  it. When the next run finds a batch that was written but not committed, it re-reads exactly
  that range instead of polling a new, bigger batch. The batch keeps its id, and the Parquet
  sink overwrites the file.
- **Missing offsets stop the run.** If retention or compaction deleted offsets the checkpoint
  still needs, the poll fails with the range in the error. `hasta checkpoint reset --confirm`
  starts again from the oldest message.

## What it does not do

It reads one topic per stream with one runner, so there is no consumer group splitting
partitions across machines. Avro, Protobuf and schema registries are not supported; values are
JSON, or raw text with `value_format: raw`. It loads messages as rows and does not apply
insert, update and delete events the way CDC does. After a `checkpoint reset`, the Parquet sink
appends the replay beside the old files, so clear the output first if you do not want both.

## Try it

```bash
pip install "de-hasta[kafka]"
```

```yaml
source:
  type: kafka
  bootstrap_servers: localhost:19092
  topic: orders
  start: earliest
```

A full spec with a contract and late-event handling is
[examples/hasta/kafka-orders.yaml](https://github.com/Meerkatia/de-arsenal/blob/main/examples/hasta/kafka-orders.yaml),
and the [Hasta README](https://github.com/Meerkatia/de-arsenal/blob/main/packages/hasta/README.md#kafka-and-redpanda)
covers SASL settings and the checkpoint commands.
