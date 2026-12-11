#!/bin/zsh

# Finder에서 더블클릭하면 paperbot을 한 번 실행한다.
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"

finish() {
  local result="$1"
  printf "\nPaperbot 종료 코드: %s\n" "$result"
  if [[ -t 0 ]]; then
    printf "창을 닫으려면 Enter를 누르세요. "
    read -r _
  fi
  exit "$result"
}

cd "$SCRIPT_DIR" || finish 1

if [[ ! -x "$SCRIPT_DIR/venv/bin/python" ]]; then
  printf "가상환경 Python을 찾을 수 없습니다: %s/venv/bin/python\n" "$SCRIPT_DIR"
  printf "README의 설치 절차를 먼저 진행하세요.\n"
  finish 1
fi

if [[ ! -f "$HOME/.paperbot_env" ]]; then
  printf "환경 변수 파일을 찾을 수 없습니다: %s/.paperbot_env\n" "$HOME"
  finish 1
fi

if [[ ! -f "$SCRIPT_DIR/config.yaml" ]]; then
  printf "설정 파일을 찾을 수 없습니다: %s/config.yaml\n" "$SCRIPT_DIR"
  finish 1
fi

source "$HOME/.paperbot_env"
export PYTHONUNBUFFERED=1

printf "Paperbot을 실행합니다.\n"
"$SCRIPT_DIR/venv/bin/python" -m paperbot "$@"
result=$?
finish "$result"
