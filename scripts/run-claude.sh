#!/usr/bin/env bash
# run-claude.sh <仕事> <サイト> <リポジトリ> <指示のファイル> <1回の上限ドル> [ブランチ]
# いまのフォルダ（サイトのリポジトリの clone）で claude -p を動かす。
# 公開のリポジトリなので、ログには結果・ターン・金額だけ出す（Claude の文は出さない）。
# ブランチを渡すと、終わったあと開いた PR がなければそのブランチを消す（予約タスクが代わりにできるように）。
set -u
JOB=$1; SITE=$2; REPO=$3; PROMPT_FILE=$4; MAX=$5; BRANCH=${6:-}
SD="$GITHUB_WORKSPACE/search-data"
R="$GITHUB_WORKSPACE/runner/scripts"
LIMIT=${MONTH_LIMIT_USD:-170}
MODEL=${CLAUDE_MODEL:-claude-opus-5-5}

cleanup_branch() {
  [ -z "$BRANCH" ] && return
  n=$(gh api "repos/juice0402/$REPO/pulls?state=open&head=juice0402:$BRANCH" --jq length 2>/dev/null || echo "?")
  if [ "$n" = "0" ]; then
    gh api -X DELETE "repos/juice0402/$REPO/git/refs/heads/$BRANCH" --silent >/dev/null 2>&1 && echo "ブランチを片づけた（開いた PR なし）"
  fi
}

used=$(python3 "$R/kosuto.py" sum "$SD")
if python3 -c "import sys; sys.exit(0 if float('$used') + float('$MAX') > float('$LIMIT') else 1)"; then
  echo "$JOB $SITE：今月の API の金額 ${used} ドル＋この回の上限 ${MAX} が ${LIMIT} をこえるので休み（予約タスクが代わりにする）"
  cleanup_branch
  python3 "$R/kosuto.py" add "$SD" "$JOB" "$SITE" "上限で休み" 0 0
  bash "$R/save-cost.sh"
  exit 0
fi

PROMPT="$(cat "$PROMPT_FILE")

【今回】
${KONKAI:-}"
OUT="$RUNNER_TEMP/out-$JOB-$SITE.json"
ERR="$RUNNER_TEMP/err-$JOB-$SITE.txt"
export BASH_DEFAULT_TIMEOUT_MS=600000 BASH_MAX_TIMEOUT_MS=600000 DISABLE_AUTOUPDATER=1
timeout 110m claude -p "$PROMPT" \
  --model "$MODEL" \
  --output-format json \
  --max-budget-usd "$MAX" \
  --allowedTools "Bash,Read,Edit,Write,Glob,Grep,WebSearch,WebFetch,Agent,TodoWrite" \
  --permission-mode acceptEdits \
  --permission-prompts none >"$OUT" 2>"$ERR"
rc=$?

read -r result turns usd < <(python3 - "$OUT" "$rc" <<'PY'
import json, sys
path, rc = sys.argv[1], sys.argv[2]
try:
    d = json.load(open(path, encoding="utf-8"))
    sub = d.get("subtype") or "?"
    res = "ok" if (not d.get("is_error") and sub == "success") else f"エラー:{sub}"
    print(res, d.get("num_turns", 0), round(float(d.get("total_cost_usd") or 0), 4))
except Exception:
    print(f"エラー:終了{rc}", 0, "不明")
PY
)
echo "$JOB $SITE：結果 $result・ターン $turns・$usd ドル"
if [ "$result" != "ok" ]; then
  # 理由の分類だけ出す（文の中身は出さない）
  grep -o -i -E "credit balance|rate.?limit|overloaded|authentication|budget|timed? ?out" "$ERR" "$OUT" 2>/dev/null | sort -u | head -3
fi
cleanup_branch
python3 "$R/kosuto.py" add "$SD" "$JOB" "$SITE" "$result" "$turns" "$usd"
bash "$R/save-cost.sh"
exit 0
