#!/bin/bash
# 极简状态栏：模型 · effort | 目录 | git 分支● | 上下文% | ADHD 指示灯
# 依赖：jq、git。输入为 Claude Code statusLine 的 stdin JSON。
input=$(cat)
IFS=$'\t' read -r model effort dir pct < <(printf '%s' "$input" | jq -r '[
  .model.display_name // "?",
  .effort.level // "",
  (.workspace.current_dir // .cwd // ""),
  (.context_window.used_percentage // "" | tostring)
] | @tsv')

effort=$(printf '%s' "$effort" | awk '{print toupper(substr($0,1,1)) substr($0,2)}')

branch=$(git -C "$dir" branch --show-current 2>/dev/null)
dirty=""
if [ -n "$branch" ] && [ -n "$(git -C "$dir" status --porcelain 2>/dev/null | head -1)" ]; then
  dirty=" ●"
fi

R=$'\033[0m'; CM=$'\033[96m'; CD=$'\033[92m'; CG=$'\033[94m'; CP=$'\033[95m'
out="${CM}${model}"
[ -n "$effort" ] && out+=" · ${effort}"
out+="${R} | ${CD}󰉋 ${dir##*/}${R}"
[ -n "$branch" ] && out+=" | ${CG}󰊢 ${branch}${dirty}${R}"
[ -n "$pct" ] && out+=" | ${CP}${pct}%${R}"
[ -e "$HOME/.claude/.i-have-adhd-always" ] && out+=" | 🧠 ADHD"
printf '%s' "$out"
