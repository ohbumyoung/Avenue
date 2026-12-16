"""같은 requestId로 점수 산출을 N건 동시에 보내, 응답 코드와 저장된 평가 수를 센다(중복 저장 차단 검증).
파이썬 기본 라이브러리만 사용한다. 비밀번호는 환경변수 DEMO_PASSWORD로만 받고 출력하지 않는다.

실행(저장소 루트에서):
    $env:DEMO_PASSWORD = "<시연 계정 비밀번호>"
    python -I -X utf8 docs/spec/e2e/concurrency_check.py --base http://localhost:8080 --login demo_employee --n 20

기대 결과: 응답 N건 모두 200, 이 requestId로 저장된 평가 1건 → 마지막 줄 "판정: PASS".
⚠️ 점수 산출이 평가 1행을 실제로 저장한다. 공용·공개 서버에는 필요할 때만 한 번 돌린다.
"""
import argparse, json, os, threading, time, urllib.error, urllib.request, uuid
from collections import Counter

ap = argparse.ArgumentParser()
ap.add_argument("--base", required=True)
ap.add_argument("--login", default="demo_employee")
ap.add_argument("--n", type=int, default=20)
a = ap.parse_args()
base = a.base.rstrip("/")


def call(method, path, body=None, token=None, timeout=90):
    h = {"Content-Type": "application/json", "Accept": "application/json"}
    if token:
        h["Authorization"] = f"Bearer {token}"
    req = urllib.request.Request(base + path, json.dumps(body).encode() if body is not None else None, h, method=method)
    try:
        with urllib.request.urlopen(req, timeout=timeout) as r:
            raw = r.read()
            return r.status, (json.loads(raw) if raw else None)
    except urllib.error.HTTPError as e:
        raw = e.read()
        try:
            return e.code, json.loads(raw)
        except ValueError:
            return e.code, None


st, body = call("POST", "/api/auth/login", {"loginId": a.login, "password": os.environ["DEMO_PASSWORD"]})
token = (body or {}).get("accessToken")
print("로그인 HTTP", st, "토큰", bool(token))
if not token:
    raise SystemExit(1)

_, hist = call("GET", "/api/members/me/diagnoses", token=token)
before = (hist or {}).get("items") or []
print("실행 전 진단 내역", len(before), "건")

rid = str(uuid.uuid4())
barrier = threading.Barrier(a.n)
results = [None] * a.n


def worker(i):
    barrier.wait()  # 모든 스레드가 준비된 뒤 동시에 출발
    t = time.time()
    s, b = call("POST", "/api/members/me/score-calculation", {"requestId": rid}, token=token)
    results[i] = (s, (b or {}).get("gradeStatusCode"), (b or {}).get("requestId") == rid, round(time.time() - t, 1))


threads = [threading.Thread(target=worker, args=(i,)) for i in range(a.n)]
t0 = time.time()
[t.start() for t in threads]
[t.join() for t in threads]
print(f"동시 {a.n}건 완료 {time.time() - t0:.1f}초")
print("응답 코드/상태:", dict(Counter((r[0], r[1]) for r in results)))
print("응답 requestId 일치:", sum(r[2] for r in results), "/", a.n, "| 응답 시간(초) 최소·최대:", min(r[3] for r in results), max(r[3] for r in results))

_, hist2 = call("GET", "/api/members/me/diagnoses", token=token)
after = (hist2 or {}).get("items") or []
same = [x for x in after if x.get("diagnosisId") == rid]
print(f"실행 후 진단 내역 {len(after)}건 (+{len(after) - len(before)}), 이 requestId로 저장된 평가 {len(same)}건")
ok = all(r[0] == 200 for r in results) and len(same) == 1
print("판정:", "PASS (전부 200, 저장 1건)" if ok else "FAIL — 위 수치 확인")
