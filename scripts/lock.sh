#!/usr/bin/env bash
# lock.sh <リポジトリ> <ブランチ> … main と同じ所にブランチを作る（予約タスクへの「API の回が進めている」の目印）
# もうあれば 1 を返す（ほかの回が進めている）
set -u
REPO=$1; BRANCH=$2
if gh api "repos/juice0402/$REPO/branches/$BRANCH" --silent >/dev/null 2>&1; then
  echo "ブランチ $BRANCH がもうある（ほかの回が進めている）"
  exit 1
fi
sha=$(gh api "repos/juice0402/$REPO/git/ref/heads/main" --jq .object.sha)
gh api -X POST "repos/juice0402/$REPO/git/refs" -f ref="refs/heads/$BRANCH" -f sha="$sha" --silent >/dev/null && echo "目印のブランチを作った"
