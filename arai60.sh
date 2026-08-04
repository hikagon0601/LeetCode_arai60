#!/usr/bin/env bash
# arai60.sh - LeetCode練習会(arai60)の提出フローを自動化するスクリプト (WSL/Linux用)
#
# 使い方:
#   ./arai60.sh new 2.AddTwoNumbers https://leetcode.com/problems/add-two-numbers/
#   ./arai60.sh submit
set -euo pipefail
cd "$(dirname "$0")"

cmd="${1:-}"

case "$cmd" in
  new)
    name="${2:?問題名を指定してください。例: ./arai60.sh new 2.AddTwoNumbers <問題URL>}"
    url="${3:-}"
    # mainを最新にしてから問題名ブランチを作成
    git checkout main
    git pull origin main
    git checkout -b "$name"
    mkdir -p "$name"
    md="$name/$name.md"
    if [ ! -f "$md" ]; then
      cat > "$md" <<EOF
問題リンク: $url

考えた解法

-
\`\`\`python
# ここにコードを書く
\`\`\`

わからなかったこと、気になったこと
-
EOF
    fi
    echo ""
    echo "ブランチ「$name」を作成し、テンプレートを用意しました: $md"
    echo "コードと感想を書き終えたら「./arai60.sh submit」を実行してください。"
    if command -v code >/dev/null 2>&1; then code "$md"; fi
    ;;

  submit)
    branch="$(git rev-parse --abbrev-ref HEAD)"
    if [ "$branch" = "main" ]; then
      echo "mainブランチにいます。先に「./arai60.sh new 問題名 問題URL」で問題ブランチを作ってください。" >&2
      exit 1
    fi
    md="$branch/$branch.md"
    if [ ! -f "$md" ]; then
      echo "$md が見つかりません。" >&2
      exit 1
    fi

    # mdファイルから問題リンクを取り出してPR説明欄に使う
    link="$(grep -oE 'https?://[^ 　)]*' "$md" | head -n1 || true)"

    git add "$branch"
    git commit -m "$branch" || true
    git push -u origin "$branch"

    # base=main, compare=問題名ブランチ でPR作成(既存PRがあればそのURLを取得)
    pr_url="$(gh pr create --base main --head "$branch" --title "$branch" --body "問題リンク: $link" 2>/dev/null \
      || gh pr view "$branch" --json url --jq .url)"

    # Windowsのクリップボードへコピー(WSLならclip.exeが使える)
    if command -v clip.exe >/dev/null 2>&1; then
      printf '%s' "$pr_url" | clip.exe
      copied=" URLはクリップボードにコピー済みです。"
    else
      copied=""
    fi
    echo ""
    echo "PRを作成しました: $pr_url"
    echo "${copied}Discordの #レビュー依頼 に貼り付けて投稿してください。"
    ;;

  *)
    echo "使い方: ./arai60.sh new <問題名> <問題URL>  |  ./arai60.sh submit" >&2
    exit 1
    ;;
esac
