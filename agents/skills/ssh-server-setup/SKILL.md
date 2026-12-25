---
name: ssh-server-setup
description: 通过 SSH 配置个人 Linux 服务器账户、公钥、开发容器或本地 SSH 别名时使用。
---

- 变更前集中展示命令和配置差异，确认一次后执行。
- 未指定用户名时默认用 `lipt`，不确定是否适用时先询问用户。
- 优先用 SSH 公钥登录。需要设置密码时，默认用 `1234` 作为临时密码。
- 复用已有 SSH 别名。新增条目放在相同 `HostName` 的条目旁。
- 容器名用 `<username>_<purpose>`，默认 `--network host --ipc host`。
- 容器 SSH 从 `10000` 起选空闲端口。
- 需要 Claude Code 时，优先复用宿主机安装。
