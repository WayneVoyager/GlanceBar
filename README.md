# GlanceBar

> A minimalist macOS menu bar resource monitor — see your CPU, memory, and network speeds at a glance.
>
> macOS 状态栏资源监视器，菜单栏一眼看到 CPU、内存、网速。

[![License: MIT](https://img.shields.io/badge/license-MIT-blue.svg)](LICENSE)
[![macOS 13+](https://img.shields.io/badge/macOS-13%2B-blue.svg)](#requirements)
[![Swift 5.9+](https://img.shields.io/badge/Swift-5.9%2B-orange.svg)](Package.swift)

---

## 截图 / Screenshot

```
↓ 1.2 K  CPU  23%
↑   0 B  MEM  47%
```

> 双行布局，等宽字体，字符位置永远稳定（不会因为数字变化而推动布局）。
>
> Two-line layout, monospaced font, fixed positions — text never shifts as values change.

---

## 特性 / Features

- ⚡ **轻量** — 静态 RSS 约 52 MB，CPU 0% 稳态（M 系列）
- 📊 **三项核心指标** — CPU 占用、内存占用（百分比）、上下行网速
- 🎯 **精确** — 用 64-bit `sysctl(IFMIB_IFDATA)` 拿网络计数（不是 `getifaddrs`，规避其 32-bit 溢出与 macOS 11+ utun 翻倍 bug）
- 🌗 **自动跟随暗/亮模式** — 模板图标，无需配置
- 🔇 **零配置** — 没有偏好窗口，没有打扰，启动即用
- 🪶 **无 Dock 图标** — 仅菜单栏

---

## 系统要求 / Requirements

- macOS **13.0 Ventura** 及以上
- Apple Silicon (arm64) — Intel 也能编译，但 Release 只发 arm64

---

## 安装 / Install

### 方式 1：从 Release 下载（推荐）

1. 去 [Releases](https://github.com/WayneVoyager/GlanceBar/releases) 下载 `GlanceBar.app.zip`
2. 解压，把 `GlanceBar.app` 拖进 `/Applications`
3. **首次打开**：因为是 ad-hoc 签名（未公证），系统会拦：
   - 在 Finder 里**右键** `GlanceBar.app` → 选「打开」→ 弹窗里再点「打开」
   - 之后双击就能直接运行

### 方式 2：从源码构建

```bash
git clone https://github.com/WayneVoyager/GlanceBar.git
cd GlanceBar
swift build -c release
./Scripts/make-app.sh        # 产物：build/GlanceBar.app
open build/GlanceBar.app
```

只要装了 Xcode Command Line Tools 即可（`xcode-select --install`），不需要完整的 Xcode。

---

## 用法 / Usage

启动后菜单栏右上角会出现两行文本：

```
↓ <下行速率>   CPU <占用百分比>
↑ <上行速率>   MEM <占用百分比>
```

点击 → 「关于」/「退出 (⌘Q)」。

不需要任何配置。

---

## 设计取舍 / Design Notes

GlanceBar 是 [TrafficMonitor (Windows)](https://github.com/zhongyang219/TrafficMonitor) 在 macOS 平台的精神同类品，但**有意识地极简化**：

| 功能 | TrafficMonitor | GlanceBar v0.1 |
|---|---|---|
| CPU/内存/网速 | ✅ | ✅ |
| 颜色阈值高亮 | ✅ | ❌（计划中）|
| 累计流量统计 | ✅ | ❌（计划中）|
| 偏好设置窗口 | ✅ | ❌（v0.1 零配置）|
| 主题/皮肤 | ✅ | ❌ |
| 多网卡分别显示 | ✅ | ❌（v0.1 全部求和）|

**为什么这么少？** v0.1 想验证一个假设：*macOS 用户其实只想要"看一眼三个数字"，不要任何打扰*。如果验证成功，再按需添加。

---

## 技术细节 / How it works

| 数据 | API |
|---|---|
| CPU | `host_processor_info(PROCESSOR_CPU_LOAD_INFO)` 1 秒差分（user+system+nice tick / total） |
| 内存 | `host_statistics64(HOST_VM_INFO64)`，已用 = `(wired + active + compressed) × page_size` |
| 网络 | `sysctl(CTL_NET, PF_LINK, NETLINK_GENERIC, IFMIB_IFDATA, idx, IFDATA_GENERAL)` 拿 `ifmd_data.ifi_ibytes/ifi_obytes`（64-bit），遍历所有非 loopback 接口求和 |

**为什么不用 `getifaddrs`？** Apple DTS 的 Quinn "The Eskimo!" 多次说明：`if_data` 的字节字段是 32-bit，现代设备一两小时就溢出；macOS 11+ 在 utun 接口上 `ifi_ibytes` 还会**翻倍**（Apple 已知未修 bug）。`sysctl IFMIB_IFDATA` 是 64-bit 且不被 1KiB batching 影响，与 `nettop` 结果一致。

**渲染层**：用 `NSStatusItem` + `NSAttributedString.draw(at:)` 把两行手画到 NSImage 上，`isTemplate=true` 让图片随系统外观自动反色。SwiftUI `MenuBarExtra` 的 label 是单行高度，无法承载双行布局——所以用经典 AppKit 路线。

---

## 路线图 / Roadmap

- [x] **v0.1** — MVP（CPU / 内存 / 上下行网速 双行显示）
- [ ] v0.2 — 流量累计 / 颜色阈值（CPU > 80% 变红等）
- [ ] v0.3 — 偏好窗口（采样间隔 / 显示项 / 单位制）
- [ ] v0.4 — 多网卡分别显示
- [ ] v0.5 — 启动项托管（Login Items）
- [ ] 长期 — Developer ID 签名 + 公证（去掉首次右键打开提示）

详细见 [Backlog](#)（私有项目管理侧）。

---

## 贡献 / Contributing

欢迎 PR 与 Issue。请先开 Issue 讨论想法，避免重复造轮子。

代码风格：跟随仓库现有的 Swift 风格；新功能请配单元测试（`swift test`）。

---

## 许可证 / License

[MIT](LICENSE) © 2026 GlanceBar contributors
