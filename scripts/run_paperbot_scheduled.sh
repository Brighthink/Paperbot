#!/bin/zsh
set -e

REPO_DIR="/Users/brighthink/Documents/01_Doctoral_Course/Paper_Review/Paper_bot"
STATE_DIR="$HOME/Library/Application Support/Paperbot"
LAST_SUCCESS_FILE="$STATE_DIR/last-successful-date"
TODAY="$(/bin/date +%Y-%m-%d)"
NOW="$(/bin/date +%H%M)"
SUPPRESS_ONCE_FILE="$STATE_DIR/suppress-run-once"

# Avoid starting paperbot just because the LaunchAgent is reloaded for a
# configuration update. The installer removes this marker after bootstrap.
if [[ -f "$SUPPRESS_ONCE_FILE" ]] && [[ "$(<"$SUPPRESS_ONCE_FILE")" == "$TODAY" ]]; then
  /bin/rm -f "$SUPPRESS_ONCE_FILE"
  print "paperbot: 설정 갱신에 따른 즉시 실행을 한 번 건너뜁니다."
  exit 0
fi

# RunAtLoad handles a Mac that was powered off at 09:00. If the user logs in
# before 09:00, leave today's run to StartCalendarInterval instead.
if [[ "$NOW" < 0900 ]]; then
  print "paperbot: 로그인 시각이 09:00 이전이므로 오늘 09:00 예약을 기다립니다."
  exit 0
fi

if [[ -f "$LAST_SUCCESS_FILE" ]] && [[ "$(<"$LAST_SUCCESS_FILE")" == "$TODAY" ]]; then
  print "paperbot: 오늘 이미 성공적으로 실행되어 건너뜁니다."
  exit 0
fi

mkdir -p "$STATE_DIR"
LOCK_DIR="$STATE_DIR/run-$TODAY.lock"
if ! mkdir "$LOCK_DIR" 2>/dev/null; then
  if [[ ! -f "$LOCK_DIR/pid" ]]; then
    print "paperbot: 오늘 다른 실행이 잠금을 설정 중이어서 건너뜁니다."
    exit 0
  fi
  LOCK_PID=""
  LOCK_PID="$(<"$LOCK_DIR/pid")"
  if [[ "$LOCK_PID" == <-> ]] && /bin/kill -0 "$LOCK_PID" 2>/dev/null; then
    print "paperbot: 오늘 실행이 이미 진행 중입니다."
    exit 0
  fi
  /bin/rm -f "$LOCK_DIR/pid"
  /bin/rmdir "$LOCK_DIR" 2>/dev/null || {
    print -u2 "paperbot 잠금 파일을 정리하지 못했습니다: $LOCK_DIR"
    exit 1
  }
  mkdir "$LOCK_DIR" || exit 1
fi
print "$$" > "$LOCK_DIR/pid"
trap '/bin/rm -f "$LOCK_DIR/pid"; /bin/rmdir "$LOCK_DIR" 2>/dev/null || true' EXIT

# Recheck after acquiring the lock so a simultaneous RunAtLoad and calendar
# trigger cannot start duplicate runs.
if [[ -f "$LAST_SUCCESS_FILE" ]] && [[ "$(<"$LAST_SUCCESS_FILE")" == "$TODAY" ]]; then
  print "paperbot: 오늘 이미 성공적으로 실행되어 건너뜁니다."
  exit 0
fi

cd "$REPO_DIR" || {
  print -u2 "paperbot 저장소에 접근하지 못했습니다: $REPO_DIR"
  exit 1
}

if [[ ! -f "$HOME/.paperbot_env" ]]; then
  print -u2 "paperbot 환경 파일을 찾을 수 없습니다: $HOME/.paperbot_env"
  exit 1
fi

source "$HOME/.paperbot_env"
export PYTHONUNBUFFERED=1
export PYTHONPYCACHEPREFIX="$HOME/Library/Caches/Paperbot/pycache"
/bin/mkdir -p "$PYTHONPYCACHEPREFIX"
PYTHON="$REPO_DIR/venv/bin/python"

# Warm up NumPy/PyMuPDF before the pipeline and retry transient macOS file
# coordination errors. Bytecode cache stays in Library, outside Documents.
ATTEMPT=1
while true; do
  if "$PYTHON" -c 'import numpy, pymupdf'; then
    break
  else
    STATUS=$?
  fi
  if [[ "$ATTEMPT" -ge 3 ]]; then
    print -u2 "NumPy/PyMuPDF 사전 로드가 3회 실패했습니다 (exit $STATUS)."
    exit "$STATUS"
  fi
  print -u2 "NumPy/PyMuPDF 사전 로드 실패 ($ATTEMPT/3); 잠시 뒤 재시도합니다."
  /bin/sleep "$((ATTEMPT * 2))"
  ATTEMPT=$((ATTEMPT + 1))
done

if "$PYTHON" -m paperbot; then
  TEMP_SUCCESS_FILE="$LAST_SUCCESS_FILE.tmp.$$"
  print "$TODAY" > "$TEMP_SUCCESS_FILE"
  /bin/mv -f "$TEMP_SUCCESS_FILE" "$LAST_SUCCESS_FILE"
  print "paperbot: 오늘 실행이 완료되었습니다."
else
  STATUS=$?
  print -u2 "paperbot 실행 실패 (exit $STATUS); 다음 로그인 또는 예약 시 다시 시도합니다."
  exit "$STATUS"
fi
