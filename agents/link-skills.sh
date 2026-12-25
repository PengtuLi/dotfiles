#!/usr/bin/env bash
set -euo pipefail

script_dir="$(cd "$(dirname "$0")" && pwd -P)"
if [[ $# != 1 || ( $1 == -* && $1 != --global ) ]]; then
  echo "用法: $0 --global | <项目目录>" >&2
  exit 2
fi
root=$1
[[ $root != --global ]] || root=$HOME
[[ -d $root ]] || { echo "目录不存在: $root" >&2; exit 1; }

link_skills() {
  local target_dir=$1 target name src skill
  mkdir -p "$target_dir"

  # 只清理本脚本创建的同名、绝对路径的失效链接。
  for target in "$target_dir"/*; do
    [[ -L $target && ! -e $target ]] || continue
    name=${target##*/}
    src=$(readlink "$target")
    if [[ $src == "$script_dir/skills/$name" || $src == "$script_dir/external-skills/$name" ]]; then
      unlink "$target"
      echo "removed $target"
    fi
  done

  for skill in "$script_dir"/{skills,external-skills}/*; do
    [[ -f $skill/SKILL.md ]] || continue
    name=${skill##*/}
    target="$target_dir/$name"
    if [[ -L $target && $target -ef $skill ]]; then
      continue
    elif [[ -e $target || -L $target ]]; then
      echo "skip $name (目标已被占用: $target)" >&2
      continue
    fi
    ln -s "$skill" "$target"
    echo "linked $target"
  done
}

link_skills "$root/.agents/skills"
link_skills "$root/.claude/skills"
