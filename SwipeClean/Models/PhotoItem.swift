import Foundation
import Photos

enum PhotoCategory: String, CaseIterable, Identifiable {
    case all
    case screenshot
    case video
    case burst
    case favorites

    var id: String { rawValue }

    var title: String {
        switch self {
        case .all: return "全部"
        case .screenshot: return "屏幕截图"
        case .video: return "大体积视频"
        case .burst: return "连拍照片"
        case .favorites: return "已收藏"
        }
    }
}

enum LibraryScope: Hashable, Identifiable {
    case all
    case month(year: Int, month: Int)
    case album(id: String, title: String)

    var id: String {
        switch self {
        case .all:
            return "scope-all"
        case .month(let year, let month):
            return String(format: "month-%04d-%02d", year, month)
        case .album(let id, _):
            return "album-\(id)"
        }
    }

    var displayTitle: String {
        switch self {
        case .all:
            return "全部相册"
        case .month(let year, let month):
            return "\(year)年\(month)月"
        case .album(_, let title):
            return "相册：\(title)"
        }
    }
}

enum UndoRecord {
    case trash(assetID: String, previousIndex: Int)
    case keep(assetID: String, previousIndex: Int)
    case favorite(assetID: String, previousValue: Bool, previousIndex: Int)
}

struct AlbumEntry: Identifiable, Hashable {
    let id: String
    let title: String
    let assetIDs: Set<String>
}

struct MonthEntry: Identifiable, Hashable {
    let year: Int
    let month: Int

    var id: String {
        String(format: "%04d-%02d", year, month)
    }
}

enum ByteFormatter {
    static func string(fromBytes bytes: Int64) -> String {
        guard bytes > 0 else { return "0 MB" }
        let mb = Double(bytes) / (1024.0 * 1024.0)
        if mb >= 1024.0 {
            return String(format: "%.2f GB", mb / 1024.0)
        } else if mb >= 100.0 {
            return String(format: "%.0f MB", mb)
        } else if mb >= 0.1 {
            return String(format: "%.1f MB", mb)
        } else {
            let kb = max(1, bytes / 1024)
            return "\(kb) KB"
        }
    }
}

extension PHAsset {
    var isScreenshotAsset: Bool {
        mediaSubtypes.contains(.photoScreenshot)
    }

    var isBurstAsset: Bool {
        representsBurst || burstIdentifier != nil
    }

    var formattedDuration: String? {
        guard mediaType == .video else { return nil }
        let totalSeconds = Int(duration.rounded())
        let minutes = totalSeconds / 60
        let seconds = totalSeconds % 60
        return String(format: "%d:%02d", minutes, seconds)
    }

    var shortDateString: String {
        guard let date = creationDate else { return "未知日期" }
        return DateFormatters.zhDate.string(from: date)
    }

    var yearMonthKey: (year: Int, month: Int)? {
        guard let date = creationDate else { return nil }
        let comps = Calendar.current.dateComponents([.year, .month], from: date)
        guard let y = comps.year, let m = comps.month else { return nil }
        return (y, m)
    }

    var badgeText: String {
        if mediaType == .video {
            if let dur = formattedDuration {
                return "视频 \(dur)"
            }
            return "视频"
        }
        if isScreenshotAsset { return "截图" }
        if isBurstAsset { return "连拍" }
        return "照片"
    }

    var resolutionLabel: String {
        "\(pixelWidth)×\(pixelHeight)"
    }
}

private enum DateFormatters {
    static let zhDate: DateFormatter = {
        let df = DateFormatter()
        df.locale = Locale(identifier: "zh_CN")
        df.dateFormat = "yyyy年M月d日 HH:mm"
        return df
    }()
}
