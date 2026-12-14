#!/bin/bash
# 팀이 공유하던 시연·관리자 비밀번호를 .env의 DEMO_PASSWORD·ADMIN_PASSWORD로 바꾼다. 저장소 맨 위에서 실행한다.
set -euo pipefail
export MSYS_NO_PATHCONV=1
C="docker compose -f docker-compose.yml -f docker-compose.prod.yml"

value() { grep "^$1=" .env | cut -d= -f2- | tr -d '\r'; }
# 비밀번호가 프로세스 목록에 남지 않게 표준 입력으로 넘긴다
hash() { value "$1" | $C run --rm -T --no-deps caddy caddy hash-password | tr -d '\r'; }

demo=$(hash DEMO_PASSWORD)
admin=$(hash ADMIN_PASSWORD)
$C exec -T oracle bash -c 'sqlplus -L -S "$APP_USER/$APP_USER_PASSWORD@//localhost/FREEPDB1"' <<SQL
SET DEFINE OFF
WHENEVER SQLERROR EXIT FAILURE ROLLBACK
UPDATE APP_USER SET PASSWORD_HASH = '$demo' WHERE LOGIN_ID IN ('demo_employee', 'demo_self', 'demo_free');
UPDATE APP_USER SET PASSWORD_HASH = '$admin' WHERE LOGIN_ID = 'demo_admin';
COMMIT;
EXIT
SQL
