#!/bin/bash
# 팀이 공유하던 시연·관리자 비밀번호를 .env의 DEMO_PASSWORD·ADMIN_PASSWORD로 바꾼다. 저장소 맨 위에서 실행한다.
set -euo pipefail
export MSYS_NO_PATHCONV=1
C="docker compose -f docker-compose.yml -f docker-compose.prod.yml"

value() { grep "^$1=" .env | cut -d= -f2- | tr -d '\r'; }
# 비밀번호가 프로세스 목록에 남지 않게 표준 입력으로 넘긴다
hash() { value "$1" | $C run --rm -T --no-deps caddy caddy hash-password | tr -d '\r'; }

[ -n "$(value DEMO_PASSWORD)" ] && [ -n "$(value ADMIN_PASSWORD)" ] && [ "$(value DEMO_PASSWORD)" != "$(value ADMIN_PASSWORD)" ] ||
  { echo "DEMO_PASSWORD와 ADMIN_PASSWORD를 .env에 서로 다른 값으로 적어야 합니다" >&2; exit 1; }

demo=$(hash DEMO_PASSWORD)
admin=$(hash ADMIN_PASSWORD)
$C exec -T oracle bash -c 'sqlplus -L -S "$APP_USER/$APP_USER_PASSWORD@//localhost/FREEPDB1"' <<SQL
SET DEFINE OFF
WHENEVER SQLERROR EXIT FAILURE ROLLBACK
-- 다시 실행할 때 아래 UPDATE가 막히지 않게 먼저 끈다
CREATE OR REPLACE TRIGGER TRG_APU_DEMO_GUARD BEFORE UPDATE ON APP_USER FOR EACH ROW DISABLE
BEGIN NULL; END;
/
UPDATE APP_USER SET PASSWORD_HASH = '$demo' WHERE LOGIN_ID IN ('demo_employee', 'demo_self', 'demo_free');
UPDATE APP_USER SET PASSWORD_HASH = '$admin' WHERE LOGIN_ID = 'demo_admin';
COMMIT;
-- 비밀번호를 공개하는 데모 회원: 계정 변경·탈퇴·직군 변경은 거절하고, 로그인 실패 잠금은 무시한다
-- shortcut: 화면에는 일반 서버 오류로 보인다. 안내 문구가 필요하면 backend에서 먼저 막는다
CREATE OR REPLACE TRIGGER TRG_APU_DEMO_GUARD BEFORE UPDATE ON APP_USER FOR EACH ROW
WHEN (OLD.LOGIN_ID IN ('demo_employee', 'demo_self', 'demo_free'))
BEGIN
  IF UPDATING('PASSWORD_HASH') OR UPDATING('NICKNAME') OR UPDATING('EMAIL_HMAC')
     OR UPDATING('WORKER_TYPE_CODE') OR :NEW.ACCOUNT_STATUS_CODE = 'WITHDRAWN' THEN
    RAISE_APPLICATION_ERROR(-20001, 'demo account is read-only');
  END IF;
  IF :NEW.ACCOUNT_STATUS_CODE = 'LOCKED' THEN
    :NEW.ACCOUNT_STATUS_CODE := :OLD.ACCOUNT_STATUS_CODE;
    :NEW.LOCKED_AT := :OLD.LOCKED_AT;
    :NEW.LOCK_REASON := :OLD.LOCK_REASON;
    :NEW.LOCK_TYPE_CODE := :OLD.LOCK_TYPE_CODE;
  END IF;
END;
/
EXIT
SQL
