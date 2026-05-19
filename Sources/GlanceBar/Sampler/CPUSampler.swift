import Foundation
import Darwin

/// 通用 Sampler 协议——首次返回 `nil`（无前值参考），之后返回稳定值。
public protocol Sampler {
    associatedtype Snapshot
    func sample() -> Snapshot?
}

/// CPU 采集器：基于 `host_processor_info(PROCESSOR_CPU_LOAD_INFO)` 的 1s 差分。
///
/// 输出：所有逻辑核 user/system/nice/idle tick 求和后的 **总占用率**（0...1）。
/// 这与活动监视器"%CPU 使用率 / 100" 在多核机器上含义一致（被多核归一化）。
public final class CPUSampler: Sampler {

    public struct Snapshot: Equatable {
        /// 0.0 ~ 1.0
        public let usage: Double
    }

    private struct Ticks {
        var user: UInt32 = 0
        var system: UInt32 = 0
        var idle: UInt32 = 0
        var nice: UInt32 = 0

        var total: UInt64 {
            UInt64(user) &+ UInt64(system) &+ UInt64(idle) &+ UInt64(nice)
        }

        var nonIdle: UInt64 {
            UInt64(user) &+ UInt64(system) &+ UInt64(nice)
        }
    }

    private var previous: Ticks?

    public init() {}

    public func sample() -> Snapshot? {
        guard let current = readTicks() else { return nil }
        defer { previous = current }

        guard let prev = previous else { return nil }

        // tick 是单调递增的 32-bit；用 &- 处理可能的溢出
        let totalNow = current.total
        let totalPrev = prev.total
        let nonIdleNow = current.nonIdle
        let nonIdlePrev = prev.nonIdle

        let totalDelta = totalNow >= totalPrev ? totalNow - totalPrev : 0
        let nonIdleDelta = nonIdleNow >= nonIdlePrev ? nonIdleNow - nonIdlePrev : 0

        guard totalDelta > 0 else { return Snapshot(usage: 0) }

        let usage = Double(nonIdleDelta) / Double(totalDelta)
        return Snapshot(usage: max(0, min(1, usage)))
    }

    /// 读取所有逻辑核的 tick 之和。
    private func readTicks() -> Ticks? {
        var cpuCount: natural_t = 0
        var cpuInfo: processor_info_array_t?
        var cpuInfoCount: mach_msg_type_number_t = 0

        let result = host_processor_info(
            mach_host_self(),
            PROCESSOR_CPU_LOAD_INFO,
            &cpuCount,
            &cpuInfo,
            &cpuInfoCount
        )

        guard result == KERN_SUCCESS, let info = cpuInfo else {
            return nil
        }

        defer {
            // 必须释放 vm 内存
            let size = vm_size_t(MemoryLayout<integer_t>.stride * Int(cpuInfoCount))
            vm_deallocate(mach_task_self_, vm_address_t(bitPattern: info), size)
        }

        var aggregate = Ticks()
        for i in 0..<Int(cpuCount) {
            let base = i * Int(CPU_STATE_MAX)
            aggregate.user   &+= UInt32(bitPattern: info[base + Int(CPU_STATE_USER)])
            aggregate.system &+= UInt32(bitPattern: info[base + Int(CPU_STATE_SYSTEM)])
            aggregate.idle   &+= UInt32(bitPattern: info[base + Int(CPU_STATE_IDLE)])
            aggregate.nice   &+= UInt32(bitPattern: info[base + Int(CPU_STATE_NICE)])
        }
        return aggregate
    }
}
