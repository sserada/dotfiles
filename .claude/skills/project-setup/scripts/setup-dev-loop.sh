#!/usr/bin/env bash
# Muse(PM) × Claude Code(実装) 開発ループ用の GitHub 初期設定
#
#   ./setup-dev-loop.sh OWNER/REPO [--check CIのジョブ名] [--dry-run]
#
# 何度実行しても同じ状態になる(既存のラベルとルールセットは更新、テンプレートは既存なら触らない)
set -euo pipefail

usage() { sed -n '2,6p' "$0" | sed 's/^# \{0,1\}//'; exit "${1:-1}"; }

REPO="" CHECK="" DRY=0
while [ $# -gt 0 ]; do
  case "$1" in
    --check) [ $# -ge 2 ] || usage; CHECK="$2"; shift 2 ;;
    --dry-run) DRY=1; shift ;;
    -h|--help) usage 0 ;;
    -*) echo "不明なオプション: $1" >&2; usage ;;
    *) REPO="$1"; shift ;;
  esac
done
case "$REPO" in */*) ;; *) usage ;; esac
case "$CHECK" in *[\"\\]*) echo "ジョブ名に \" と \\ は使えません" >&2; exit 1 ;; esac

command -v gh >/dev/null || { echo "gh が見つかりません: https://cli.github.com" >&2; exit 1; }
gh auth status >/dev/null 2>&1 || { echo "先に gh auth login を実行してください" >&2; exit 1; }

BRANCH=$(gh repo view "$REPO" --json defaultBranchRef --jq '.defaultBranchRef.name')
[ -n "$BRANCH" ] || { echo "空のリポジトリです。先に1回コミットしてください" >&2; exit 1; }

run() { if [ "$DRY" = 1 ]; then echo "[dry-run] $*"; else "$@"; fi; }

echo "対象: $REPO (既定ブランチ: $BRANCH)"

echo "== 1. ラベル"
label() { run gh label create "$1" --repo "$REPO" --color "$2" --description "$3" --force; }
label ready     0E8A16 "Claude Code が着手してよい Issue"
label needs-fix D93F0B "受け入れ確認で差し戻した PR"
label blocked   B60205 "人の判断待ち。AI は触らない"

echo "== 2. Issue テンプレート"
TPL=".github/ISSUE_TEMPLATE/ai-task.md"
if gh api "repos/$REPO/contents/$TPL?ref=$BRANCH" >/dev/null 2>&1; then
  echo "既にあるので変更しません: $TPL"
else
  BODY=$(cat <<'EOF'
---
name: AI task
about: Claude Code に渡す作業
---
## 目的

## 受け入れ条件
- [ ]

## 触ってよい範囲

## やらないこと

## 確認コマンド
EOF
)
  B64=$(printf '%s\n' "$BODY" | base64 | tr -d '\n')
  run gh api --method PUT "repos/$REPO/contents/$TPL" \
    -f message="chore: add AI task issue template" \
    -f content="$B64" -f branch="$BRANCH" --silent
fi

echo "== 3. マージ後にブランチを自動削除"
run gh repo edit "$REPO" --delete-branch-on-merge

echo "== 4. $BRANCH の保護 (PR必須・強制push禁止・削除禁止)"
CHECK_RULE=""
if [ -n "$CHECK" ]; then
  CHECK_RULE=',{"type":"required_status_checks","parameters":{"strict_required_status_checks_policy":false,"required_status_checks":[{"context":"'"$CHECK"'"}]}}'
fi
RULESET='{"name":"dev-loop-main","target":"branch","enforcement":"active",
"conditions":{"ref_name":{"include":["~DEFAULT_BRANCH"],"exclude":[]}},
"rules":[{"type":"deletion"},{"type":"non_fast_forward"},
{"type":"pull_request","parameters":{"required_approving_review_count":0,"dismiss_stale_reviews_on_push":false,"require_code_owner_review":false,"require_last_push_approval":false,"required_review_thread_resolution":false}}'"$CHECK_RULE"']}'

if [ "$DRY" = 1 ]; then
  echo "[dry-run] ルールセット dev-loop-main を作成または更新"
  echo "$RULESET"
else
  FAILED=0
  if ID=$(gh api "repos/$REPO/rulesets?includes_parents=false" --jq '.[] | select(.name=="dev-loop-main") | .id' 2>/dev/null); then
    if [ -n "$ID" ]; then METHOD=PUT; URL="repos/$REPO/rulesets/$ID"
    else METHOD=POST; URL="repos/$REPO/rulesets"; fi
    printf '%s' "$RULESET" | gh api --method "$METHOD" "$URL" --input - --silent || FAILED=1
  else
    FAILED=1
  fi
  if [ "$FAILED" = 1 ]; then
    echo "警告: $BRANCH を保護できませんでした。" >&2
    echo "無料プランの非公開リポジトリでは使えません。それ以外なら管理者権限を確認してください。" >&2
    exit 2
  fi
fi

[ -n "$CHECK" ] || echo "注意: CI は必須になっていません。CI を作ったら --check ジョブ名 を付けて再実行してください。"

cat <<EOF

GitHub 側は完了です。残りはブラウザでの操作です:
  1. Claude の GitHub App を $REPO に入れる  https://github.com/apps/claude
  2. Claude Code の実装用・修正用タスクを作る  https://claude.ai/code/routines
  3. Muse に GitHub をつなぎ、定期タスクを作る
EOF
