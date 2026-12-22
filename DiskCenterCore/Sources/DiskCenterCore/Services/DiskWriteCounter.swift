// DiskCenter — a disk administration center for macOS.
// Copyright (C) 2026 Jensy Leonardo Martínez Cruz
//
// This program is free software under the GNU General Public License v3.0
// or later. It comes with ABSOLUTELY NO WARRANTY. See the LICENSE file.

import Foundation
import IOKit

/// Bytes the system has written to a whole disk since it was attached, from the
/// block storage driver's statistics. It is how progress is measured for tools
/// that report none of their own, such as `diskutil secureErase`.
public enum DiskWriteCounter {
    public static func bytesWritten(diskID: String) -> Int64? {
        let media = IOServiceGetMatchingService(kIOMainPortDefault, IOBSDNameMatching(kIOMainPortDefault, 0, diskID))
        guard media != 0 else { return nil }
        defer { IOObjectRelease(media) }
        let statistics = IORegistryEntrySearchCFProperty(
            media, kIOServicePlane, "Statistics" as CFString, nil,
            IOOptionBits(kIORegistryIterateParents | kIORegistryIterateRecursively)
        ) as? [String: Any]
        return (statistics?["Bytes (Write)"] as? NSNumber)?.int64Value
    }
}
