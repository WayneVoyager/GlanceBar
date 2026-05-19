import Foundation

/// 数据采集与文本生成。
///
/// 关键约束：每行的输出字符串长度**完全固定**，从而保证
/// 1. 左列网速的 ↑↓ 在两行间垂直对齐
/// 2. 右列 CPU / MEM 这六个字母的位置不会随数值变动而水平漂移
///
/// 字段宽度（等宽字体下视觉一致）：
///   左列  "↓ <rate>"  → 总 9 字符（含 ↑↓ 和后面分隔空格）
///         例：`↓ 999 B  ` `↓ 1.2 M  ` `↓ 999.9G `（数值右对齐）
///   分隔  "  "       → 2 空格
///   右列  "CPU <p>"   → 总 8 字符（CPU + 空格 + 4 字符百分比，如 "  0%" / "100%"）
///   右列  "MEM <m>"   → 总 9 字符（MEM + 空格 + 5 字符值，如 "8.1 G" / "16.0G"）
@MainActor
public final class StatsViewModel {

    public var onUpdate: ((_ line1: String, _ line2: String) -> Void)?

    private let cpu = CPUSampler()
    private let mem = MemorySampler()
    private let net = NetworkSampler()

    private var timer: Timer?

    public init() {
        start()
    }

    public func start() {
        tick()
        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
            Task { @MainActor in self?.tick() }
        }
    }

    public func stop() {
        timer?.invalidate()
        timer = nil
    }

    private func tick() {
        let cpuSnap = cpu.sample()
        let memSnap = mem.sample()
        let netSnap = net.sample()

        let down = netSnap?.downBytesPerSec ?? 0
        let up = netSnap?.upBytesPerSec ?? 0

        let downStr = "↓ " + Formatter.formatRateFixed(bytesPerSec: down)
        let upStr   = "↑ " + Formatter.formatRateFixed(bytesPerSec: up)

        let cpuStr  = "CPU " + Formatter.formatCPUFixed(cpuSnap?.usage)
        let memStr  = "MEM " + Formatter.formatMemFixed(memSnap)

        // 两列之间固定 2 个空格分隔，整体 line 总宽永远一致
        let line1 = downStr + "  " + cpuStr
        let line2 = upStr   + "  " + memStr

        onUpdate?(line1, line2)
    }
}
