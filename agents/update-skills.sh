#!/usr/bin/env bash
# 用法：./update-skills.sh [skill名...]，默认同步全部第三方 Markdown 快照。
set -euo pipefail
cd "$(dirname "$0")/external-skills"

# 本地名称|GitHub 仓库|上游单文件或目录
skills=(
  'taste-skill|Leonxlnx/taste-skill|skills/taste-skill'
  'hf-cli|huggingface/skills|skills/hf-cli/SKILL.md'
  'humanizer|blader/humanizer|SKILL.md'
)

for arg in "$@"; do
  known=false
  for entry in "${skills[@]}"; do
    [[ ${entry%%|*} != "$arg" ]] || known=true
  done
  $known || { echo "未知 skill: $arg" >&2; exit 2; }
done

# 每个 skill 在独立子 shell 中执行；任一步失败都不发布未完成的快照。
update_one() (
  set -e
  local name=$1 repo=$2 path=$3 tmp rev file rel prefix dirty
  tmp=$(mktemp -d './.update.XXXXXXXX')
  cleanup() {
    if [[ -d $tmp/old && -d $tmp/new ]]; then
      if [[ -e $name || -L $name ]] || ! mv "$tmp/old" "$name"; then
        echo "请从 $PWD/$tmp/old 恢复 $name" >&2
        return 1
      fi
    fi
    rm -rf "${tmp:?}"
  }
  trap cleanup EXIT
  mkdir "$tmp/new"
  rev=$(gh api "repos/$repo/commits/HEAD" --jq .sha)
  [[ $rev =~ ^[0-9a-f]{40}$ ]]
  if [[ $path == *.md ]]; then
    prefix=''
    printf '%s\n' "$path" > "$tmp/files"
  else
    prefix="$path/"
    gh api "repos/$repo/git/trees/$rev?recursive=1" --jq \
      "if .truncated then error(\"文件列表不完整\") else .tree[] | select(.type == \"blob\") | .path | select(startswith(\"$prefix\") and endswith(\".md\")) end" > "$tmp/files"
  fi
  while IFS= read -r file; do
    if [[ -z $prefix ]]; then rel=SKILL.md; else rel=${file#"$prefix"}; fi
    [[ $file == "$prefix"*.md && $rel != /* && /$rel/ != */../* ]]
    mkdir -p "$(dirname "$tmp/new/$rel")"
    curl -fsSL --retry 3 "https://raw.githubusercontent.com/$repo/$rev/${file// /%20}" -o "$tmp/new/$rel"
  done < "$tmp/files"
  [[ -s $tmp/new/SKILL.md ]] || { echo "缺少有效的 SKILL.md" >&2; exit 1; }

  if [[ -d $name ]] && diff -qr "$name" "$tmp/new" >/dev/null; then
    echo "OK $name (已是最新)"
    exit 0
  fi
  dirty=$(git status --porcelain --ignored --untracked-files=all -- "$name")
  if [[ -n $dirty || -L $name ]]; then
    echo "$name 有本地修改或为符号链接，拒绝覆盖" >&2
    exit 1
  fi
  if [[ -d $name ]]; then mv "$name" "$tmp/old"; fi
  mv "$tmp/new" "$name"
  echo "UPDATED $name (${rev:0:12})"
)

status=0
for entry in "${skills[@]}"; do
  IFS='|' read -r name repo path <<< "$entry"
  if (( $# )); then
    selected=false
    for arg in "$@"; do
      [[ $arg != "$name" ]] || selected=true
    done
    $selected || continue
  fi
  # 不用 if update_one：Bash 会把函数内的 errexit 一并关闭。
  set +e
  update_one "$name" "$repo" "$path"
  result=$?
  set -e
  if (( result )); then
    echo "FAIL $name" >&2
    status=1
  fi
done
exit "$status"
