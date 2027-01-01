---
layout: project
project: de-arsenal
lang: ko
alt: /projects/de-arsenal/
title: "DE Arsenal: 이어서 실행되는 데이터 파이프라인과 SQL 결과 비교"
image: /assets/meerkatia/de-arsenal.webp
description: "DE Arsenal은 중간에 멈춰도 이어서 실행되는 데이터 파이프라인으로, AI가 바꾼 SQL의 결과까지 게시 전에 확인할 수 있습니다."
canonical_url: https://meerkatia.github.io/ko/projects/de-arsenal/
sitemap: false
---

<figure class="gif">
  <img src="/assets/terminal/resume.gif" width="1450" height="786" alt="API 80페이지를 받던 pugio run을 강제로 죽이고, pugio status로 28페이지가 끝난 것을 확인한 뒤, 같은 명령이 28페이지를 건너뛰고 52페이지를 써서 80,000행과 고유 ID 80,000개를 세는 장면">
  <figcaption>DE Arsenal 1.10.1로 API 80페이지를 받다가 28페이지에서 죽였습니다. 같은 명령으로 나머지 52페이지를 받아 80,000행, 고유 ID 80,000개로 끝납니다. <code>kill -9</code> 뒤에는 이전 실행의 잠금이 풀릴 때까지 최대 1분이 걸리는데, 영상에서는 그 시간을 잘라 냈습니다.</figcaption>
</figure>

DE Arsenal은 파일, API, DB의 데이터를 Parquet로 적재하고 DuckDB로 변환합니다. 새 배치가 게시된 데이터를 어떻게 바꾸는지는 반영하기 전에 확인할 수 있습니다. 파이프라인은 한 대의 머신에 있는 YAML 파일로 정의하며, 따로 운영할 서버가 없습니다.

## 바로 써 보기

```bash
uv tool install de-arsenal          # 또는 pip install de-arsenal
arsenal init csv-cleanup            # input/에 샘플 CSV가 있는 프로젝트 생성
arsenal run                         # 적재 후 변환
arsenal query "SELECT * FROM './data/clean/*.parquet' LIMIT 10"
```

설치하지 않고 실행하려면 각 명령 앞에 `uvx --from de-arsenal`을 붙이면 됩니다.

## 주요 기능

- 페이지, 파일, 배치마다 쓰기가 끝난 시점을 기록합니다. 실행이 중간에 멈춰도 다시 실행하면 끝난 부분은 건너뜁니다. 실제 데이터로 실행을 강제 중단한 테스트 네 번에서 재실행 결과에 중복이나 누락된 행이 없었습니다.
- `arsenal dataset preview`는 새 배치가 추가, 삭제, 수정할 행 수를 보여 줍니다. `arsenal dataset apply`는 미리 본 내용만 게시하고, 그 사이에 데이터가 바뀌었으면 게시하지 않습니다.
- `libra diff`는 기존 SQL과 새 SQL을 웨어하우스(DuckDB, Databricks, Snowflake, Redshift, Trino) 안에서 실행하고, 행 수, 중복 키, 바뀐 값의 개수 같은 집계 차이만 가져옵니다.
- `libra publish`는 SQL 모델의 결과를 기존 테이블 옆에 먼저 만들어 비교하고, 통과할 때만 테이블을 교체합니다. 행이나 컬럼이 사라지거나, 컬럼이 통째로 비거나, 키가 중복되면 교체하지 않습니다. DuckDB와 Spark(Iceberg)에서 됩니다. Spark와 Iceberg에서는 새 행이 들어온 시간 구간만 다시 만들고, 입력이 그대로인 모델은 건너뛸 수도 있습니다.
- Hasta는 Kafka와 Redpanda 토픽을 마이크로배치로 읽고, offset은 배치를 다 쓴 뒤에만 자체 체크포인트에 옮깁니다. 실제 Redpanda 브로커에서 프로듀서가 계속 쓰는 동안 8번 강제 종료했는데, 주문 20,000건이 모두 정확히 한 번씩 들어왔습니다. 배치마다 Iceberg 스냅샷 하나로 쓸 수도 있고, `hasta status`로 아직 읽지 못한 메시지 수를 볼 수 있습니다. 설치는 `pip install "de-hasta[kafka]"`입니다. [어떻게 시험했나](/ko/projects/de-arsenal/blog/kafka-crash-exactly-once/)
- Ballista는 같은 YAML 변환을 Spark on Kubernetes에서 실행합니다. [로컬 랩](https://github.com/Meerkatia/de-arsenal/blob/main/docs/local-lab.ko.md)에서 TPC-H 데이터로 DuckDB와 비교했더니, 4 vCPU 머신 한 대에서 5,914만 행을 DuckDB는 10초, Spark는 105초에 처리했고 답은 같았습니다. [랩에서 찾은 것](/ko/projects/de-arsenal/blog/spark-on-kubernetes-same-answer/)
- Augur는 질문을 SQL로 바꿉니다. AI 게이트웨이를 설정하면 모델 호출이 게이트웨이를 거치고, `augur scorecard`가 평가 실행마다 정확도, 안전, 비용, 안정성 점수를 매깁니다.

## 에이전트에게 맡기기

<figure class="gif">
  <img loading="lazy" src="/assets/gifs/agent-excel-merge-ko.gif" alt="de-arsenal 플러그인을 붙인 Claude Code에 cp949 직원 CSV 세 개를 합치고 사번 중복을 빼 달라고 한 화면: 파일을 프로파일하고 UTF-8 사본을 만든 뒤 480행에서 400건, 사번 앞자리 0 유지를 보고">
  <figcaption>파일 세 개를 합치고 중복을 빼 달라고 하면, 에이전트가 파일을 분석하고 결과를 미리 보여 준 뒤 행 수를 보고합니다.</figcaption>
</figure>

```text
/plugin marketplace add Meerkatia/skills
/plugin install de-arsenal@meerkatia
```

스킬이 만드는 결과물은 직접 읽고 고칠 수 있는 YAML 파일이고, `arsenal check`로 실행하지 않고 검증할 수 있습니다. Codex, Cursor, ChatGPT 설정은 [README](https://github.com/Meerkatia/de-arsenal/blob/main/README.ko.md)에 있습니다.

머지하기 전에 SQL 변경을 확인할 때는 에이전트가 fons 소스에서 `libra diff`를 한 번 호출하면 됩니다. Libra가 두 버전을 웨어하우스 안에서 실행해 건수와 합계를 돌려주고, arche가 찾은 변경 줄을 함께 보여 줍니다. 모델 변경 5건에서 15/15를 맞혔고, 쿼리를 직접 짠 에이전트보다 입력 토큰은 29%, 비용은 32% 적었습니다. 에이전트가 DB에 직접 접근하지도 않았습니다. 자세한 내용은 [fons 페이지](/ko/projects/fons/)에 있습니다.

## 포함된 도구

각 도구는 따로 설치해서 쓸 수도 있으며, 도구끼리는 Parquet 파일로만 데이터를 주고받습니다.

| 도구 | 하는 일 |
|---|---|
| Arsenal | 프로젝트 CLI: `init`, `run`, `status`, `query`, 검토와 게시를 위한 `dataset` |
| Pugio | REST API, 파일, DB 데이터를 Parquet, DuckDB, Postgres, S3, Redshift로 적재 |
| Gladius | YAML 변환을 DuckDB SQL로 컴파일하고 증분 실행 |
| Libra | SQL 변경 전후의 결과를 웨어하우스 안에서 비교하고, 결과가 통과한 모델만 게시 |
| Augur | 질문을 SQL로 변환, 평가 하네스와 `augur scorecard` 제공 |
| Censor | 프로젝트 파일과 실행 상태를 보고 근거와 함께 점수를 매김 |
| Vigil | 보안 로그에 탐지 규칙을 실행하고 ATT&CK 커버리지를 보고 |
| Hasta | Kafka·Redpanda 토픽, cursor API, Postgres outbox를 마이크로배치로 읽고 offset은 자체 체크포인트에 저장 |
| Ballista | Gladius 변환을 Spark on Kubernetes에서 실행하고 Iceberg에 커밋 |

이 밖에 Onager, Scutum, Scorpio, Spatha, Aquila, Pilum을 합쳐 PyPI에 16개 패키지가 있습니다. 전체 목록은 [README](https://github.com/Meerkatia/de-arsenal/blob/main/README.ko.md)를 참고하세요.
