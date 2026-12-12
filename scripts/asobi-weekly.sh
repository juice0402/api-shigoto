#!/usr/bin/env bash
# あそびトークの週刊とカレンダー（API の回・月曜）
set -u
R="$GITHUB_WORKSPACE/runner/scripts"; SD="$GITHUB_WORKSPACE/search-data"
ymd=$(TZ=Asia/Tokyo date +%Y%m%d); hm=$(TZ=Asia/Tokyo date +%H%M)
if [ "$GITHUB_EVENT_NAME" = "schedule" ] && [ "$hm" -gt 1300 ]; then
  echo "13:00 をすぎたので休み（13:23 の予約タスクがする）"; exit 0
fi
[ "$GITHUB_EVENT_NAME" = "schedule" ] || export NEWS_TRIES=1
news=$(bash "$R/wait-news.sh"); echo "$news"
branch="claude/api-weekly-$ymd"
bash "$R/lock.sh" asobi-talk "$branch" || exit 0
dir="$GITHUB_WORKSPACE/w-asobi-weekly"
git clone -q --depth 1 https://github.com/juice0402/asobi-talk "$dir"
cd "$dir"
export KONKAI="- 日付（日本時間）：$(TZ=Asia/Tokyo date +%F)
- ブランチ：$branch
- $news"
bash "$R/run-claude.sh" asobi-weekly asobi asobi-talk "$SD/api/prompts/asobi-weekly.md" "${MAX_USD:-5}" "$branch"
