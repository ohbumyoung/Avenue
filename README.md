# Avenue — 대안 신용평가 서비스

금융 이력이 적은 사람을 위해, **기존 신용평가 항목만 쓴 점수**와 **대안 데이터(통신비·공과금·간편결제·국민연금·건강보험료)를 더한 점수**를 나란히 보여 주는 웹 서비스입니다.

**바로 보기:** https://avenue-obm.duckdns.org

- **데모 계정으로 둘러보세요.** 계정은 지원 서류에 따로 적습니다.
- 공개 서버는 인증코드 메일·문자를 보내지 않아 **새로 가입할 수 없습니다.**

> 합성 데이터로 만든 교육용 프로토타입입니다. 점수·금리·한도는 실제 신용평가·대출 심사 결과가 아니며, 외부 기관 연동은 더미 데이터로 모의합니다.

- 6명 팀 프로젝트(2026.11~12)의 결과물이며, 원본은 [팀 저장소](https://github.com/baeksu-escape/final-project)입니다.
- 서버는 비용 때문에 중지되어 있을 수 있습니다.

## 내가 맡은 일
- **점수 산출·리포트 API**: Spring Boot ↔ FastAPI 연동, 점수 저장, 리포트·진단 내역 조회, E2E 점검
- **모델 서빙 연결**: Mock에서 실제 LightGBM 모델로 전환, DB 설정으로 모델 버전 선택, 모델 파일 해시 대조
- **UI 개편**: 금융 앱형 디자인 토큰과 메뉴, 한눈에 대시보드, 시뮬레이터·대출 비교·시나리오·자산·부채 화면
- **실행·배포**: Docker Compose 구성, AWS EC2 배포(HTTPS, 자동 재시작)
- **문서**: API 정의서, DB 스크립트 적용 절차

팀은 개발에 AI 코딩 도구를 함께 사용했습니다.

## 서비스의 AI 기능
| 기능 | 하는 일 | AI에 넘기는 것 |
|---|---|---|
| 평가 AI 요약 | 평가 결과를 3문장 이내의 쉬운 말로 설명하고 저장해 재사용 | 점수·등급·점수 차이, 영향 요인 상위 3개의 이름과 점수 |
| 용어 도우미 챗봇 | 금융 용어를 쉽게 설명, 하루 질문 횟수 제한 | 사용자가 쓴 질문 글 |

- OpenAI API를 백엔드에서 호출합니다. 개인정보는 따로 붙여 보내지 않습니다.
- **공개 데모 서버에서는 비용 때문에 AI 호출을 꺼 두었습니다.** 챗봇의 미리 등록한 질문 버튼은 AI 없이 동작합니다.
- 점수 계산은 생성형 AI가 아니라 LightGBM 모델이 하고, SHAP으로 항목별 작용 정도를 보여 줍니다.

## 구성
```
브라우저 → Caddy(HTTPS) → nginx(React) → Spring Boot(인증·DB) → FastAPI(점수·SHAP)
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
- 화면만 보기(서버·DB 없이): [frontend/README.md](frontend/README.md)
- Docker로 켜기: [DOCKER.md](DOCKER.md)
- 서버 배포 구성: [docker-compose.prod.yml](docker-compose.prod.yml), [deploy/](deploy/)

모델 파일과 학습 데이터는 저장소에 포함하지 않았습니다.
