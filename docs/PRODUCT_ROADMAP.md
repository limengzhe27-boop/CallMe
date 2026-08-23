# CallMe 产品审计与优化路线

更新日期：2026-08-24

## 产品定位

CallMe 的核心不是“恶作剧素材库”，而是一个本地、快速、可信的解围工具：用户用 2～3 次
操作安排一通来电，在尴尬谈话、饭局、会议或其他不方便直接离开的场景中，借接电话自然
离开。真实性、触发可靠性和隐蔽操作速度优先于功能数量。

## 市面同类产品给出的启示

### iPhone

- [Introscape](https://apps.apple.com/us/app/fake-call-introscape/id6752501554) 把 CallKit、
  Home Screen Widget、Apple Watch、语音档案和安全分享组合成“解围/安全工具”。可借鉴的
  是隐蔽快捷触发和使用场景表达，不应照搬其品牌或页面。
- [Fake Call - Call Simulator](https://apps.apple.com/us/app/fake-call-call-simulator/id6791771075)
  提供快速预设、接听控制、语音消息、按键音、历史记录和引导测试。可借鉴的是首次使用
  前的自检，以及把接听后的声音也做完整。

### Android

- [Fake Incoming Call Prank](https://play.google.com/store/apps/details?id=com.jackassapps.fakecall.fakecallreceiver)
  提供立即触发、自定义延迟、来电人照片、接听语音和多品牌界面主题。可借鉴的是“立即
  来电”与设备风格适配，但 Android 系统电话页应优先交给默认电话 App，而不是强行画成
  另一个品牌。
- [Call Assistant - Fake Call](https://play.google.com/store/apps/details?id=com.techinnate.android.fakecallme)
  支持动态快捷方式、固定时刻安排、联系人、录音和铃声/通话时长设置。可借鉴的是桌面
  快捷入口与固定日期时间。
- [CallTimer](https://play.google.com/store/apps/details?id=com.calltimer.app) 通过真实电话网络
  解决 App 被关闭或系统挂起后的可靠性问题，但需要手机号验证、服务器和按次成本，与
  CallMe 当前“0 成本、本地运行”的边界不同，只作为远期付费路线参考。

## 平台边界

- Apple 官方说明普通 App 进入后台后很快可能被挂起，`beginBackgroundTask` 只提供有限的
  收尾时间；它不是任意时长的本地定时器。CallKit 能提供系统来电 UI，但可靠的远程 VoIP
  来电通常依赖 PushKit/APNs 和真实通信场景。
- Android 可以用精确闹钟触发，但 Android 14 以后全屏来电属于特殊权限；应用必须引导
  用户授权，并在权限或厂商后台弹窗能力被拒绝时降级为高优先级通知。

参考：

- [Apple：CallKit](https://developer.apple.com/documentation/callkit)
- [Apple：后台执行时间](https://developer.apple.com/documentation/uikit/extending-your-app-s-background-execution-time)
- [Google Play：全屏来电权限要求](https://support.google.com/googleplay/android-developer/answer/13392821)

## 当前审计结论

### 已具备的优势

- iOS 使用 CallKit，Android 手机来电使用 Telecom，系统来电模式不依赖纯自绘假页面。
- 两端都有姓名、号码、头像、微信语音/视频、本地铃声、接听音频、模板和诊断记录。
- Android 已有精确闹钟、重启恢复、全屏通知与厂商权限入口。
- 配置和素材留在本机，不需要账号、数据库或服务器。

### 当前最高风险

1. iOS 长时间锁屏/后台后，本地进程可能被挂起，无法承诺准时触发。
2. Android 全屏页面同时受到 Android 版本、全屏通知权限和厂商后台策略影响。
3. 微信样式只能做视觉近似；公开分发还涉及名称、图标和铃声素材的授权边界。
4. 目前缺少自动化 UI/真机矩阵，页面改动仍需人工回归三种来电方式。

## 分阶段方案

### P0：核心链路稳定（当前批次）

- 两端首页提供“立即来电”，无需进入诊断页。
- iOS 快捷时间与 Android 对齐：10 秒、30 秒、1 分钟、3 分钟、5 分钟。
- iOS 保存待触发计划；App 在计划到点前重新打开时自动恢复，刚错过不超过 30 秒时补
  触发，过期更久则明确丢弃，避免在错误场合突然响起。
- 保留清晰的诊断事件，区分“定时未执行”“CallKit/Telecom 被拒绝”“全屏权限不足”。

### P1：三秒内完成操作

- iOS Home Screen Widget / App Shortcut：立即、10 秒、30 秒。
- Android pinned/dynamic shortcut：立即、10 秒、30 秒。
- 支持选择具体日期和时间，而不仅是相对延迟。
- 为“老板”“家人”模板增加长按快捷安排。

### P2：接听后的可信度

- 内置几组原创、可再分发的接听对白音频和场景脚本。
- 接听音频支持循环、延迟播放、自动结束时长。
- 通话记录只记录本地模拟结果和触发偏差，不进入系统真实通信数据。

### P3：验证与分发

- 建立 iPhone 前台/后台/锁屏 10 秒、30 秒、1/3/5 分钟的真机回归表。
- Android 至少覆盖小米、华为/荣耀、OPPO/一加、vivo、三星和 Pixel 各一台；没有真机
  证据的厂商配置只标为响应式基线。
- 若要公开发布，先替换未获公开授权的铃声与第三方品牌视觉，再分别评估 App Store 和
  Google Play 对 CallKit、全屏来电权限及误导性模拟界面的审核要求。

## 暂不做

- 不为解决 iOS 后台限制而伪装成真实 VoIP 服务。
- 不在未验证前增加服务器、登录、云同步或订阅。
- 不把所有 Android 手机强制画成小米或 iPhone；系统电话页跟随默认电话 App，自绘微信
  风格只做响应式布局和按厂商微调。
- 不追求逐像素复制微信或系统私有界面，优先保证流程、层级、声音和操作位置可信。
