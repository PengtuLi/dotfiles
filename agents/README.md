# Agent Skills

在本目录运行，选择全局或项目安装。两种方式都会为 DeepSeek Harness（DSH）和 Claude Code 创建独立的符号链接，指向同一份技能源目录。

| 范围 | DSH 等兼容工具 | Claude Code |
| --- | --- | --- |
| 全局 | `~/.agents/skills/` | `~/.claude/skills/` |
| 项目 | `<项目根目录>/.agents/skills/` | `<项目根目录>/.claude/skills/` |

```sh
./link-skills.sh --global           # 全局安装
./link-skills.sh ~/workspace/my-app # 项目安装，传入 Git 仓库根目录
```

只安装含 `SKILL.md` 的目录。重复运行会保留正确链接，跳过同名文件、目录和其他来源的链接，只清理指向本仓库已删除技能的失效链接。

## Find skill

全局安装（注意：find-skills 使用 PromptScript，全局安装时可能会显示一个兼容性警告，但最终可正常工作）

```sh
# skills.sh - Agent Skills Directory (Vercel)
# https://skills.sh
npx skills add vercel-labs/skills --skill find-skills -g
```

## 编码

```sh
# Anthropic 官方 skills（必装，官方推荐 plugin 方式，自动更新）
# https://github.com/anthropics/skills
claude plugin marketplace add anthropics/skills
# document-skills: docx/pdf/pptx/xlsx 文档处理；example-skills: 其余示例 skills
claude plugin install document-skills@anthropic-agent-skills
claude plugin install example-skills@anthropic-agent-skills
```

```sh
# Matt Pocock 大神技能（官方推荐 plugin 方式，自动更新）
# https://github.com/mattpocock/skills
claude plugin install mattpocock-skills@claude-plugins-official
# 安装后每个仓库运行一次 /setup-matt-pocock-skills 配置
```

## 其他

```sh
# ADHD 友好输出（行动优先、步骤编号、压制跑题）
# https://github.com/ayghri/i-have-adhd
# 官方推荐 plugin 方式：除 skill 外还带 SessionStart hook，
# 创建 ~/.claude/.i-have-adhd-always 标志文件可开启常驻模式（每个会话自动注入规则）
claude plugin marketplace add ayghri/i-have-adhd
claude plugin install i-have-adhd@i-have-adhd
```

## 外部 skills（可脚本更新）

第三方 skill 的文档快照放在 `./external-skills/`，与自写 skill 分开维护。脚本只同步 .md 文件（单文件或整个 skill 目录，不拉 assets 等二进制依赖），新增 skill 时在脚本顶部加一行配置。更新：

```sh
./update-skills.sh                  # 同步全部
./update-skills.sh hf-cli humanizer # 只同步指定技能
```

更新需要 Git、已登录的 GitHub CLI（`gh`）和 `curl`。每个技能从同一提交下载到临时目录，通过检查后整体替换，上游已删除的文档也会移除。若快照有未提交的改动，脚本不会覆盖它。单个技能失败不影响其他技能，最终返回非零状态。

更新前先提交需要保留的修改，更新后用 `git status --short -- external-skills/` 和 `git diff -- external-skills/` 检查新增文件和内容变化。已有链接无需重建。

- `./external-skills/taste-skill/` 反模板前端设计（先读懂需求再推断设计方向，落地页/作品集/重构，产出不像模板套的界面） — https://github.com/Leonxlnx/taste-skill → "做一个 Awwwards 风格的落地页" / "帮我重新设计这个主页，别像模板"
- `./external-skills/hf-cli/` HuggingFace Hub CLI（`hf` 命令：模型/数据集/Space 上传下载、repo 管理、论文查找阅读、jobs、推理端点；替代旧 huggingface-papers 和已弃用的 huggingface-cli） — https://github.com/huggingface/skills/tree/main/skills/hf-cli → "帮我下载这个 HF 模型" / "帮我看看这篇论文 2602.08025"
- `./external-skills/humanizer/` 去 AI 味文本润色（识别并改写 AI 腔：not-X-but-Y 对比、强行三段排比、破折号滥用、空洞拔高等，保留原意） — https://github.com/blader/humanizer → "帮我把这段文字去 AI 味" / "润色一下，别像 AI 写的"

注意：只同步 .md 意味着上游的非文档依赖（如 taste-skill 的 css/js 资产脚本）不在本地。skill 若运行时需要这些资产，改用官方方式装完整版（`npx skills add <owner>/<repo> -g`）。

## 本地 skills（自写）

- `./skills/learn/` 从实际工作中学习：`/learn` 复盘，`/learn deep [主题或序号]` 深入机制，`/learn save [路径]` 保存学习心得。

- `./skills/understand-project/` 系统化理解新代码库（全局认知→跑起来→数据流架构→约定边界→动手实践） → "帮我理解这个项目" / "我刚接触这个代码库，带我过一遍"
- `./skills/add-educational-comments/` 为源码添加中文教学注释 → "给 main.py 添加教学注释"
- `./skills/ssh-server-setup/` SSH 远程配置 Linux 服务器用户和 Docker 容器（用户创建、公钥部署、GPU 容器创建、容器内 SSH 配置、本地 ~/.ssh/config 管理） → "配置服务器创建容器" / "给服务器添加新用户"
