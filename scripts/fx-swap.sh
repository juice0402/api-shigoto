#!/usr/bin/env bash
# サクッと計算 スワップの金利の更新（API の回・毎月1日）
set -u
R="$GITHUB_WORKSPACE/runner/scripts"; SD="$GITHUB_WORKSPACE/search-data"
ym=$(TZ=Asia/Tokyo date +%Y%m); hm=$(TZ=Asia/Tokyo date +%H%M)
if [ "$GITHUB_EVENT_NAME" = "schedule" ] && [ "$hm" -gt 940 ]; then
  echo "9:40 をすぎたので休み（9:47 の予約タスクがする）"; exit 0
fi
branch="claude/fx-rates-$ym"
n=$(gh api "repos/juice0402/sakutto-keisan/pulls?state=all&per_page=30&sort=created&direction=desc" --jq "[.[] | select(.head.ref == \"$branch\")] | length")
if [ "$n" != "0" ]; then echo "今月の PR がもうある（休み）"; exit 0; fi
dir="$GITHUB_WORKSPACE/w-sakutto"
git clone -q --depth 1 https://github.com/juice0402/sakutto-keisan "$dir"
cd "$dir"
export KONKAI="- 日付（日本時間）：$(TZ=Asia/Tokyo date +%F)
- ブランチ：$branch"
bash "$R/run-claude.sh" fx-swap sakutto sakutto-keisan "$SD/api/prompts/fx-swap.md" "${MAX_USD:-4}" "$branch"
