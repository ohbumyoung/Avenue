#!/bin/bash
# 빈 DB 최초 1회 적재: 표·시드 → 모델 0.3 등록·전환 → 시드 평가. oracle 컨테이너 안에서 실행한다.
set -euo pipefail
export NLS_LANG=.AL32UTF8
cd /sql
for f in setup_empty_db register_model_lgbm_base_0_3 load_model_eval_sample_lgbm_base_0_3 \
         update_model_metrics_same_label_lgbm_base_0_3 activate_model_lgbm_base_0_3 load_seed_assessment_lgbm_base_0_3; do
  echo "=== $f"
  printf 'WHENEVER SQLERROR EXIT FAILURE ROLLBACK\nSET DEFINE OFF\n@%s.sql\nEXIT\n' "$f" |
    sqlplus -L -S "$APP_USER/$APP_USER_PASSWORD@//localhost/FREEPDB1"
done
