#!/usr/bin/env bash
# 共通の準備：git の名前とカギ・search-data（指示と金額）・Claude Code
set -euo pipefail
: "${SITES_TOKEN:?SITES_TOKEN がない（Secrets）}"
: "${ANTHROPIC_API_KEY:?ANTHROPIC_API_KEY がない（Secrets）}"
git config --global user.name "Claude"
git config --global user.email "noreply@anthropic.com"
git config --global url."https://x-access-token:${SITES_TOKEN}@github.com/".insteadOf "https://github.com/"
cd "$GITHUB_WORKSPACE"
git clone -q --depth 1 --filter=blob:none --sparse https://github.com/juice0402/search-data search-data
git -C search-data sparse-checkout set api data/api data/weekly
npm i -g --silent @anthropic-ai/claude-code@latest >/dev/null 2>&1
echo "Claude Code $(claude --version 2>/dev/null | head -1)"
echo "今月の API の金額：$(python3 runner/scripts/kosuto.py sum search-data) ドル（上限 ${MONTH_LIMIT_USD:-170}）"
