import Foundation
import Darwin

/// 网络采集器：基于 `sysctl(CTL_NET, PF_LINK, NETLINK_GENERIC, IFMIB_IFDATA, idx, IFDATA_GENERAL)`。
///
/// **不使用 `getifaddrs`**：
/// - `if_data.ifi_ibytes` 是 32-bit，现代设备一两小时就溢出。
/// - macOS 11+ 在 utun (VPN) 上 `ifi_ibytes` 会翻倍（已知 bug，rdar 未修）。
///
/// 改用 `sysctl IFMIB_IFDATA` 拿 `ifmd_data.ifi_ibytes/ifi_obytes`，是 64-bit 且不被 1KiB batching 影响。
///
/// MVP 策略：遍历所有非 loopback 接口求和。开 VPN 时数字会翻倍，进 backlog v0.2 优化。
public final class NetworkSampler: Sampler {

    public struct Snapshot: Equatable {
        /// 下行速率 (字节/秒)
        public let downBytesPerSec: Double
        /// 上行速率 (字节/秒)
        public let upBytesPerSec: Double
    }

    private struct Counters {
        let inBytes: UInt64
        let outBytes: UInt64
        let timestamp: TimeInterval
    }

    private var previous: Counters?

    public init() {}

    public func sample() -> Snapshot? {
        guard let current = readCounters() else { return nil }
        defer { previous = current }

        guard let prev = previous else { return nil }
        let dt = current.timestamp - prev.timestamp
        guard dt > 0 else { return nil }

        let inDelta = current.inBytes >= prev.inBytes ? current.inBytes - prev.inBytes : 0
        let outDelta = current.outBytes >= prev.outBytes ? current.outBytes - prev.outBytes : 0

        return Snapshot(
            downBytesPerSec: Double(inDelta) / dt,
            upBytesPerSec: Double(outDelta) / dt
        )
    }

    private func readCounters() -> Counters? {
        // 1. 拿接口数量上限 IFMIB_IFCOUNT
        var ifCount: Int32 = 0
        var size = MemoryLayout<Int32>.stride
        var nameCount: [Int32] = [CTL_NET, PF_LINK, NETLINK_GENERIC, IFMIB_SYSTEM, IFMIB_IFCOUNT]
        if sysctl(&nameCount, u_int(nameCount.count), &ifCount, &size, nil, 0) != 0 {
            return nil
        }
        guard ifCount > 0 else { return nil }

        // 2. 遍历每个接口，累加 64-bit 字节计数
        var totalIn: UInt64 = 0
        var totalOut: UInt64 = 0

        for idx in 1...ifCount {
            var data = ifmibdata()
            var dataSize = MemoryLayout<ifmibdata>.stride
            var name: [Int32] = [CTL_NET, PF_LINK, NETLINK_GENERIC, IFMIB_IFDATA, idx, IFDATA_GENERAL]

            if sysctl(&name, u_int(name.count), &data, &dataSize, nil, 0) != 0 {
                continue
            }

            // 跳过 loopback (lo0 等)
            if (data.ifmd_flags & UInt32(IFF_LOOPBACK)) != 0 { continue }
            // 跳过未启用接口
            if (data.ifmd_flags & UInt32(IFF_UP)) == 0 { continue }

            totalIn &+= data.ifmd_data.ifi_ibytes
            totalOut &+= data.ifmd_data.ifi_obytes
        }

        return Counters(
            inBytes: totalIn,
            outBytes: totalOut,
            timestamp: Date().timeIntervalSince1970
        )
    }
}
