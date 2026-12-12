#!/usr/bin/env bash
# 読みもの書き（API の回）。曜日のサイト（予約タスク「読みもの書き（4サイト）」と同じ表）に1本ずつ
set -u
R="$GITHUB_WORKSPACE/runner/scripts"; SD="$GITHUB_WORKSPACE/search-data"
today=$(TZ=Asia/Tokyo date +%F); dow=$(TZ=Asia/Tokyo date +%u); hm=$(TZ=Asia/Tokyo date +%H%M)
if [ "$GITHUB_EVENT_NAME" = "schedule" ] && [ "$hm" -gt 1500 ]; then
  echo "15:00 をすぎたので休み（15:23 の予約タスクがする）"; exit 0
fi
declare -A REPO=([oshi]=oshi-techo [machi]=machi-shakaika [anzen]=anzen-benricho [sakutto]=sakutto-keisan)
case $dow in 1|5) sites="oshi";; 2|6) sites="machi";; 3) sites="anzen";; 4) sites="sakutto";; 7) sites="anzen sakutto";; esac
[ -n "${SITE_INPUT:-}" ] && sites=$SITE_INPUT
for s in $sites; do
  repo=${REPO[$s]:-}
  if [ -z "$repo" ]; then echo "$s：知らないサイト"; continue; fi
  if ! gh api "repos/juice0402/$repo/contents/docs/yomimono-neta.md" --silent >/dev/null 2>&1; then
    echo "$s：ネタの山がない"; continue
  fi
  open=$(gh api "repos/juice0402/$repo/pulls?state=open&per_page=50" --jq '[.[] | select(.head.ref | startswith("claude/yomimono-"))] | length')
  if [ "$open" != "0" ]; then echo "$s：前の読みものの PR が開いている（予約タスクにまかせる）"; continue; fi
  dir="$GITHUB_WORKSPACE/w-$s"
  git clone -q --depth 1 "https://github.com/juice0402/$repo" "$dir"
  branch="claude/yomimono-api-$today"
  export KONKAI="- サイト：$s（juice0402/$repo）
- 作業フォルダ：$dir（main を clone 済み・shallow）
- 日付（日本時間）：$today
- ブランチ：$branch
- 決まりの資料：$SD/api/ref/yomimono-kimari.md"
  (cd "$dir" && bash "$R/run-claude.sh" yomimono "$s" "$repo" "$SD/api/prompts/yomimono.md" "${MAX_USD:-6}" "$branch")
done
