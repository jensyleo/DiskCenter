import Foundation
import Testing
@testable import DiskCenterCore

@Suite struct DiskReportTests {
    private let disk = Disk(id: "disk4", model: "<Evil&Disk>", size: 1_000_000_000,
                            partitions: [Partition(id: "disk4s1", volumeName: "MYUSB", fileSystem: "FAT32")])

    @Test func escapesAndIsIntact() {
        let html = DiskReport.html(disk: disk, smart: SMARTInfo(status: .verified))
        #expect(html.contains("&lt;Evil&amp;Disk&gt;"))
        #expect(!html.contains("<Evil"))
        #expect(html.contains("Verified"))
        #expect(DiskReport.isIntact(html))
    }

    @Test func detectsTampering() {
        let html = DiskReport.html(disk: disk, smart: nil)
        #expect(!DiskReport.isIntact(html.replacingOccurrences(of: "MYUSB", with: "OTHER")))
    }
}
