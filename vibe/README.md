注意，安装时请询问用户安装位置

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
# 复杂 PPT 生成
# https://github.com/hugohe3/ppt-master
npx skills add hugohe3/ppt-master
```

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
./update-external-skills.sh          # 同步全部
./update-external-skills.sh hf-cli   # 只同步指定 skill
```

- `./external-skills/taste-skill/` 反模板前端设计（先读懂需求再推断设计方向，落地页/作品集/重构，产出不像模板套的界面） — https://github.com/Leonxlnx/taste-skill → "做一个 Awwwards 风格的落地页" / "帮我重新设计这个主页，别像模板"
- `./external-skills/hf-cli/` HuggingFace Hub CLI（`hf` 命令：模型/数据集/Space 上传下载、repo 管理、论文查找阅读、jobs、推理端点；替代旧 huggingface-papers 和已弃用的 huggingface-cli） — https://github.com/huggingface/skills/tree/main/skills/hf-cli → "帮我下载这个 HF 模型" / "帮我看看这篇论文 2602.08025"
- `./external-skills/weread-skills/` 微信读书助手（搜索、书架、笔记划线、书评、阅读统计、推荐；需 `WEREAD_API_KEY` 环境变量） — https://github.com/Tencent/WeChatReading → "看看我的书架" / "导出我在三体里的划线"
- `./external-skills/humanizer/` 去 AI 味文本润色（识别并改写 AI 腔：not-X-but-Y 对比、强行三段排比、破折号滥用、空洞拔高等，保留原意） — https://github.com/blader/humanizer → "帮我把这段文字去 AI 味" / "润色一下，别像 AI 写的"

注意：只同步 .md 意味着上游的非文档依赖（如 taste-skill 的 css/js 资产脚本）不在本地。skill 若运行时需要这些资产，改用官方方式装完整版（`npx skills add <owner>/<repo> -g`）。

## 本地 skills（自写）

- `./CLAUDE.md` Karpathy 编码风格（必装）— https://github.com/multica-ai/andrej-karpathy-skills
- `./skills/paper-glance-skill/` 论文全能处理（分析、思维导图、审稿、播客） → "帮我看这篇论文" / "上传 PDF 做审稿"
- `./skills/academic-pptx-skill/` 学术 PPT 内容与结构 → "帮我做一篇关于 X 论文的会议演讲 PPT"
- `./skills/understand-project/` 系统化理解新代码库（全局认知→跑起来→数据流架构→约定边界→动手实践） → "帮我理解这个项目" / "我刚接触这个代码库，带我过一遍"
- `./skills/add-educational-comments/` 为代码添加教学注释（按知识水平生成中文教育性注释） → "给 main.py 添加教学注释"
- `./skills/ssh-server-and-container-setup/` SSH 远程配置 Linux 服务器用户和 Docker 容器（用户创建、公钥部署、GPU 容器创建、容器内 SSH 配置、本地 ~/.ssh/config 管理） → "配置服务器创建容器" / "给服务器添加新用户"
- `./skills/docusaurus-blog-guide/` Docusaurus 博客与文档站点指南（配置、Markdown/MDX、部署、官方文档引用） → "Docusaurus 博客配置在哪里" / "Docusaurus 支持哪些 Markdown 功能"
- `./skills/feynman-perspective/` 费曼学习法思维顾问（命名≠理解、反自欺 + cargo cult 检测、具象类比、诚实面对不确定性，事实型问题先联网核实；单文件精简版，不扮演本人）→ "用费曼的视角看看我这个想法" / "这是不是 cargo cult" / "我真的理解了还是只记住了名字"
