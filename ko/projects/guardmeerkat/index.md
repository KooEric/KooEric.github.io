---
layout: project
project: guardmeerkat
image: /assets/meerkatia/guardmeerkat.webp
lang: ko
alt: /projects/guardmeerkat/
title: "Guardmeerkat · 출시 전 앱과 스킬 보안 점검"
description: "앱 코드와 설치할 스킬을 검토하고, 확인된 위험과 수정 방법을 살펴봅니다."
canonical_url: https://meerkatia.github.io/ko/projects/guardmeerkat/
sitemap: false
---

<figure class="gif">
  <img src="/assets/terminal/tablemate.gif" width="1450" height="1220" alt="예제 앱에 guardmeerkat scan을 돌리면 NO-GO와 함께 문제 15개가 나온다. 고친 파일을 복사한 뒤 다시 스캔하면 NO-GO에서 GO로 바뀌고 15개가 고쳐졌으며 새 문제는 없다고 나온다.">
  <figcaption>구멍을 일부러 심은 식당 예약 앱을 guardmeerkat 1.1.0으로 스캔하고, 고친 뒤 다시 스캔했습니다. 녹화에는 제목만 추렸고, 전체 결과에는 항목마다 파일과 줄, 고치는 법이 나옵니다.</figcaption>
</figure>

Guardmeerkat은 출시 전에 앱을 점검하고 GO 또는 NO-GO로 답합니다. 노출된 키, 열려 있는 DB 규칙, 보낸 사람을 확인하지 않는 결제 웹훅, 남의 데이터를 내주는 경로를 찾습니다.

## 첫 점검

```text
/plugin marketplace add Meerkatia/skills
/plugin install guardmeerkat@meerkatia
```

앱 폴더에서 새 대화를 열고 “이 앱을 출시해도 안전해?”라고 물어보세요. 에이전트가 스캐너의 단서를 코드에서 확인하고, 스캐너가 판단하지 못하는 경로와 DB 규칙도 읽습니다. 출시 전에 고칠 항목은 파일과 줄 번호로 알려 줍니다.

에이전트 없이 스캔만 하려면 프로젝트 폴더에서 아래 명령을 실행하세요. Python 3만 있으면 되고, 설치하거나 전송하는 것은 없습니다.

```bash
curl -fsSL https://raw.githubusercontent.com/Meerkatia/guardmeerkat/main/skills/guardmeerkat/scripts/scan.py | python3 - .
```

## 결과 읽기

**NO-GO**라면 지적된 코드를 수정하고 같은 범위를 다시 검사하세요. **GO**는 검사 범위에서 출시를 막을 문제가 확인되지 않았다는 뜻입니다. 실제 배포 설정과 사용자별 접근 권한은 따로 확인하세요.

## 에이전트가 일하는 동안

Claude Code에서는 플러그인이 훅도 함께 설치합니다.

- **밖으로 나가는 비밀.** 비밀 파일이나 에이전트가 앞에서 읽은 비밀 값을 밖으로 보내는 명령이면, Claude Code가 멈추고 먼저 물어봅니다. [명령 아홉 개를 넣어 본 결과](https://meerkatia.github.io/ko/projects/guardmeerkat/blog/agent-sends-env-file/)
- **덫으로 둔 가짜 키.** `guardmeerkat canary plant`는 env 파일에 가짜 키 하나를 심습니다. 정상적인 작업에는 쓸 일이 없는 값이라, 이 값을 담은 도구 호출이 나오면 멈추고 물어봅니다.
- **새로 설치한 스킬.** 세션을 시작할 때, 그리고 무언가를 설치한 뒤에 스킬, 플러그인, MCP 서버를 검사합니다. 설치하기 전이라면 내려받은 폴더를 지정하고 “이 스킬을 설치해도 돼?”라고 물어보세요.

훅은 도구 호출만 봅니다. 스크립트가 실행된 뒤에 하는 일은 보지 못합니다.

## 얼마나 찾나

다른 사람들이 일부러 취약하게 만든 앱을 실행 전에 골라 고정해 두고 쟀습니다.

| 앱 | 스캐너만 | 에이전트와 함께 | 에이전트만 |
|---|---|---|---|
| 앱 4개, 3개는 Supabase | 37개 중 12개 | 37개 중 29개 | 안 잼 |
| 백엔드를 직접 짠 앱 6개 | 73개 중 8개 | 73개 중 66개 | 73개 중 72개 |
| 지시문을 새로 쓴 뒤 앱 7개 | 143개 중 29개 | 143개 중 137개 | 143개 중 122개 |
| 1.0.0으로 세 번씩 돌린 앱 6개 | | 171개 중 156~159개 | 안 잼 |

대부분은 모델이 찾아냅니다. 직접 짠 백엔드에서는 스캐너가 대부분 놓치니 에이전트에게 읽히세요. 셋째 줄에서 더 찾은 15개 중 11개는 앱 하나에서 나왔고, 보고서는 두 배 넘게 길었습니다. 프로젝트 밖의 사람이 채점한 결과는 없습니다. 구멍과 채점 내역은 모두 [benchmark 폴더](https://github.com/Meerkatia/guardmeerkat/tree/main/benchmark)에 있습니다.

## PR마다 점검하기

```yaml
- uses: actions/checkout@v4
  with: { fetch-depth: 0 }
- uses: Meerkatia/guardmeerkat@v1.1.0
  with: { diff: "true", comment: "true" }
```

PR이 바꾼 파일만 보고 댓글 하나를 남기며, 푸시할 때마다 그 댓글을 고칩니다. 댓글을 달려면 `pull-requests: write` 권한이 필요합니다.
