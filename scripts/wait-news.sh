#!/usr/bin/env bash
# あそびトークのニュース取得（Worker asobi-cron・日本時間 11:07・枝 cron-log）を最大25分待つ。結果を1行で出す
set -u
ymd=$(TZ=Asia/Tokyo date +%Y%m%d)
tries=${NEWS_TRIES:-50}
for i in $(seq 1 "$tries"); do
  name=$(gh api "repos/juice0402/asobi-talk/contents/log?ref=cron-log" --jq ".[].name | select(startswith(\"$ymd-11\") and contains(\"news\"))" 2>/dev/null | head -1)
  if [ -n "$name" ]; then
    ok=$(gh api "repos/juice0402/asobi-talk/contents/log/$name?ref=cron-log" --jq .content 2>/dev/null | base64 -d 2>/dev/null \
      | python3 -c "import json,sys; print(json.load(sys.stdin).get('ok'))" 2>/dev/null)
    echo "ニュース取得：$name ok=$ok"
    exit 0
  fi
  [ "$i" -lt "$tries" ] && sleep 30
done
echo "ニュース取得：今日の分が見つからない（今あるもので進める）"
