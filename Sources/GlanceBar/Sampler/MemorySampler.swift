import Foundation
import Darwin

/// 内存采集器：基于 `host_statistics64(HOST_VM_INFO64)`。
///
/// "已用" = (wired + active + compressed) * page_size。
/// 这与活动监视器"内存压力"页签下的"已用内存"近似（不计 inactive，可被回收）。
public final class MemorySampler: Sampler {

    public struct Snapshot: Equatable {
        /// 已用字节
        public let used: UInt64
        /// 总字节
        public let total: UInt64
    }

    private let totalBytes: UInt64
    private let pageSize: UInt64

    public init() {
        self.totalBytes = ProcessInfo.processInfo.physicalMemory
        var pageSize: vm_size_t = 0
        host_page_size(mach_host_self(), &pageSize)
        self.pageSize = UInt64(pageSize)
    }

    public func sample() -> Snapshot? {
        var stats = vm_statistics64_data_t()
        var count = mach_msg_type_number_t(MemoryLayout<vm_statistics64_data_t>.stride / MemoryLayout<integer_t>.stride)

        let result = withUnsafeMutablePointer(to: &stats) { ptr -> kern_return_t in
            ptr.withMemoryRebound(to: integer_t.self, capacity: Int(count)) { intPtr in
                host_statistics64(mach_host_self(), HOST_VM_INFO64, intPtr, &count)
            }
        }

        guard result == KERN_SUCCESS else { return nil }

        let wired = UInt64(stats.wire_count)
        let active = UInt64(stats.active_count)
        let compressed = UInt64(stats.compressor_page_count)

        let used = (wired + active + compressed) * pageSize
        return Snapshot(used: used, total: totalBytes)
    }
}
