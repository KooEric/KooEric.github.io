---
layout: post
project: arche
project_name: arche
alt: /projects/arche/blog/code-map-in-browser/
title: "파일 139개짜리 저장소를 브라우저 탭에서 9초 만에 지도로 그렸습니다"
date: 2026-12-25 22:30:00 +0900
lang: ko
permalink: /ko/projects/arche/blog/code-map-in-browser/
image: /assets/arche/web-map-ko.png
description: "GitHub 주소를 넣으면 브라우저가 파일을 받아 arche 지도를 그립니다. Python으로 짠 arche를 고치지 않고 브라우저에서 돌린 방법, 저장소 네 곳에서 잰 시간, 아직 안 되는 것을 적었습니다."
---

arche 지도를 보려면 지금까지는 스킬이나 PyPI 패키지를 설치해야 했습니다. 이제는 공개 저장소라면
[웹 페이지](https://meerkatia.github.io/arche/web/?lang=ko)에 GitHub 주소를 넣어도 됩니다.

<figure>
<img src="/assets/arche/web-start-ko.png" alt="arche 웹 첫 화면: '저장소 주소를 넣으면 코드 지도가 나옵니다'라는 제목 아래에 github.com/owner/repo 입력창과 지도 그리기 버튼이 있고, 오른쪽에 지도를 든 미어캣 타불라가 있다.">
<figcaption>주소를 넣고 <strong>지도 그리기</strong>를 누르면 이 탭에서 분석을 시작합니다.</figcaption>
</figure>

아래 링크를 누르면 그 저장소를 그립니다.

- [dbt-labs/jaffle_shop_duckdb](https://meerkatia.github.io/arche/web/?lang=ko#dbt-labs/jaffle_shop_duckdb): dbt 예제 상점. **데이터 흐름** 탭에서 CSV 시드가 결과 테이블이 되는 길을 볼 수 있습니다.
- [pallets/click](https://meerkatia.github.io/arche/web/?lang=ko#pallets/click): Python 명령줄 라이브러리. **핫스팟** 탭이 `src/click/core.py`를 맨 위에 놓습니다.

주소의 `#` 뒤가 저장소 이름이라, 링크를 보내면 받는 사람의 브라우저가 같은 저장소를 그립니다.

<figure>
<img src="/assets/arche/web-map-ko.png" alt="브라우저에서 그린 jaffle_shop_duckdb의 데이터 흐름: 위에 CSV 시드 3개, 가운데 stg 모델 3개, 아래에 결과 테이블 customers와 orders가 있다. customers를 골라 옆 패널에 조인과 집계의 근거 줄이 나온다." loading="lazy">
<figcaption>브라우저에서 그린 jaffle_shop_duckdb. <code>customers</code>를 고르면 조인과 집계를 하는 줄이 옆에 나옵니다.</figcaption>
</figure>

## 서버 대신 브라우저에서 Python을 돌렸습니다

arche는 표준 라이브러리만 쓰는 Python 프로그램입니다. 덕분에 Python을 WebAssembly로 컴파일한
[Pyodide](https://pyodide.org/) 위에서 고치지 않고 돌아갑니다. 페이지는 이 순서로 일합니다.

1. GitHub API를 세 번 불러 저장소 정보, 커밋, 파일 목록을 받습니다.
2. `raw.githubusercontent.com`에서 파일을 16개씩 동시에 받습니다. 이미지와 압축 파일은 빈 파일로 둡니다.
3. Pyodide의 가상 폴더에 파일을 쓰고, 명령줄과 같은 `arche.main`을 부릅니다.
4. arche가 만든 `map.html`과 `report.html`을 페이지 안에 띄웁니다.

코드는 GitHub에서 브라우저로 옵니다. 제가 운영하는 서버는 이 과정에 없습니다.

결과가 명령줄과 같은지는 arche 저장소로 비교했습니다. 1.11.0 기준으로 양쪽 모두 파일 553개를 읽었고,
확인된 연결도 754개로 같았습니다. 추정 연결은 브라우저가 92개, 명령줄이 88개였습니다. Git 기록을 뺀
복사본에서 명령줄을 돌리니 92개가 나왔습니다. Git 파일 목록에는 심볼릭 링크 세 개가 들어 있고,
그 이름이 다른 모듈과 겹쳐서 추정 네 개가 빠집니다.

## 지도와 리포트를 오가는 링크가 깨졌습니다

arche는 `map.html`과 `report.html`을 같은 폴더에 만들고 서로 링크를 겁니다. 브라우저 안에는 폴더가
없어서 두 페이지는 `blob:` 주소를 받고, `report.html`이라는 링크는 갈 곳을 잃습니다.

링크를 `blob:` 주소로 바꾸자 이번에는 넘어간 페이지의 스크립트가 돌지 않았습니다. 지도에서 리포트로
넘어가면 브라우저가 지도의 보안 정책(CSP)을 리포트에도 적용하고, 그 정책은 지도 스크립트만
허용합니다. 지금은 바깥 페이지가 링크 클릭을 받아 프레임의 주소를 바꿉니다.

## 걸린 시간

| 저장소 | 읽은 파일 | 시간 |
|---|---|---|
| dbt-labs/jaffle_shop_duckdb | 10개 | 5초 |
| fivetran/dbt_stripe | 139개 | 9초 |
| pallets/click | 100개 | 10초 |
| django/django | 7,109개 중 2,934개 | 131초 |

CPU 코어 4개짜리 클라우드 컴퓨터의 Chromium에서 한 번씩 잰 값이고, 파일 받는 시간을 포함합니다.
Pyodide는 같은 컴퓨터에 두고 쟀습니다. 처음 방문하면 약 13MB를 받는 시간이 더 걸립니다.
Django는 받는 데 90초, 분석에 40초쯤 썼습니다.

## 아직 안 되는 것

- 공개 저장소만 그릴 수 있습니다.
- GitHub은 로그인하지 않은 브라우저의 요청을 한 시간에 60번까지 받습니다. 지도 한 장에 3번을 씁니다.
- 파일을 3,000개, 40MB까지 코드부터 읽습니다. Django에서는 절반 넘게 빠졌고, 화면에도 일부만 읽었다고 나옵니다.
- Git 기록이 없어서 핫스팟에 변경 횟수가 들어가지 않습니다.
- 부품 이름이 폴더 이름 그대로입니다. 이름과 설명은 에이전트가 붙이는 일이라 설치한 arche에서만 됩니다.

비공개 코드는 Claude Code에서 스킬을 설치해 그리세요.

```text
/plugin marketplace add Meerkatia/skills
/plugin install arche@meerkatia
```

페이지 코드는 [arche 저장소의 docs/web](https://github.com/Meerkatia/arche/tree/main/docs/web)에 있습니다.
잘못 그린 지도를 보면 저장소 이름과 함께 [이슈](https://github.com/Meerkatia/arche/issues)로 알려 주세요.
