---
layout: project
project: de-arsenal
lang: ko
alt: /projects/de-arsenal/
title: DE Arsenal
description: "죽여도 다시 돌리고, 게시 전에 확인하는 데이터 파이프라인. AI가 방금 바꾼 SQL까지 확인합니다."
---

<figure class="gif">
  <img src="/assets/gifs/kill-rerun.gif" alt="API 80페이지를 받다가 kill -9로 죽인 뒤 같은 명령을 다시 실행: 30페이지는 건너뛰고 50페이지를 받아 80,000행, 중복 ID 없음">
  <figcaption>API 80페이지 중간에 <code>kill -9</code>로 죽인 실행. 같은 명령을 다시 돌리면 끝난 30페이지는 건너뛰고, 80,000행에 고유 ID 80,000개로 끝납니다.</figcaption>
</figure>

DE Arsenal은 파일, API, DB를 Parquet로 수집하고 DuckDB로 변환하며, 새 배치가 무엇을 바꾸는지 반영하기 전에 보여 줍니다. 파이프라인은 한 머신의 YAML 파일이고, 띄워 둘 서버가 없습니다.

## 1분 만에 써 보기

```bash
uv tool install de-arsenal          # 또는 pip install de-arsenal
arsenal init csv-cleanup            # input/에 샘플 CSV가 든 프로젝트
arsenal run                         # 수집 후 변환
arsenal query "SELECT * FROM './data/clean/*.parquet' LIMIT 10"
```

설치 없이 써 보려면 명령 앞에 `uvx --from de-arsenal`을 붙이면 됩니다.

## 하는 일

- **언제 죽여도 된다.** 페이지, 파일, 배치마다 쓰기가 끝나면 기록합니다. 멈췄다 다시 돌리면 끝난 단위는 건너뜁니다. 실제 데이터로 장애를 넣은 실험 네 번에서 재실행 후 중복도 누락도 0행이었습니다.
- **반영 전에 변경을 본다.** `arsenal dataset preview`는 새 배치가 추가, 삭제, 수정할 행을 세고, `apply`는 본 그대로만 게시하거나 거절합니다.
- **SQL 변경이 낸 결과를 확인한다.** `libra diff`는 기존 SQL과 새 SQL을 웨어하우스(DuckDB, Databricks, Snowflake, Redshift, Trino) 안에서 실행하고 집계 차이만 가져옵니다. 행 수, 중복 키, 바뀐 값의 수입니다.
- **에이전트를 채점한다.** Augur는 질문을 SQL로 바꾸고, 게이트웨이를 설정하면 모델 호출을 AI Gateway로 보내며, `augur scorecard`가 정확도, 안전, 비용, 안정성으로 채점합니다.

## 에이전트에게 말로 맡기기

<figure class="gif">
  <img src="/assets/gifs/agent-excel-merge-ko.gif" alt="de-arsenal 플러그인을 붙인 Claude Code에 cp949 직원 CSV 세 개를 합치고 사번 중복을 빼 달라고 한 화면: 파일을 프로파일하고 UTF-8 사본을 만든 뒤 480행에서 400건, 사번 앞자리 0 유지를 보고">
  <figcaption>"이 파일들을 합치고 중복을 빼 줘." 에이전트가 파일을 살피고, 결과를 미리 보여 주고, 행 수로 보고합니다.</figcaption>
</figure>

```text
/plugin marketplace add KooEric/de-arsenal
/plugin install de-arsenal@de-arsenal
```

스킬이 쓰는 건 직접 읽고 고칠 수 있는 평범한 YAML이고, `arsenal check`로 실행 없이 검증합니다. Codex, Cursor, ChatGPT 업로드는 [README](https://github.com/KooEric/de-arsenal/blob/main/README.ko.md)에 있습니다.

## 안에 든 도구

도구마다 따로 설치해서 쓸 수 있고, 서로 Parquet 파일로만 데이터를 주고받습니다.

| 도구 | 하는 일 |
|---|---|
| **Arsenal** | 프로젝트 CLI: `init`, `run`, `status`, `query`, `dataset` 검토와 게시 |
| **Pugio** | REST, 파일, DB에서 Parquet, DuckDB, Postgres, S3, Redshift로 수집 |
| **Gladius** | YAML 변환을 DuckDB SQL로 컴파일, 증분 실행 |
| **Libra** | SQL 변경의 결과 차이를 웨어하우스 안에서 비교 |
| **Augur** | 질문을 SQL로, 평가 하네스와 `augur scorecard` |
| **Censor** | 프로젝트 파일과 실행 상태를 근거와 함께 채점 |
| **Vigil** | 보안 로그 탐지 규칙, ATT&CK 커버리지 |

그 밖에 Onager, Scutum, Scorpio, Spatha, Hasta, Ballista, Aquila, Pilum까지 PyPI에 모두 16개 패키지가 있습니다. 전체 표는 [README](https://github.com/KooEric/de-arsenal/blob/main/README.ko.md)에 있습니다.
