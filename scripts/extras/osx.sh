#!/usr/bin/env bash

set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
source "$ROOT_DIR/scripts/lib/common.sh"

# Get the absolute path of the directory where the script is located
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

register_keyboard_shortcuts() {
    # Register CTRL+/ keyboard shortcut to avoid system beep when pressed
    info "Registering keyboard shortcuts..."
    mkdir -p "$HOME/Library/KeyBindings"
    cat >"$HOME/Library/KeyBindings/DefaultKeyBinding.dict" <<EOF
EOF
}

enable_dev_tools_security() {
    sudo DevToolsSecurity --enable
}

enable_touch_id_for_sudo() {
    info "Enabling Touch ID for sudo..."
    # macOS Sonoma+ 提供 /etc/pam.d/sudo_local 供用户自定义，系统更新不会重置；
    # 直接改 /etc/pam.d/sudo 会在大版本更新后失效
    local pam_file="/etc/pam.d/sudo_local"
    local touch_id_line="auth sufficient pam_tid.so"

    if grep -q "$touch_id_line" "$pam_file" 2>/dev/null; then
        info "Touch ID already enabled for sudo"
        return
    fi

    printf '%s\n' "$touch_id_line" | sudo tee -a "$pam_file" >/dev/null
    info "Touch ID enabled for sudo"
}

remap_window_tiling_hotkeys() {
    # 把 macOS 原生窗口平铺热键改成 cmd+[（左半屏）/ cmd+]（右半屏）
    # symbolichotkeys: 240=左半屏 241=右半屏（macOS 26 Tahoe 实测，GUI 录入验证）
    # 79-82 是旧版脚本猜错的幽灵 ID，写入前先删除，否则 GUI 报快捷键冲突
    # 系统级快捷键，与菜单语言无关；aerospace 不拦截这两个键，直接透传给系统
    # 由 WindowManager 读取，注销重新登录后才生效
    info "Remapping window tiling hotkeys to cmd+[ / cmd+]..."
    python3 - <<'EOF'
import plistlib, subprocess
raw = subprocess.run(['defaults', 'export', 'com.apple.symbolichotkeys', '-'], capture_output=True).stdout
d = plistlib.loads(raw)
hk = d['AppleSymbolicHotKeys']
CMD = 1048576  # command down
for ghost in ('79', '80', '81', '82'):
    hk.pop(ghost, None)
for key, char, code in (('240', 91, 33), ('241', 93, 30)):  # [ 和 ]
    hk.setdefault(key, {'enabled': True, 'value': {'type': 'standard'}})
    hk[key]['enabled'] = True
    hk[key]['value'] = {'parameters': [char, code, CMD], 'type': 'standard'}
subprocess.run(['defaults', 'import', 'com.apple.symbolichotkeys', '-'], input=plistlib.dumps(d), check=True)
EOF
    /System/Library/PrivateFrameworks/SystemAdministration.framework/Resources/activateSettings -u
    info "Window tiling hotkeys remapped"
    warning "需注销并重新登录后生效"
}

apply_osx_system_defaults() {
    info "Applying OSX system defaults..."

    # Avoid creating .DS_Store files on network volumes
    defaults write com.apple.desktopservices DSDontWriteNetworkStores -bool true

    # Show hidden files inside the finder
    defaults write com.apple.finder "AppleShowAllFiles" -bool true

    # Do not rearrange spaces automatically
    defaults write com.apple.dock "mru-spaces" -bool false

    # window arrange by app
    defaults write com.apple.dock expose-group-apps -bool true

    # Merge all displays into one Space (turn OFF "Displays have separate Spaces")
    defaults write com.apple.spaces spans-displays -bool true

    # Dock auto hide
    # defaults write com.apple.dock autohide -bool true

}

setup_bluetooth_sleep_guard() {
    # 合盖入睡自动关蓝牙、唤醒恢复，防止外部蓝牙设备频繁 DarkWake 导致过夜掉电
    # 代价：蓝牙外设无法唤醒电脑，需开盖或按内置键盘唤醒
    read -r -p "Enable Bluetooth sleep guard (sleepwatcher + blueutil)? [y/N] " answer
    if [[ ! "$answer" =~ ^[Yy]$ ]]; then
        info "Skipped Bluetooth sleep guard"
        return
    fi

    info "Setting up Bluetooth sleep guard..."

    if ! command -v blueutil >/dev/null || ! brew list sleepwatcher >/dev/null 2>&1; then
        warning "blueutil/sleepwatcher 未安装（请先 brew bundle Brewfile.osx），跳过蓝牙睡眠守护配置"
        return
    fi

    local blueutil_path
    blueutil_path="$(command -v blueutil)"

    cat >"$HOME/.sleep" <<EOF
#!/bin/bash
# 入睡时记录蓝牙状态并关闭蓝牙，防止外部蓝牙设备频繁 DarkWake 耗电
$blueutil_path -p > "\$HOME/.blueutil-state"
$blueutil_path -p 0
EOF

    cat >"$HOME/.wakeup" <<EOF
#!/bin/bash
# 唤醒时恢复入睡前的蓝牙状态（睡前本来就是关的则保持关闭）
state=\$(cat "\$HOME/.blueutil-state" 2>/dev/null || echo 1)
$blueutil_path -p "\$state"
EOF

    chmod +x "$HOME/.sleep" "$HOME/.wakeup"
    brew services start sleepwatcher
    info "Bluetooth sleep guard enabled"
}

check_sleep_power_settings() {
    # 检测睡眠省电设置，未设置则提示用户开启（防止合盖后蓝牙频繁唤醒导致过夜掉电）
    info "Checking sleep power settings..."

    local remote_wake powernap tcpkeepalive
    remote_wake=$(defaults read /Library/Preferences/com.apple.Bluetooth RemoteWakeEnabled 2>/dev/null || echo 1)
    powernap=$(pmset -g custom | awk '/Battery Power/{f=1} /AC Power/{f=0} f && $1=="powernap"{print $2}')
    tcpkeepalive=$(pmset -g custom | awk '/Battery Power/{f=1} /AC Power/{f=0} f && $1=="tcpkeepalive"{print $2}')

    if [ "$remote_wake" != "0" ]; then
        warning "蓝牙唤醒未关闭（合盖后外设可能频繁唤醒电脑耗电），建议执行："
        warning "  sudo defaults write /Library/Preferences/com.apple.Bluetooth RemoteWakeEnabled -bool false"
    fi
    if [ "$powernap" != "0" ]; then
        warning "电池模式 Power Nap 未关闭（睡眠中定时唤醒同步），建议执行："
        warning "  sudo pmset -b powernap 0"
    fi
    if [ "$tcpkeepalive" != "0" ]; then
        warning "电池模式 TCP Keep Alive 未关闭（睡眠中保持联网，会影响查找我的 Mac），按需执行："
        warning "  sudo pmset -b tcpkeepalive 0"
    fi
}

if [ "$(basename "$0")" = "$(basename "${BASH_SOURCE[0]}")" ]; then
    register_keyboard_shortcuts
    enable_dev_tools_security
    enable_touch_id_for_sudo
    apply_osx_system_defaults
    remap_window_tiling_hotkeys
    setup_bluetooth_sleep_guard
    check_sleep_power_settings
fi

success "OSX 额外步骤完成"
