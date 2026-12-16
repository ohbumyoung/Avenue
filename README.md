# Avenue

금융 이력이 적어 신용점수를 받기 어려운 사람을 위한 대안 신용평가 서비스입니다.
기존 신용평가 항목만으로 낸 점수와, 통신비, 공과금, 간편결제, 국민연금, 건강보험료 같은 대안 데이터를 더한 점수를 나란히 보여 줍니다.

https://avenue-obm.duckdns.org

로그인 화면의 [데모 계정으로 둘러보기] 버튼을 누르면 바로 들어갑니다(`demo_employee` 급여소득자, `demo_self` 자영업자, `demo_free` 프리랜서). 공개 서버에서는 인증 메일과 문자를 보내지 않아서 새로 가입할 수 없습니다. 비용 문제로 서버를 꺼 두는 때도 있습니다.

합성 데이터로 만든 교육용 프로토타입이라 점수, 금리, 한도는 실제 심사 결과가 아닙니다. 외부 기관 연동도 더미 데이터로 흉내만 냈습니다.

6명이 2026.10.12부터 12.07까지 8주 동안 만든 팀 프로젝트이고, 원본은 팀 저장소에 있습니다.

## 화면

기존 모델과 대안 모델의 점수 비교

![신용 리포트](docs/images/report.png)

점수에 영향을 준 항목(SHAP)

![영향 요인](docs/images/shap.png)

한눈에

![한눈에](docs/images/home.png)

관리자 화면(예시 데이터)

| 직군·연령별 통계 | 계정·권한 관리 |
|---|---|
| ![통계](docs/images/admin-stats.png) | ![계정 관리](docs/images/admin-accounts.png) |

## 내가 한 일

점수 계산과 저장을 맡았습니다. Spring Boot에서 FastAPI로 점수를 요청하고, 받은 결과를 저장한 뒤 리포트와 진단 내역으로 보여 주는 API를 만들었고 E2E로 점검했습니다.

같은 평가가 두 번 저장되지 않게 하는 데 신경을 썼습니다. 화면에서 만든 요청 번호를 재시도할 때도 그대로 쓰고, 같은 회원의 요청이 동시에 들어오면 회원 행을 잠가 차례로 처리합니다. 요청 번호에는 UNIQUE 제약을 걸어 한 번 더 막았고, 평가와 영향 요인은 한 트랜잭션으로 저장합니다.

- 코드: [ScoreCalculationService](backend/src/main/java/com/baeksuescape/assessment/service/ScoreCalculationService.java)
- 테스트: [ScoreCalculationServiceTest](backend/src/test/java/com/baeksuescape/assessment/service/ScoreCalculationServiceTest.java)(같은 요청 번호는 모델을 다시 부르지 않고 처음 결과를 반환, 다른 회원이면 409)
- UNIQUE 제약 `UK_ASM_REQUEST_ID`: [avenue_ddl.sql](docs/spec/sql/avenue_ddl.sql)
- API 명세: [점수 산출·리포트](docs/spec/api/api_spec_b.md)

FastAPI 점수 서버도 만들었습니다. 팀원이 정한 피처 38개를 계산하고 이상치를 처리한 뒤 SHAP 영향 요인과 함께 돌려줍니다. 모델 학습은 팀원이 했습니다.
모델이 나오기 전에는 응답 모양이 같은 Mock API 4개를 먼저 열어서 다른 팀원들이 화면 작업을 미루지 않게 했습니다. 모델이 완성된 뒤 실제 LightGBM 모델로 바꿨고, 어떤 모델을 쓸지는 DB 설정으로 고르며 모델 파일은 해시로 대조합니다.

그 밖에 한 일은 아래와 같습니다.

- UI 개편: 디자인 토큰과 메뉴 정리, 한눈에 대시보드, 시뮬레이터, 대출 비교, 시나리오, 자산, 부채 화면
- Docker Compose 구성과 AWS EC2 배포 (HTTPS, 자동 재시작)
- [API 정의서](docs/spec/api/api_definition.md)와 [DB 스크립트 적용 절차](docs/spec/sql/README.md) 문서

개발할 때 팀 전체가 AI 코딩 도구를 함께 썼습니다.

## AI 기능

AI 기능은 팀원이 만들었습니다. 공개 서버에서는 비용 때문에 AI 호출을 꺼 두었고, 챗봇에 미리 넣어 둔 질문 버튼만 AI 없이 동작합니다.

| 기능 | 하는 일 | AI에 보내는 내용 |
|---|---|---|
| 평가 요약 | 평가 결과를 3문장 이내로 쉽게 풀어 주고, 저장해 두었다가 다시 씀 | 점수, 등급, 점수 차이, 영향 요인 상위 3개 |
| 용어 챗봇 | 금융 용어를 쉽게 설명, 하루 질문 횟수 제한 | 사용자가 입력한 질문 |

OpenAI API는 백엔드에서 부르고, 회원 정보는 함께 보내지 않습니다.
점수 자체는 생성형 AI가 아니라 LightGBM 모델이 계산하고, 항목마다 점수에 얼마나 영향을 줬는지는 SHAP으로 보여 줍니다.

## 구성

```
브라우저 → Caddy(HTTPS) → nginx(React) → Spring Boot(인증, DB) → FastAPI(점수, SHAP)
                                              └→ Oracle
```

| 영역 | 기술 |
|---|---|
| 화면 | React, Vite |
| 백엔드 | Java 17, Spring Boot 3.2 |
| 점수 서버 | Python 3.11, FastAPI, LightGBM, SHAP |
| DB | Oracle |
| 배포 | Docker Compose, AWS EC2, Caddy |

## 실행

- 서버와 DB 없이 화면만 보려면 `frontend/README.md`
- Docker로 전체를 켜려면 `DOCKER.md`
- 서버 배포 설정은 `docker-compose.prod.yml`과 `deploy/`

모델 파일과 학습 데이터는 저장소에 넣지 않았습니다.
