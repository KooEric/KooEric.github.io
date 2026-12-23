---
layout: post
project: de-arsenal
project_name: DE Arsenal, Ballista
alt: /ko/projects/de-arsenal/blog/spark-on-kubernetes-same-answer/
title: "59 million rows on one machine: DuckDB took 10 seconds, Spark on Kubernetes 105, and both gave the same answer"
date: 2026-12-23 23:40:00 +0900
lang: en
permalink: /projects/de-arsenal/blog/spark-on-kubernetes-same-answer/
image: /assets/de-arsenal-social.png
description: "I ran one YAML transform on DuckDB and on Spark on Kubernetes over TPC-H data, up to 59 million rows on a 4 vCPU machine. DuckDB was 10 to 90 times faster, TPC-H Q1 matched at every scale, and the lab found a bug that had blocked every s3:// Parquet input."
---

Guides for practicing data engineering on one PC tend to list the same stack: kind for
Kubernetes, Spark on Kubernetes, MinIO in place of S3, Kafka for streams, and a dataset big
enough to hurt. [DE Arsenal](https://github.com/Meerkatia/de-arsenal) already had Ballista,
which runs a YAML transform on Spark on Kubernetes and commits the result to Iceberg. Its
nightly CI ran it on three rows. I wanted to see it on real volume, next to DuckDB, on one
machine.

## The lab

DE Arsenal 1.6.0 adds a lab that does this with one command per step:

```bash
packages/ballista/lab/lab.sh up        # Kubernetes cluster, worker image, MinIO, Iceberg REST catalog
packages/ballista/lab/lab.sh run 10    # TPC-H at scale factor 10
packages/ballista/lab/lab.sh down
```

`run` generates the TPC-H `lineitem` table with `tpchgen-cli`, uploads the Parquet files to
MinIO, and runs the same `transform.yaml` twice: on DuckDB with `gladius run`, and on Spark
with `ballista run`. The transform keeps shipped line items, derives `disc_price` and
`charge`, and selects nine columns. Then the lab computes TPC-H Q1, the pricing summary
report, over both outputs and compares every group and every sum. If the engines disagree,
it exits with code 1.

## Results

One run per scale on a Linux VM with 4 vCPU and 15 GB of RAM. Kubernetes was k3s 1.33 on
Docker, with Spark 3.5.3 and two executors of one core and 2 GB each.

| Scale | Parquet in | Rows out | DuckDB | Spark on Kubernetes | Q1 |
|---|---:|---:|---:|---:|---|
| SF0.1 | 20 MB | 591,856 | 0.4 s | 35.5 s | match |
| SF1 | 232 MB | 5,916,591 | 1.4 s | 50.0 s | match |
| SF10 | 2,555 MB | 59,142,609 | 10.1 s | 104.7 s | match |

The Spark time runs from `ballista run` until the Iceberg snapshot is committed, so it
includes scheduling the pods, starting the JVMs and writing the manifest. At SF1 the Q1 answer
equals the published TPC-H reference, for example `A|F 37734107.00 56586554400.73`.

DuckDB was 10 to 90 times faster, which is what one machine should show. Spark spends that
time coordinating executors, and the cost pays off once the data no longer fits on one
machine. The column I cared about is the last one. The same YAML gave the same Q1 answer on
both engines at every scale, so moving a transform from a laptop to EKS or EMR changes where it
runs and leaves the numbers alone.

## What the lab found

**No `s3://` Parquet input could have worked.** Ballista reads Parquet through Hadoop's S3A
connector, and the worker image had no `hadoop-aws` jar. Every run with a Parquet input on S3
would have failed with a missing `S3AFileSystem` class. The nightly CI read only Iceberg
inputs, so it never hit the gap. The image now ships `hadoop-aws` 3.3.4 with the matching AWS
SDK bundle, and CI runs the lab at SF0.1 on every change.

**The decimal types differ.** `l_extendedprice * (1 - l_discount)` comes out as
`DECIMAL(18,4)` in DuckDB and `DECIMAL(32,4)` in Spark, and `charge` as `DECIMAL(18,6)` and
`DECIMAL(38,6)`. The values and sums match. A reader that checks the schema will still see two
different types, so the [limits page](https://github.com/Meerkatia/de-arsenal/blob/main/docs/08-limits.md)
now lists it.

**k3s and Rancher Desktop sign client certificates with EC keys.** The Kubernetes library in
the Spark client reads those only with BouncyCastle, so `lab.sh up` adds the BouncyCastle jars
to the local Spark client.

## Try it

You need Docker, `kubectl`, `kind`, `uv` and Java 17. Give Docker at least 8 GB of memory, or
pass `--executors 1 --executor-memory 1g`. `lab.sh up` creates a kind cluster by default; the
numbers above came from an existing k3s cluster with `LAB_CLUSTER=current`. The setup, the
options and the Korean version are in
[docs/local-lab.md](https://github.com/Meerkatia/de-arsenal/blob/main/docs/local-lab.md).

These are single runs on one VM. They show that the answers agree and roughly what Spark's
fixed overhead costs at each size. They are not a benchmark of Spark on a real cluster.
