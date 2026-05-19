import Testing
@testable import GlanceBar

// MARK: - Formatter

@Test func formatRateBoundaries() {
    #expect(Formatter.formatRate(bytesPerSec: 0) == "0 B")
    #expect(Formatter.formatRate(bytesPerSec: 999) == "999 B")
    #expect(Formatter.formatRate(bytesPerSec: 1_000) == "1.0 K")
    #expect(Formatter.formatRate(bytesPerSec: 1_500_000) == "1.5 M")
    #expect(Formatter.formatRate(bytesPerSec: 2_000_000_000) == "2.0 G")
}

@Test func formatBytes1024() {
    #expect(Formatter.formatBytes1024(0) == "0B")
    #expect(Formatter.formatBytes1024(1024) == "1.0K")
    #expect(Formatter.formatBytes1024(8 * 1024 * 1024 * 1024) == "8.0G")
}

@Test func formatCPU() {
    #expect(Formatter.formatCPU(0) == "0%")
    #expect(Formatter.formatCPU(0.235) == "24%")
    #expect(Formatter.formatCPU(1.0) == "100%")
}

// MARK: - CPUSampler

@Test func cpuSamplerFirstCallReturnsNil() {
    let sampler = CPUSampler()
    #expect(sampler.sample() == nil, "首次采集应返回 nil（无前值参考）")
}

@Test func cpuSamplerSecondCallReturnsValidUsage() throws {
    let sampler = CPUSampler()
    _ = sampler.sample() // 第一次 -> nil
    // 故意做点活让 tick 跳一下
    var dummy: Double = 0
    for i in 0..<200_000 { dummy += Double(i).squareRoot() }
    _ = dummy
    Thread.sleep(forTimeInterval: 0.05)
    let snapshot = try #require(sampler.sample())
    #expect(snapshot.usage >= 0)
    #expect(snapshot.usage <= 1)
}

// MARK: - MemorySampler

@Test func memorySamplerReturnsReasonableValues() throws {
    let sampler = MemorySampler()
    let snapshot = try #require(sampler.sample())
    #expect(snapshot.total > 0)
    #expect(snapshot.used > 0)
    #expect(snapshot.used <= snapshot.total)
}

// MARK: - NetworkSampler

@Test func networkSamplerFirstCallReturnsNil() {
    let sampler = NetworkSampler()
    #expect(sampler.sample() == nil)
}

@Test func networkSamplerSecondCallReturnsNonNegativeRate() throws {
    let sampler = NetworkSampler()
    _ = sampler.sample()
    Thread.sleep(forTimeInterval: 0.1)
    let snapshot = try #require(sampler.sample())
    #expect(snapshot.downBytesPerSec >= 0)
    #expect(snapshot.upBytesPerSec >= 0)
}

import Foundation
