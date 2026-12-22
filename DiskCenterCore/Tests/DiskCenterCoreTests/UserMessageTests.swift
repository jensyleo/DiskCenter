import Testing
@testable import DiskCenterCore

@Suite struct UserMessageTests {
    @Test func explainsCommonToolFailures() {
        let denied = UserMessage.describe(DiskServiceError.diskutilFailed("dd: /dev/rdisk4: Permission denied\nstats"))
        #expect(denied.contains("Run as Administrator"))
        #expect(!denied.contains("stats"))
        #expect(!denied.contains("diskutilFailed"))
        #expect(UserMessage.describe(DiskServiceError.diskutilFailed("boom")) == "boom")
        #expect(UserMessage.describe(ValidationError.isSystemDisk("disk1")).contains("disk1"))
    }

    @Test func containerSelectedDirectlyListsItsVolumes() {
        let plist: [String: Any] = ["AllDisksAndPartitions": [[
            "DeviceIdentifier": "disk3",
            "APFSVolumes": [["DeviceIdentifier": "disk3s5", "VolumeName": "Data"]],
        ]]]
        #expect(DiskService.volumes(for: "disk3", in: plist).map(\.volumeName) == ["Data"])
    }
}
