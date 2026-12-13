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

## 첫 점검

설치 후 앱 폴더에서 새 대화를 열고 “이 앱을 출시해도 안전해?”라고 물어보세요. 에이전트가 스캐너의 단서를 코드에서 확인하고, 출시 전에 고칠 항목을 파일과 줄 번호로 알려 줍니다.

![Guardmeerkat 예제 앱 점검과 결과](/assets/guardmeerkat/demo.gif)

## 결과 읽기

**NO-GO**라면 지적된 코드를 수정하고 같은 범위를 다시 검사하세요. **GO**는 검사 범위에서 출시를 막을 문제가 확인되지 않았다는 뜻입니다. 실제 배포 설정과 사용자별 접근 권한은 따로 확인하세요.

스킬을 설치하기 전에는 내려받은 폴더를 지정하고 “이 스킬을 설치해도 돼?”라고 물어보세요.
