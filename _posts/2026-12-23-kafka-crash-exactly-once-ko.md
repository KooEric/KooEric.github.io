---
layout: post
project: de-arsenal
project_name: DE Arsenal, Hasta
alt: /projects/de-arsenal/blog/kafka-crash-exactly-once/
title: "Kafka 스트림을 8번 죽였는데, 주문 20,000건이 모두 한 번씩만 들어왔다"
date: 2026-12-23 23:50:00 +0900
lang: ko
permalink: /ko/projects/de-arsenal/blog/kafka-crash-exactly-once/
image: /assets/de-arsenal-social.png
description: "batch를 쓰고 offset을 커밋하기 전에 죽은 컨슈머는 같은 메시지를 다시 읽습니다. DE Arsenal 1.6.0의 Hasta로 Kafka·Redpanda 토픽을 읽게 하고, 실제 Redpanda에서 프로듀서가 계속 쓰는 동안 그 틈에서 8번 죽인 뒤 offset을 하나씩 셌습니다."
---

스트림 컨슈머는 batch를 쓴 직후, offset을 커밋하기 직전에 죽을 수 있습니다. 그러면 다음 실행이
같은 메시지를 다시 읽어 한 번 더 씁니다. Kafka consumer group의 기본 동작(at-least-once)이 이렇고,
중복은 결국 테이블에 남습니다.

DE Arsenal 1.6.0에서 스트리밍 도구 Hasta가 Kafka와 Redpanda 토픽을 읽게 됐습니다. 바로 이 틈을
시험했습니다.

## 시험 방법

- Docker로 띄운 Redpanda v25.2.10, 파티션 3개짜리 토픽 하나.
- 스트림을 시작하기 전에 가상 주문 10,000건을 쓰고, 실행하는 동안 프로듀서가 10,000건을 더 씁니다.
- Hasta는 최대 700건씩 batch로 읽어 Parquet에 씁니다.
- Parquet를 쓴 뒤 체크포인트를 옮기기 전에, sink가 무작위로(batch 10개 중 3개꼴, 최대 8번) 러너를
  종료시킵니다. 그러면 재시작한 프로세스처럼 새 러너가 같은 상태에서 다시 시작합니다.

2026-12-23에 돌린 결과입니다.

| 센 것 | 결과 |
|---|---:|
| 러너 시작 | 13번 |
| 쓰기와 체크포인트 사이에서 죽은 횟수 | 8번 |
| batch 쓰기 | 37번 (batch 29개, 다시 쓰기 8번) |
| Parquet 행 | 20,000 |
| 서로 다른 (파티션, offset) | 20,000 |
| 주문 id 0~19,999가 하나씩 다 있음 | 예 |
| Parquet 파일 | 29개 |

다시 쓴 8번은 같은 29개 파일에 들어갔습니다. 죽은 batch는 같은 batch id로 돌아와 파일을 덮어썼고,
옆에 두 번째 사본이 생기지 않았습니다.

두 번째 시험은 5,000건을 읽는 `hasta run` 명령을 `kill -9`로 두 번 죽이고, 1,000건을 더 쓴 뒤 다시
실행합니다. 결과는 6,000행, 모두 한 번씩입니다. 두 시험 모두
[`test_kafka_redpanda.py`](https://github.com/Meerkatia/de-arsenal/blob/main/packages/hasta/tests/test_kafka_redpanda.py)에
있고 변경마다 CI에서 돕니다.

## 중복이 생기지 않는 이유

- **offset은 Hasta가 갖고 있습니다.** 브로커가 아니라 Hasta의 체크포인트에 두고, sink가 batch를 다 쓴
  뒤에만 옮깁니다. 브로커에는 아무것도 커밋하지 않으므로 스트림 위치는 `hasta checkpoint show`로 봅니다.
- **batch에는 끝이 있습니다.** 한 번의 poll은 시작할 때 본 파티션별 high watermark까지만 읽고,
  `max_records`, `max_bytes`, `max_wait_seconds`에 먼저 닿으면 거기서 멈춥니다. 프로듀서가 계속 써도
  batch가 커지지 않습니다.
- **죽으면 같은 범위를 다시 읽습니다.** Hasta는 batch를 쓰기 전에 offset 범위를 기록해 둡니다. 다음
  실행이 쓰기는 했지만 커밋하지 못한 batch를 찾으면, 더 큰 새 batch를 읽지 않고 그 범위를 그대로 다시
  읽습니다. batch id가 같으니 Parquet sink는 파일을 덮어씁니다.
- **지워진 offset이 있으면 멈춥니다.** retention이나 compaction으로 체크포인트에 필요한 offset이
  지워졌으면, 그 범위를 밝히며 poll이 실패합니다. `hasta checkpoint reset --confirm`은 가장 오래된
  메시지부터 다시 시작합니다.

## 하지 않는 것

스트림 하나에 토픽 하나, 러너 하나입니다. 여러 머신이 파티션을 나눠 읽는 consumer group 방식은
없습니다. Avro, Protobuf, 스키마 레지스트리도 지원하지 않습니다. 값은 JSON이거나,
`value_format: raw`로 텍스트 그대로 받습니다. 메시지를 행으로 적재할 뿐 CDC처럼 insert·update·delete를
적용하지는 않습니다. `checkpoint reset` 뒤에는 Parquet sink가 다시 읽은 데이터를 기존 파일 옆에
덧붙이므로, 둘 다 남기기 싫다면 출력부터 비우세요.

## 써 보기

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

계약(contract)과 늦게 온 이벤트 처리까지 넣은 전체 스펙은
[examples/hasta/kafka-orders.yaml](https://github.com/Meerkatia/de-arsenal/blob/main/examples/hasta/kafka-orders.yaml)에,
SASL 설정과 체크포인트 명령은
[Hasta README](https://github.com/Meerkatia/de-arsenal/blob/main/packages/hasta/README.md#kafka-and-redpanda)에 있습니다.
