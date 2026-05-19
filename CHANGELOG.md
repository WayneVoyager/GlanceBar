# Changelog

All notable changes to GlanceBar will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [0.1.0] - 2026-05-19

### Added — 首个 MVP 版本

- 菜单栏双行布局：上行 `↓ 下行速率   CPU 占用%`、下行 `↑ 上行速率   MEM 占用%`
- CPU 占用采集：基于 `host_processor_info(PROCESSOR_CPU_LOAD_INFO)` 1s 差分
- 内存占用采集：基于 `host_statistics64(HOST_VM_INFO64)`，已用 = `(wired + active + compressed) × page_size`
- 网络速率采集：基于 64-bit `sysctl(CTL_NET, PF_LINK, NETLINK_GENERIC, IFMIB_IFDATA, idx, IFDATA_GENERAL)`，遍历所有非 loopback 接口求和
- 文字位置稳定：等宽字体 + Formatter 固定宽度 + NSImage 宽度按最坏情况预算，数字变化不会推动布局
- 暗/亮模式自动反色（`isTemplate=true`）
- 「关于 / 退出 (⌘Q)」菜单
- 无 Dock 图标（`activationPolicy = .accessory`）

### Notes

- 最低系统：macOS 13.0 Ventura
- 二进制只发 arm64
- 未做代码签名/公证，首次安装需右键打开
- 实测稳态：CPU 0% / RSS ~52MB

### Known limitations

- 多网卡场景下 VPN (utun) 流量会与底层物理网卡同时计入，导致数字翻倍。计划在 v0.2 加默认网卡过滤
- 没有偏好窗口、没有颜色阈值、没有累计流量统计——见 README 路线图

[0.1.0]: https://github.com/WayneVoyager/GlanceBar/releases/tag/v0.1.0
