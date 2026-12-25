# Dotfiles

My personal development environment configuration.

## Quick Start

First install just and python.

```bash
git clone https://github.com/PengtuLi/dotfiles.git ~/.dotfiles
cd ~/.dotfiles
just
```

## Stack

按工具类别组织，平台相关预设见 [Justfile](#presets)。

### Shell & Terminal

| Category | Tool |
| --- | --- |
| **Shell** | Zsh + Bash |
| **Prompt** | Starship |
| **History** | Atuin |
| **Fuzzy finder** | fzf |
| **Navigation** | zoxide |
| **Terminal** | Ghostty, Windows Terminal |
| **Multiplexer** | Tmux + tmuxinator |

### Editors & IDE

| Category | Tool |
| --- | --- |
| **Editor** | Neovim (Lua + lazy.nvim) |
| **IDE** | Visual Studio Code |

### Agent Skills

[agents/](agents/README.md) 管理自写技能和第三方 Markdown 快照。一次安装会把同一份技能分别链接到 `.agents/skills/`（DeepSeek Harness 等）和 `.claude/skills/`（Claude Code）。在仓库根目录运行，前两种安装方式按需选一个：

```bash
./agents/link-skills.sh --global           # 全局安装
./agents/link-skills.sh ~/workspace/my-app # 安装到指定项目根目录
./agents/update-skills.sh                  # 更新全部第三方快照（需要 git、已登录的 gh 和 curl）
./agents/update-skills.sh hf-cli           # 只更新指定技能
```

更新后用 `git diff -- agents/external-skills/` 审查变更。已有链接会直接使用新内容，无需重新安装。

### File & System Tools

| Category | Tool |
| --- | --- |
| **File manager** | yazi |
| **ls replacement** | eza |
| **cat replacement** | bat |
| **find replacement** | fd |
| **grep replacement** | ripgrep |
| **System info** | fastfetch, btop |
| **Process / disk / network** | procs, duf, dust, doggo, gping |
| **Benchmark** | hyperfine |
| **Archive** | ouch |

### Git & Quality

| Category | Tool |
| --- | --- |
| **Git** | git, git-delta, gitui, lazygit, gh, onefetch |
| **Hooks** | Husky, pre-commit, gitleaks |
| **Commits** | Commitlint (conventional commits) |
| **Secrets** | SOPS + Age |

### Network, Proxy & VPN

| Category | Tool |
| --- | --- |
| **Proxy** | Mihomo (Clash Meta) |
| **Mesh VPN** | EasyTier |
| **Remote sync** | rclone, rsync, fswatch |
| **SSH helpers** | ssh-select, ssh-forward, sshfs-mount, rsync-auto |

### Desktop Environment

| Category | Tool |
| --- | --- |
| **macOS WM** | Aerospace |
| **macOS keyboard** | Karabiner-Elements |
| **macOS tweaks** | Mos, Caffeine, Ice, Stats |
| **Linux WM** | Niri |
| **Linux launcher** | Fuzzel |
| **Linux status** | waybar, swaync |
| **Linux lock / idle** | Hyprlock, swayidle |
| **Linux Input** | fcitx5 |
| **Windows / WSL** | PowerToys, AutoHotkey, Windows Terminal |

## License

MIT
