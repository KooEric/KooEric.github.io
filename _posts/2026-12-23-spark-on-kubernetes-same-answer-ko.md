---
layout: post
project: de-arsenal
project_name: DE Arsenal, Ballista
alt: /projects/de-arsenal/blog/spark-on-kubernetes-same-answer/
title: "PC 한 대에서 5,914만 행: DuckDB 10초, Spark on Kubernetes 105초, 답은 같았다"
date: 2026-12-23 23:40:00 +0900
lang: ko
permalink: /ko/projects/de-arsenal/blog/spark-on-kubernetes-same-answer/
image: /assets/de-arsenal-social.png
description: "같은 YAML 변환을 TPC-H 데이터로 DuckDB와 Spark on Kubernetes에서 돌렸습니다. 4 vCPU 머신에서 DuckDB가 10~90배 빨랐고, TPC-H Q1은 모든 크기에서 같았습니다. 그리고 s3:// Parquet 입력을 전부 막던 버그를 찾았습니다."
---

PC 한 대로 데이터 엔지니어링을 연습하는 가이드를 보면 구성이 거의 같습니다. Kubernetes는 kind,
분산 처리는 Spark on Kubernetes, S3 대신 MinIO, 스트림은 Kafka, 그리고 부담스러울 만큼 큰
데이터입니다. [DE Arsenal](https://github.com/Meerkatia/de-arsenal)에는 이미 Ballista가 있었습니다.
YAML 변환을 Spark on Kubernetes에서 실행하고 결과를 Iceberg에 커밋하는 도구입니다. 그런데 야간 CI는
세 행짜리 데이터로만 돌렸습니다. 실제 양의 데이터로, DuckDB 옆에서, 컴퓨터 한 대로 돌려 보고 싶었습니다.

## 랩 구성

DE Arsenal 1.6.0에 단계마다 명령 하나로 도는 랩을 넣었습니다.

```bash
packages/ballista/lab/lab.sh up        # Kubernetes 클러스터, 워커 이미지, MinIO, Iceberg REST 카탈로그
packages/ballista/lab/lab.sh run 10    # TPC-H scale factor 10
packages/ballista/lab/lab.sh down
```

`run`은 `tpchgen-cli`로 TPC-H `lineitem` 테이블을 만들어 Parquet로 MinIO에 올리고, 같은
`transform.yaml`을 두 번 실행합니다. 한 번은 DuckDB에서 `gladius run`으로, 한 번은 Spark에서
`ballista run`으로 돌립니다. 변환은 출고된 주문 품목만 남기고 `disc_price`와 `charge`를 계산해
열 9개를 고릅니다. 그다음 두 결과에 TPC-H Q1(가격 요약 보고서)을 계산해 그룹과 합계를 모두
비교합니다. 두 엔진의 답이 다르면 종료 코드 1로 끝납니다.

## 결과

크기마다 한 번씩, 4 vCPU·메모리 15 GB인 Linux VM에서 돌렸습니다. Kubernetes는 Docker 위의
k3s 1.33, Spark는 3.5.3이고 executor는 코어 1개·메모리 2 GB짜리 두 개입니다.

| 크기 | 입력 Parquet | 출력 행 | DuckDB | Spark on Kubernetes | Q1 |
|---|---:|---:|---:|---:|---|
| SF0.1 | 20 MB | 591,856 | 0.4초 | 35.5초 | 같음 |
| SF1 | 232 MB | 5,916,591 | 1.4초 | 50.0초 | 같음 |
| SF10 | 2,555 MB | 59,142,609 | 10.1초 | 104.7초 | 같음 |

Spark 시간은 `ballista run`을 시작해서 Iceberg 스냅샷이 커밋될 때까지입니다. 파드 스케줄링,
JVM 시작, 매니페스트 쓰기가 모두 들어 있습니다. SF1의 Q1 답은 TPC-H가 공개한 정답과 같습니다.
예를 들어 `A|F 37734107.00 56586554400.73`입니다.

DuckDB가 10~90배 빨랐고, 컴퓨터 한 대에서는 그게 맞습니다. Spark는 그 시간을 executor끼리
맞추는 데 쓰고, 이 비용은 데이터가 한 대에 다 들어가지 않을 때부터 값을 합니다. 제가 보려던 건
마지막 열입니다. 같은 YAML이 모든 크기에서 두 엔진 모두 같은 Q1 답을 냈습니다. 노트북에서 만든
변환을 EKS나 EMR로 옮겨도 실행 장소만 바뀌고 숫자는 그대로라는 뜻입니다.

## 랩에서 찾은 것

**`s3://` Parquet 입력은 처음부터 돌 수 없었습니다.** Ballista는 Hadoop의 S3A 커넥터로 Parquet를
읽는데, 워커 이미지에 `hadoop-aws` jar가 없었습니다. S3의 Parquet를 입력으로 쓰는 실행은 모두
`S3AFileSystem` 클래스가 없다며 실패했을 겁니다. 야간 CI는 Iceberg 입력만 읽어서 이 문제를 만나지
않았습니다. 지금은 이미지에 `hadoop-aws` 3.3.4와 맞는 AWS SDK 번들이 들어 있고, CI가 변경마다
SF0.1로 랩을 돌립니다.

**decimal 타입이 다릅니다.** `l_extendedprice * (1 - l_discount)`는 DuckDB에서 `DECIMAL(18,4)`,
Spark에서 `DECIMAL(32,4)`가 되고, `charge`는 `DECIMAL(18,6)`과 `DECIMAL(38,6)`이 됩니다. 값과
합계는 같습니다. 그래도 스키마를 검사하는 쪽에서는 타입이 다르게 보이므로
[한계 문서](https://github.com/Meerkatia/de-arsenal/blob/main/docs/08-limits.md)에 적어 두었습니다.

**k3s와 Rancher Desktop은 클라이언트 인증서를 EC 키로 서명합니다.** Spark 클라이언트의 Kubernetes
라이브러리는 BouncyCastle이 있어야 이 키를 읽습니다. 그래서 `lab.sh up`이 로컬 Spark 클라이언트에
BouncyCastle jar를 넣습니다.

## 직접 돌려 보기

Docker, `kubectl`, `kind`, `uv`, Java 17이 필요합니다. Docker 메모리는 8 GB 이상을 주거나
`--executors 1 --executor-memory 1g`를 넘기세요. `lab.sh up`은 기본으로 kind 클러스터를 만들고,
위 숫자는 이미 있던 k3s 클러스터에서 `LAB_CLUSTER=current`로 잰 것입니다. 준비 과정과 옵션은
[docs/local-lab.ko.md](https://github.com/Meerkatia/de-arsenal/blob/main/docs/local-lab.ko.md)에 있습니다.

VM 한 대에서 한 번씩 잰 결과입니다. 두 엔진의 답이 같다는 것과 크기별로 Spark의 고정 비용이
대략 얼마인지를 보여 줄 뿐, 실제 클러스터에서 Spark 성능을 잰 벤치마크는 아닙니다.
