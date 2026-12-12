#!/usr/bin/env bash
# search-data の data/api/cost.csv を push する（ほかの取りこみとぶつかったら取りこみなおして3回まで）
set -u
cd "$GITHUB_WORKSPACE/search-data" || exit 0
git add data/api/cost.csv
git diff --cached --quiet && exit 0
git -c user.name="github-actions[bot]" -c user.email="41898282+github-actions[bot]@users.noreply.github.com" \
  commit -q -m "API の金額 $(TZ=Asia/Tokyo date '+%F %H:%M')"
for i in 1 2 3; do
  if git pull -q --rebase origin main && git push -q origin HEAD:main; then exit 0; fi
  sleep $((i * 5))
done
echo "金額の記録を push できなかった（次の回にまとめて入る）"
