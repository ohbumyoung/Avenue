# FP-286 React 화면 컨테이너 — 2단계: Node로 빌드하고, nginx로 빌드 결과만 띄운다(/api는 nginx.conf가 backend로 넘긴다).
# 사용법은 저장소 맨 위 README 「Docker로 켜기」.
FROM node:22-alpine AS build
WORKDIR /src
COPY package.json package-lock.json ./
RUN npm ci
COPY . .
# 실제 API를 쓰고(mock 끔), API 주소는 비워 같은 주소(nginx)로 요청한다. 각자의 .env보다 우선한다.
ENV VITE_USE_MOCK=false
ENV VITE_API_BASE_URL=
# 공개 데모 서버에서만 준다(docker-compose.prod.yml). 비우면 [바로 로그인] 버튼이 없다
ARG VITE_DEMO_PASSWORD=
ENV VITE_DEMO_PASSWORD=$VITE_DEMO_PASSWORD
RUN npm run build

FROM nginx:1.27-alpine
COPY nginx.conf /etc/nginx/conf.d/default.conf
COPY --from=build /src/dist /usr/share/nginx/html
EXPOSE 80
