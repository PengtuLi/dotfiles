---
name: ssh-server-and-container-setup
description: 通过 SSH 远程配置 Linux 服务器用户和 Docker 容器。自动化用户创建、公钥部署、GPU 容器创建、容器内 SSH 配置、本地 ~/.ssh/config 管理。当用户说"配置服务器"、"创建容器"、"添加用户"、"setup server"、"create container"时触发。
---

# 服务器 & 容器配置

通过有 sudo 权限的账户 SSH 到目标服务器，完成：创建用户 → 部署公钥 → 创建 GPU 容器 → 容器内 SSH 配置。

## 前置条件

- 本地公钥 `~/.ssh/id_rsa.pub`
- 目标服务器上有 sudo 权限的账户（已在 `~/.ssh/config` 中配置）

## 约定

- 先询问用户：目标服务器（从已有 SSH config 中选）、要创建的用户名
- **useradd、docker run、ssh-copy-id、修改 ~/.ssh/config 执行前必须展示完整命令并让用户确认**
- 默认密码均为 `1234`，提醒用户生产环境需修改
- 新增 Host 条目插入到 `~/.ssh/config` 中同服务器（同 HostName）现有条目附近，不要追加到文件末尾：

```
Host <host>
  HostName <ip>
  User <username>
  Port <port>
  [ProxyJump <jump_host>]
```

## 第 0 步：检查 sudo 是否免密

```bash
ssh <sudo_host> "sudo -n true 2>/dev/null && echo 'SUDO_NOPASSWD' || echo 'SUDO_NEEDS_PASSWORD'"
```

- **免密**：后续 sudo 命令直接通过 SSH 远程执行
- **需密码**：非交互式 SSH 无法执行 sudo，让用户在终端手动执行

## 第 1 步：创建用户

先检查用户是否已存在（已存在则询问跳过还是删除重建）：

```bash
ssh <sudo_host> "id <username> 2>/dev/null && echo 'USER_EXISTS' || echo 'USER_OK'"
```

询问用户："用默认值 (docker,users + /bin/bash) 还是手动指定？"（需要 Docker 访问的用户必须加入 `docker` 组）

```bash
ssh <sudo_host> "sudo useradd -m -G <groups> -s <shell> <username> && echo '<username>:1234' | sudo chpasswd"
```

## 第 2 步：部署公钥 + 本地配置

**优先用 `ssh-copy-id`**（交互式，提示密码时输入 `1234`）：

```bash
ssh-copy-id <username>@<ip>
```

仅在 `ssh-copy-id` 不可用时，通过 sudo 用户手动部署：

```bash
ssh <sudo_host> "sudo mkdir -p /home/<username>/.ssh && sudo tee /home/<username>/.ssh/authorized_keys" < ~/.ssh/id_rsa.pub
ssh <sudo_host> "sudo chown -R <username>:<username> /home/<username>/.ssh && sudo chmod 700 /home/<username>/.ssh && sudo chmod 600 /home/<username>/.ssh/authorized_keys"
```

按「约定」添加本地 Host 条目，验证：`ssh <host> "whoami"` 应返回 `<username>`。

## 第 3 步：选择 Docker 镜像

展示 GPU 状态和已有镜像，让用户选择：

```bash
ssh <host> "nvidia-smi --query-gpu=index,name,memory.used,memory.total --format=csv,noheader"
ssh <host> "docker images"
```

## 第 4 步：创建容器

先检查容器名是否占用，并扫描第一个可用端口（建议 10000+）：

```bash
ssh <host> "docker ps -a --filter name=<container_name>"
ssh <host> "for port in $(seq 10000 10999); do ss -tlnp | grep -q ':${port} ' || { echo \$port; break; }; done"
```

基础模板（挂载路径按服务器适配，见下方预设）：

```bash
docker run -itd \
  --gpus all \
  --ipc host \
  --restart unless-stopped \
  --name <container_name> \
  -p <ssh_port>:22 \
  -v <share_path>/<username>/workspace:/root/workspace \
  <image>
```

- 容器名建议 `<username>_<suffix>`，suffix 按用途命名（如 `train`、`dev`、`exp1`）
- 挂载路径预设：X299AII → `/share`；WZ6/WZ7 → `/data/share`；其他服务器询问用户
- 额外选项（按需与用户确认）：
  - `--privileged`：特权模式，调试 GPU 驱动、挂载 FUSE、直接访问硬件时需要
  - `--network host`：共享宿主机网络，直接用宿主机端口
  - `--shm-size=8g`：PyTorch DataLoader 常需调大（与 `--ipc host` 互斥，用了 `--ipc host` 时会被忽略）
  - `-e NVIDIA_VISIBLE_DEVICES=0,1`：指定可见 GPU（不指定则 `--gpus all`）

展示最终 `docker run` 命令，用户确认后执行。

## 第 5 步：容器内 SSH 配置

容器内命令通过 `ssh <host> "docker exec <container> bash -c '...'"` 执行。

**1. 安装并启动 SSH**（root 密码 `1234`）：

```bash
apt update && apt install -y openssh-server
mkdir -p /run/sshd
echo "PermitRootLogin yes" >> /etc/ssh/sshd_config
service ssh start
echo "root:1234" | chpasswd
```

配置自启（容器重启后 sshd 自动运行）：

```bash
cat >> /root/.bashrc <<'EOF'
if ! pgrep sshd > /dev/null 2>&1; then
  service ssh start 2>/dev/null
fi
EOF
```

**2. 部署公钥**，优先 `ssh-copy-id -p <ssh_port> root@<ip>`（密码 `1234`），或手动：

```bash
ssh <host> "docker exec -i <container> bash -c 'mkdir -p /root/.ssh && chmod 700 /root/.ssh && cat > /root/.ssh/authorized_keys && chmod 600 /root/.ssh/authorized_keys'" < ~/.ssh/id_rsa.pub
```

**3. Locale 配置**：

```bash
apt install -y locales
locale-gen en_US.UTF-8 zh_SG.UTF-8
echo "export LANG=en_US.UTF-8" >> /root/.bashrc
echo "export LC_ALL=en_US.UTF-8" >> /root/.bashrc
```

**4. 添加本地 Host 条目**（按「约定」，User root、Port `<ssh_port>`），验证：`ssh <host> "whoami"` 应返回 `root`。
