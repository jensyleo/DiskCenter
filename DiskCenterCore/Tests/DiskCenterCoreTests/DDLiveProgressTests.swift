import Testing
@testable import DiskCenterCore

@Suite struct DDLiveProgressTests {
    @Test func parsesTheLiveLineMacOSEmits() {
        let live = DDService.parseProgressLine("  116178026496 bytes (116 GB, 108 GiB) transferred 2.000s, 58 GB/s")
        #expect(live?.bytesTransferred == 116_178_026_496)
        #expect(live?.secondsElapsed == 2)
        #expect(live?.bytesPerSecond == 58_089_013_248)
        let final = DDService.parseProgressLine("149715681280 bytes transferred in 2.505411 secs (59756934603 bytes/sec)")
        #expect(final?.bytesTransferred == 149_715_681_280)
        #expect(DDService.parseProgressLine("35695+0 records in") == nil)
    }
}
