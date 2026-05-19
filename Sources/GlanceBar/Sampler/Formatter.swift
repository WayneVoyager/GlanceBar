import Foundation

/// 数字格式化工具——目标是文本宽度尽量稳定，避免菜单栏抖动。
public enum Formatter {

    // MARK: - 旧 API（保持向后兼容，测试还在用）

    /// 网速：1000 进制（人体感觉），保留 1 位小数。
    /// 例：120 -> "120 B"  1234 -> "1.2 K"  1234567 -> "1.2 M"
    public static func formatRate(bytesPerSec: Double) -> String {
        let v = max(0, bytesPerSec)
        if v < 1_000 {
            return String(format: "%.0f B", v)
        } else if v < 1_000_000 {
            return String(format: "%.1f K", v / 1_000)
        } else if v < 1_000_000_000 {
            return String(format: "%.1f M", v / 1_000_000)
        } else {
            return String(format: "%.1f G", v / 1_000_000_000)
        }
    }

    /// 内存：1024 进制，保留 1 位小数。
    /// 例：8000000000 -> "7.5G"
    public static func formatBytes1024(_ bytes: UInt64) -> String {
        let v = Double(bytes)
        if v < 1024 {
            return String(format: "%.0fB", v)
        } else if v < 1024 * 1024 {
            return String(format: "%.1fK", v / 1024)
        } else if v < 1024 * 1024 * 1024 {
            return String(format: "%.1fM", v / (1024 * 1024))
        } else {
            return String(format: "%.1fG", v / (1024 * 1024 * 1024))
        }
    }

    /// CPU 占用：整数百分比。
    public static func formatCPU(_ usage: Double) -> String {
        return String(format: "%.0f%%", usage * 100)
    }

    // MARK: - 固定宽度 API（菜单栏布局用）

    /// 网速固定 7 字符宽度，例：
    ///   `      0 B` / `   999 B` / `  1.2 K` / ` 12.3 K` / `999.9 K` / `  1.2 M` / `999.9 G`
    /// 末尾再加 1 字符是单位（B/K/M/G），加空格分隔；总宽 = 5(数字) + 1(空格) + 1(单位) = 7
    public static func formatRateFixed(bytesPerSec: Double) -> String {
        let v = max(0, bytesPerSec)
        let value: Double
        let unit: String
        if v < 1_000 {
            value = v
            unit = "B"
            return String(format: "%5.0f %@", value, unit)   // "   12 B"
        } else if v < 1_000_000 {
            value = v / 1_000
            unit = "K"
        } else if v < 1_000_000_000 {
            value = v / 1_000_000
            unit = "M"
        } else {
            value = v / 1_000_000_000
            unit = "G"
        }
        // 5 字符数字（含小数点和 1 位小数：" 12.3"、"123.4"），1 空格，1 单位
        return String(format: "%5.1f %@", value, unit)
    }

    /// CPU 百分比固定 4 字符，例：`  0%` / ` 23%` / `100%`
    public static func formatCPUFixed(_ usage: Double?) -> String {
        guard let u = usage else { return "  —%" }
        return String(format: "%3.0f%%", min(100, max(0, u * 100)))
    }

    /// 内存占用百分比固定 4 字符，例：`  0%` / ` 47%` / `100%`
    public static func formatMemFixed(_ snap: MemorySampler.Snapshot?) -> String {
        guard let m = snap, m.total > 0 else { return "  —%" }
        let pct = Double(m.used) / Double(m.total) * 100.0
        return String(format: "%3.0f%%", min(100, max(0, pct)))
    }
}
