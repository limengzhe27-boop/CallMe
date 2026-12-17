#!/usr/bin/env bash

# 设置环境变量，确保 launchd 环境下能找到 Xcode 和命令行工具
export PATH="/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin:/Applications/Xcode.app/Contents/Developer/usr/bin:$PATH"

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$PROJECT_DIR" || exit 1

LOG_FILE="$HOME/Library/Logs/CallMe_autorefresh.log"
TIMESTAMP_FILE="$HOME/.callme_last_refresh_timestamp"
DERIVED_DATA_PATH="$PROJECT_DIR/.codex-device"
APP_PATH="$DERIVED_DATA_PATH/Build/Products/Debug-iphoneos/CallMe.app"

# 默认每隔 3 天允许续期，实际有效期由 Apple 签名配置决定
REFRESH_INTERVAL=259200

log() {
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] $1" >> "$LOG_FILE"
}

notify() {
    local title="$1"
    local message="$2"
    osascript -e "display notification \"$message\" with title \"$title\"" 2>/dev/null || true
}

# 检查当前是否需要刷新（强制模式，或者距离上次刷新超过 3 天）
check_due() {
    if [[ "$1" == "--force" ]]; then
        return 0
    fi
    if [[ ! -f "$TIMESTAMP_FILE" ]]; then
        return 0
    fi
    local last_time
    last_time=$(cat "$TIMESTAMP_FILE" 2>/dev/null || echo 0)
    local current_time
    current_time=$(date +%s)
    local elapsed=$(( current_time - last_time ))
    if (( elapsed >= REFRESH_INTERVAL )); then
        return 0
    else
        local remaining_days=$(( (REFRESH_INTERVAL - elapsed) / 86400 ))
        log "暂不需要刷新，证书还剩足够有效期 (约 $remaining_days 天后下次自动续期)。"
        return 1
    fi
}

# 查找已配对且在线的物理 iPhone
get_available_device_id() {
    xcrun devicectl list devices 2>/dev/null | grep "physical" | grep "available" | grep -oE '[0-9A-Fa-f]{8}-[0-9A-Fa-f]{16}|[0-9A-Fa-f-]{36}' | head -n 1 || true
}

do_refresh() {
    local device_id="$1"
    log "开始为设备 ($device_id) 执行自动续期与构建..."

    # 1. 签名与编译
    if ! xcodebuild -project CallMe.xcodeproj \
        -scheme CallMe \
        -destination 'generic/platform=iOS' \
        -derivedDataPath "$DERIVED_DATA_PATH" \
        -allowProvisioningUpdates \
        build >> "$LOG_FILE" 2>&1; then
        log "❌ 编译/签名续期失败，详情参见日志。"
        return 1
    fi

    # 2. 安装到设备
    if ! xcrun devicectl device install app --device "$device_id" "$APP_PATH" >> "$LOG_FILE" 2>&1; then
        log "❌ 应用推送安装失败，请确认设备是否锁屏。"
        return 1
    fi

    # 3. 记录时间并通知
    date +%s > "$TIMESTAMP_FILE"
    log "🎉 成功刷新并安装 CallMe 到手机！证书已重新顺延 7 天。"
    notify "CallMe 自动续期成功" "已签名并重新安装 CallMe。"
    return 0
}

# 检查是否到期
if ! check_due "$1"; then
    exit 0
fi

# 检查设备是否在线
DEVICE_ID=$(get_available_device_id)
if [[ -z "$DEVICE_ID" ]]; then
    log "检测到已到续期周期，但手机尚未连接或未解锁，待下次检测时自动重试。"
    exit 0
fi

do_refresh "$DEVICE_ID"
