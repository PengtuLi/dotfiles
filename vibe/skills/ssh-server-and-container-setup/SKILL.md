---
name: ssh-server-and-container-setup
description: 通过 SSH 远程配置 Linux 服务器用户和 Docker 容器。自动化用户创建、公钥部署、GPU/NPU 容器创建、容器内 SSH 配置、本地 ~/.ssh/config 管理。当用户说"配置服务器"、"创建容器"、"添加用户"、"setup server"、"create container"时触发。
---

# 服务器 & 容器配置

通过有 sudo 权限的账户 SSH 到目标服务器，按需完成：创建用户 → 部署公钥 → 创建 GPU/NPU 容器 → 容器内 SSH 配置。

**每一步都不是必须的**：开始前先询问用户本次要做哪些步骤，每步执行前再确认是否需要（如已有可用账户则跳过创建用户，已能免密登录则跳过公钥部署）。

## 前置条件

- 本地公钥 `~/.ssh/id_rsa.pub`
- 目标服务器上有 sudo 权限的账户（已在 `~/.ssh/config` 中配置）

## 约定

- 先询问用户：目标服务器（从已有 SSH config 中选）、本次要执行哪些步骤、（如需创建用户）用户名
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

## 第 0 步：检查 sudo 是否免密（仅在需要创建用户/部署公钥时）

```bash
ssh <sudo_host> "sudo -n true 2>/dev/null && echo 'SUDO_NOPASSWD' || echo 'SUDO_NEEDS_PASSWORD'"
```

- **免密**：后续 sudo 命令直接通过 SSH 远程执行
- **需密码**：非交互式 SSH 无法执行 sudo，让用户在终端手动执行

## 第 1 步：创建用户（可选）

先询问："是否需要创建新用户？已有可用账户可跳过。"

先检查用户是否已存在（已存在则询问跳过还是删除重建）：

```bash
ssh <sudo_host> "id <username> 2>/dev/null && echo 'USER_EXISTS' || echo 'USER_OK'"
```

询问用户："用默认值 (docker,users + /bin/bash) 还是手动指定？"（需要 Docker 访问的用户必须加入 `docker` 组）

```bash
ssh <sudo_host> "sudo useradd -m -G <groups> -s <shell> <username> && echo '<username>:1234' | sudo chpasswd"
```

## 第 2 步：部署公钥 + 本地配置（可选）

先验证 `ssh <username>@<ip> whoami` 是否已免密可用，可用则跳过部署，仅按需补本地 Host 条目。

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

## 第 3 步：确认加速卡类型 & 选择镜像

检测服务器是 NVIDIA GPU 还是昇腾 NPU，并展示已有镜像让用户选择：

```bash
ssh <host> "nvidia-smi --query-gpu=index,name,memory.used,memory.total --format=csv,noheader"  # GPU
ssh <host> "npu-smi info"  # NPU
ssh <host> "docker images"
```

根据检测结果走第 4A 节（GPU）或第 4B 节（NPU）。

## 第 4 步：创建容器

先检查容器名是否占用，并扫描第一个可用端口（作为容器 SSH 端口，建议 10000+）：

```bash
ssh <host> "docker ps -a --filter name=<container_name>"
ssh <host> "for port in $(seq 10000 10999); do ss -tlnp | grep -q ':${port} ' || { echo \$port; break; }; done"
```

通用约定（两节模板均适用）：

- 容器名建议 `<username>_<suffix>`，suffix 按用途命名（如 `train`、`dev`、`exp1`）
- 模板默认 `--network host`：共享宿主机网络，**不做 `-p` 端口映射**，容器内 sshd 直接监听 `<ssh_port>`（见第 5 步）
- **复用宿主机 Claude Code（可选）**：宿主机装了 Claude Code 就不必在容器内重复安装（体积很大）。先确认宿主机的安装方式，二选一：
  - **原生安装（推荐，普通账户即可，无需 root）**：宿主机执行 `curl -fsSL https://claude.ai/install.sh | bash`，安装到 `~/.local/share/claude/`，软链在 `~/.local/bin/claude`。模板已挂载 `$HOME:$HOME`（GPU）或 `/home:/home`（NPU），容器内天然可见，只需在启动命令的 .bashrc 片段里加 `export PATH="/home/<username>/.local/bin:$PATH"`，**无需额外挂载**
  - **nvm 安装**：挂载 `~/.nvm:/root/.nvm` 并在 .bashrc 片段里加载 nvm.sh（模板中已含）
  - 模板的 .bashrc 片段同时含两种方式，按实际情况删掉不适用的行（及 nvm 挂载）；宿主机没装 Claude Code 则整段删掉
- 数据盘挂载按服务器适配：X299AII → `/share`；WZ6/WZ7 → `/data/share`；模板中的 `/data` 按实际替换，其他服务器询问用户
- `--shm-size` 与 `--ipc host` 同时存在时前者被忽略（共享宿主机 /dev/shm）
- 额外选项（按需与用户确认）：
  - `--restart unless-stopped`：宿主机重启后自动拉起容器
  - `--privileged`：特权模式，调试驱动、挂载 FUSE、直接访问硬件时需要（NPU 模板已默认开启）

### 4A. NVIDIA GPU 服务器

```bash
docker run -d --ipc host --network host \
  --gpus all \
  -e NVIDIA_DRIVER_CAPABILITIES=all \
  -v $HOME:$HOME \
  -v /data:/data \
  -v $HOME/.nvm:/root/.nvm \
  --name <container_name> \
  <image> \
  bash -c 'cat >> /root/.bashrc <<EOF
export PATH="/home/<username>/.local/bin:\$PATH"
export NVM_DIR="\$HOME/.nvm"
[ -s "/root/.nvm/nvm.sh" ] && \. "/root/.nvm/nvm.sh"
EOF
tail -f /dev/null'
```

- `tail -f /dev/null` 保持容器常驻，之后通过 `docker exec` 进入
- 指定可见 GPU（可选）：`-e NVIDIA_VISIBLE_DEVICES=0,1`（不指定则 `--gpus all` 全部可见）

### 4B. 昇腾 NPU 服务器

需要挂载达芬奇设备节点和驱动目录，并开启特权模式：

```bash
docker run -d \
  --device /dev/davinci_manager \
  --device /dev/devmm_svm \
  --device /dev/hisi_hdc \
  -v /usr/local/dcmi:/usr/local/dcmi \
  -v /usr/local/bin/npu-smi:/usr/local/bin/npu-smi \
  -v /usr/local/Ascend/driver/lib64/:/usr/local/Ascend/driver/lib64/ \
  -v /usr/local/Ascend/driver/version.info:/usr/local/Ascend/driver/version.info \
  -v /etc/ascend_install.info:/etc/ascend_install.info \
  -v /home:/home \
  -v /data:/data \
  -v ~/.nvm:/root/.nvm \
  --shm-size=512g \
  --ipc host \
  --network host \
  -u root \
  --privileged \
  --name <container_name> \
  <image> \
  bash -c 'cat >> /root/.bashrc <<EOF
export PATH="/home/<username>/.local/bin:\$PATH"
export NVM_DIR="\$HOME/.nvm"
[ -s "/root/.nvm/nvm.sh" ] && source "/root/.nvm/nvm.sh"
EOF
tail -f /dev/null'
```

- 镜像示例：`m.daocloud.io/quay.io/ascend/vllm-ascend:v0.19.1rc1`
- 验证：容器内 `npu-smi info` 应能正常输出

展示最终 `docker run` 命令，用户确认后执行。

## 第 5 步：容器内 SSH 配置

容器内命令通过 `ssh <host> "docker exec <container> bash -c '...'"` 执行。

**1. 安装并启动 SSH**（root 密码 `1234`）。`--network host` 下宿主机已占用 22 端口，容器 sshd 监听第 4 步选出的 `<ssh_port>`：

```bash
apt update && apt install -y openssh-server
mkdir -p /run/sshd
echo "PermitRootLogin yes" >> /etc/ssh/sshd_config
echo "Port <ssh_port>" >> /etc/ssh/sshd_config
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
