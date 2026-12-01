#!/usr/bin/env bash
# 从上游仓库同步 external-skills/ 下的 skill 文档（只同步 .md，不拉 assets）
# 用法：./update-external-skills.sh [skill名...]，不传参数则同步全部
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
EXTERNAL_DIR="$SCRIPT_DIR/external-skills"

# 格式：本地目录名|上游仓库|仓库内路径
# 路径以 .md 结尾 = 单文件；否则视为目录，同步目录下所有 .md
SKILLS=(
  "taste-skill|Leonxlnx/taste-skill|skills/taste-skill"
  "hf-cli|huggingface/skills|skills/hf-cli/SKILL.md"
  "weread-skills|Tencent/WeChatReading|skills"
  "humanizer|blader/humanizer|SKILL.md"
)

for entry in "${SKILLS[@]}"; do
  IFS='|' read -r name repo path <<< "$entry"

  # 指定了参数时只同步匹配的 skill
  if [[ $# -gt 0 ]]; then
    match=false
    for arg in "$@"; do
      [[ "$arg" == "$name" ]] && match=true
    done
    $match || continue
  fi

  # 列出要同步的 .md 文件
  if [[ "$path" == *.md ]]; then
    files="$path"
    dir=""
  else
    dir="$path/"
    files=$(gh api "repos/$repo/git/trees/HEAD?recursive=1" \
      --jq ".tree[] | select(.type==\"blob\") | .path | select(startswith(\"$dir\") and endswith(\".md\"))") || {
      echo "FAIL $name (无法列出上游文件: $repo/$path)" >&2
      continue
    }
  fi
  if [ -z "$files" ]; then
    echo "FAIL $name (上游无匹配文件: $repo/$path)" >&2
    continue
  fi

  updated=0 failed=0
  while IFS= read -r file; do
    rel="${file#"$dir"}"
    tmp=$(mktemp)
    if ! curl -fsSL --retry 3 "https://raw.githubusercontent.com/$repo/HEAD/$file" -o "$tmp"; then
      echo "FAIL $name/$rel (下载失败)" >&2
      rm -f "$tmp"
      failed=$((failed + 1))
      continue
    fi
    dest="$EXTERNAL_DIR/$name/$rel"
    if cmp -s "$tmp" "$dest"; then
      :
    else
      mkdir -p "$(dirname "$dest")"
      mv "$tmp" "$dest"
      updated=$((updated + 1))
    fi
    rm -f "$tmp"
  done <<< "$files"

  if [ "$failed" -gt 0 ]; then
    echo "FAIL $name ($failed 个文件下载失败)" >&2
  elif [ "$updated" -eq 0 ]; then
    echo "OK   $name (已是最新)"
  else
    echo "UPDATED $name ($updated 个文件)"
  fi
done
