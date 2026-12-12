#!/usr/bin/env bash
# あそびトークの毎日の記事（API の回）。絵（Canva）は 13:05 の予約タスク
set -u
R="$GITHUB_WORKSPACE/runner/scripts"; SD="$GITHUB_WORKSPACE/search-data"
ymd=$(TZ=Asia/Tokyo date +%Y%m%d); hm=$(TZ=Asia/Tokyo date +%H%M)
if [ "$GITHUB_EVENT_NAME" = "schedule" ] && [ "$hm" -gt 1250 ]; then
  echo "12:50 をすぎたので休み（13:05 の予約タスクがする）"; exit 0
fi
[ "$GITHUB_EVENT_NAME" = "schedule" ] || export NEWS_TRIES=1
news=$(bash "$R/wait-news.sh"); echo "$news"
dir="$GITHUB_WORKSPACE/w-asobi"
git clone -q --depth 1 https://github.com/juice0402/asobi-talk "$dir"
cd "$dir"
pend=$(node scripts/articles.mjs pending 2>/dev/null | python3 -c "import json,sys; print(json.load(sys.stdin).get('total_pending'))" 2>/dev/null || echo "?")
big=$(node scripts/youtube.mjs candidates 2>/dev/null | python3 -c "import json,sys; d=json.load(sys.stdin); print(sum(1 for c in d.get('makers', []) if c.get('big') and not c.get('written')))" 2>/dev/null || echo "?")
echo "候補：お知らせ ${pend}・メーカーの大きな動画 ${big}"
if [ "$pend" = "0" ] && [ "$big" = "0" ]; then echo "対象なし（絵は 13:05 の予約タスクがする）"; exit 0; fi
branch="claude/api-kiji-$ymd"
bash "$R/lock.sh" asobi-talk "$branch" || exit 0
export KONKAI="- 日付（日本時間）：$(TZ=Asia/Tokyo date +%F)
- ブランチ：$branch
- $news
- 候補の数（workflow が数えた）：お知らせ ${pend}・メーカーの大きな動画 ${big}"
bash "$R/run-claude.sh" asobi-kiji asobi asobi-talk "$SD/api/prompts/asobi-kiji.md" "${MAX_USD:-12}" "$branch"
