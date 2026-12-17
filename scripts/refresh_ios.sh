#!/usr/bin/env bash
set -e

PROJECT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
cd "$PROJECT_DIR"

DERIVED_DATA_PATH="$PROJECT_DIR/.codex-device"
APP_PATH="$DERIVED_DATA_PATH/Build/Products/Debug-iphoneos/CallMe.app"

notify() {
    local title="$1"
    local message="$2"
    osascript -e "display notification \"$message\" with title \"$title\"" 2>/dev/null || true
}

get_device_info() {
    xcrun devicectl list devices 2>/dev/null | grep -E "(iPhone|physical)" | grep -v "simulated" | head -n 1 || true
}

build_app() {
    echo "==> 正在使用最新证书签名并编译 CallMe..."
    xcodebuild -project CallMe.xcodeproj \
        -scheme CallMe \
        -destination 'generic/platform=iOS' \
        -derivedDataPath "$DERIVED_DATA_PATH" \
        -allowProvisioningUpdates \
        build
    echo "==> 编译完成！"
}

install_app() {
    local device_id="$1"
    echo "==> 正在安装到设备 ($device_id)..."
    xcrun devicectl device install app --device "$device_id" "$APP_PATH"
    echo "==> 安装成功！"
    notify "CallMe 刷新成功" "已成功为您手机刷新安装 CallMe！"
}

run_once() {
    build_app
    local device_line=$(get_device_info)
    if [[ -z "$device_line" ]]; then
        echo "❌ 未检测到已配对的 iPhone，请确保手机已连接并解锁屏幕！"
        exit 1
    fi
    local state=$(echo "$device_line" | awk '{print $(NF-2)}')
    local device_id=$(echo "$device_line" | awk '{print $(NF-3)}')

    if [[ "$state" != "available"* ]]; then
        echo "⚠️ 设备当前状态为: $state (尚未准备就绪，请解锁手机并保持在同一 Wi-Fi 或插好数据线)"
        exit 1
    fi

    install_app "$device_id"
}

watch_mode() {
    echo "👀 已启动监听模式：正在等待 iPhone 连接并解锁..."
    echo "提示：只要手机通过 USB 插上或在同一 Wi-Fi 下解锁唤醒，脚本将自动刷新安装！"
    notify "CallMe 自动监听已启动" "等待 iPhone 连接并解锁后将自动刷新..."

    local last_installed_at=0

    while true; do
        local device_line=$(get_device_info)
        if [[ -n "$device_line" ]]; then
            if echo "$device_line" | grep -q "available"; then
                local device_id=$(echo "$device_line" | grep -oE '[0-9A-Fa-f]{8}-[0-9A-Fa-f]{16}|[0-9A-Fa-f-]{36}')
                local current_time=$(date +%s)
                if (( current_time - last_installed_at > 600 )); then
                    echo "🎉 检测到 iPhone 已就绪 ($device_id)！立即开始自动刷新..."
                    build_app
                    install_app "$device_id"
                    last_installed_at=$(date +%s)
                    echo "✅ 自动刷新完成！继续在后台保持监听..."
                fi
            fi
        fi
        sleep 5
    done
}

if [[ "$1" == "--watch" ]]; then
    watch_mode
else
    run_once
fi
