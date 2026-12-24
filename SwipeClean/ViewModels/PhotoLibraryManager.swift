import Foundation
import Photos
import SwiftUI
import UIKit

@MainActor
final class PhotoLibraryManager: ObservableObject {
    // MARK: - Published State
    @Published var authorizationStatus: PHAuthorizationStatus = PHPhotoLibrary.authorizationStatus(for: .readWrite)
    @Published var isLoading: Bool = false

    @Published var allAssets: [PHAsset] = []
    @Published var availableMonths: [MonthEntry] = []
    @Published var userAlbums: [AlbumEntry] = []

    @Published var selectedCategory: PhotoCategory = .all {
        didSet {
            currentIndex = 0
            clampCurrentIndex()
        }
    }
    @Published var selectedScope: LibraryScope = .all {
        didSet {
            currentIndex = 0
            clampCurrentIndex()
        }
    }

    @Published var currentIndex: Int = 0
    @Published var trashQueueIDs: [String] = []
    @Published var undoStack: [UndoRecord] = []
    @Published var favoriteOverrides: [String: Bool] = [:]

    @Published var confirmedDeletedCount: Int = 0
    @Published var confirmedFreedBytes: Int64 = 0

    @Published var toastMessage: String?
    @Published var isBatchDeleting: Bool = false
    @Published var lastErrorMessage: String?

    // Cached exact asset byte sizes keyed by PHAsset.localIdentifier
    @Published private(set) var sizeCache: [String: Int64] = [:]

    let imageManager = PHCachingImageManager()
    private var toastTask: Task<Void, Never>?
    private var albumLookup: [String: Set<String>] = [:]
    private var inFlightSizeIDs: Set<String> = []

    // MARK: - Computed Views
    var filteredAssets: [PHAsset] {
        let trashSet = Set(trashQueueIDs)
        return allAssets.filter { asset in
            guard !trashSet.contains(asset.localIdentifier) else { return false }
            guard matchesScope(asset, scope: selectedScope) else { return false }
            return matchesCategory(asset, category: selectedCategory)
        }
    }

    var currentAsset: PHAsset? {
        let deck = filteredAssets
        guard !deck.isEmpty else { return nil }
        let safeIdx = min(max(0, currentIndex), deck.count - 1)
        return deck[safeIdx]
    }

    var nextAsset: PHAsset? {
        let deck = filteredAssets
        let nextIdx = currentIndex + 1
        guard nextIdx < deck.count else { return nil }
        return deck[nextIdx]
    }

    var trashAssets: [PHAsset] {
        let byID = Dictionary(uniqueKeysWithValues: allAssets.map { ($0.localIdentifier, $0) })
        return trashQueueIDs.compactMap { byID[$0] }
    }

    var queuedFreedBytes: Int64 {
        trashQueueIDs.reduce(0) { sum, id in
            sum + (sizeCache[id] ?? 0)
        }
    }

    var totalEstimatedFreedBytes: Int64 {
        queuedFreedBytes + confirmedFreedBytes
    }

    var canUndo: Bool {
        !undoStack.isEmpty
    }

    // MARK: - Authorization & Loading
    func checkAndLoadLibrary() {
        let status = PHPhotoLibrary.authorizationStatus(for: .readWrite)
        authorizationStatus = status
        if status == .authorized || status == .limited {
            loadAssets()
        }
    }

    func requestAuthorization() {
        PHPhotoLibrary.requestAuthorization(for: .readWrite) { [weak self] newStatus in
            Task { @MainActor in
                guard let self = self else { return }
                self.authorizationStatus = newStatus
                if newStatus == .authorized || newStatus == .limited {
                    self.loadAssets()
                }
            }
        }
    }

    func loadAssets() {
        isLoading = true
        Task.detached(priority: .userInitiated) {
            let fetchOptions = PHFetchOptions()
            fetchOptions.sortDescriptors = [NSSortDescriptor(key: "creationDate", ascending: false)]

            let result = PHAsset.fetchAssets(with: fetchOptions)
            var fetched: [PHAsset] = []
            fetched.reserveCapacity(result.count)

            var monthSet = Set<String>()
            var months: [MonthEntry] = []

            result.enumerateObjects { asset, _, _ in
                fetched.append(asset)
                if let ym = asset.yearMonthKey {
                    let entry = MonthEntry(year: ym.year, month: ym.month)
                    if monthSet.insert(entry.id).inserted {
                        months.append(entry)
                    }
                }
            }

            // Fetch user albums
            var albums: [AlbumEntry] = []
            var lookup: [String: Set<String>] = [:]
            let collections = PHAssetCollection.fetchAssetCollections(with: .album, subtype: .any, options: nil)
            collections.enumerateObjects { collection, _, _ in
                let title = collection.localizedTitle ?? "未命名相册"
                let assetsInAlbum = PHAsset.fetchAssets(in: collection, options: nil)
                guard assetsInAlbum.count > 0 else { return }
                var ids = Set<String>()
                assetsInAlbum.enumerateObjects { asset, _, _ in
                    ids.insert(asset.localIdentifier)
                }
                albums.append(AlbumEntry(id: collection.localIdentifier, title: title, assetIDs: ids))
                lookup[collection.localIdentifier] = ids
            }

            let fetchedAssets = fetched
            let fetchedMonths = months
            let fetchedAlbums = albums
            let fetchedLookup = lookup

            await MainActor.run {
                self.allAssets = fetchedAssets
                self.availableMonths = fetchedMonths
                self.userAlbums = fetchedAlbums
                self.albumLookup = fetchedLookup
                self.isLoading = false
                self.clampCurrentIndex()
                if let first = self.currentAsset {
                    self.ensureSizeCached(for: first)
                }
                if let second = self.nextAsset {
                    self.ensureSizeCached(for: second)
                }
            }
        }
    }

    // MARK: - Category / Scope Helpers
    func count(for category: PhotoCategory) -> Int {
        let trashSet = Set(trashQueueIDs)
        return allAssets.reduce(0) { count, asset in
            guard !trashSet.contains(asset.localIdentifier) else { return count }
            guard matchesScope(asset, scope: selectedScope) else { return count }
            return count + (matchesCategory(asset, category: category) ? 1 : 0)
        }
    }

    func isFavorited(_ asset: PHAsset) -> Bool {
        favoriteOverrides[asset.localIdentifier] ?? asset.isFavorite
    }

    private func matchesScope(_ asset: PHAsset, scope: LibraryScope) -> Bool {
        switch scope {
        case .all:
            return true
        case .month(let year, let month):
            guard let ym = asset.yearMonthKey else { return false }
            return ym.year == year && ym.month == month
        case .album(let id, _):
            return albumLookup[id]?.contains(asset.localIdentifier) ?? false
        }
    }

    private func matchesCategory(_ asset: PHAsset, category: PhotoCategory) -> Bool {
        switch category {
        case .all:
            return true
        case .screenshot:
            return asset.isScreenshotAsset
        case .video:
            return asset.mediaType == .video
        case .burst:
            return asset.isBurstAsset
        case .favorites:
            return isFavorited(asset)
        }
    }

    // MARK: - Asset File Size Caching
    func cachedFileSizeBytes(for asset: PHAsset) -> Int64 {
        sizeCache[asset.localIdentifier] ?? 0
    }

    func ensureSizeCached(for asset: PHAsset) {
        let id = asset.localIdentifier
        guard sizeCache[id] == nil, !inFlightSizeIDs.contains(id) else { return }
        inFlightSizeIDs.insert(id)
        Task.detached(priority: .utility) {
            let resources = PHAssetResource.assetResources(for: asset)
            var total: Int64 = 0
            if let primary = resources.first(where: { $0.type == .photo || $0.type == .video || $0.type == .fullSizePhoto || $0.type == .fullSizeVideo }) ?? resources.first {
                if let sizeNum = primary.value(forKey: "fileSize") as? Int64 {
                    total = sizeNum
                } else if let sizeNum = primary.value(forKey: "fileSize") as? NSNumber {
                    total = sizeNum.int64Value
                }
            }
            let finalTotal = total
            await MainActor.run {
                self.inFlightSizeIDs.remove(id)
                self.sizeCache[id] = finalTotal
            }
        }
    }

    // MARK: - Swipe & Button Actions
    func queueCurrentForTrash() {
        guard let asset = currentAsset else { return }
        ensureSizeCached(for: asset)
        let id = asset.localIdentifier
        if !trashQueueIDs.contains(id) {
            trashQueueIDs.append(id)
        }
        undoStack.append(.trash(assetID: id, previousIndex: currentIndex))
        hapticImpact(.medium)
        clampCurrentIndex()
        preloadUpcomingSizes()
    }

    func keepAndNext() {
        let deck = filteredAssets
        guard !deck.isEmpty else { return }
        guard currentIndex < deck.count - 1 else {
            showToast("已是当前分类最后一张，可点右上角清空待删")
            return
        }
        let asset = deck[currentIndex]
        undoStack.append(.keep(assetID: asset.localIdentifier, previousIndex: currentIndex))
        currentIndex += 1
        hapticImpact(.light)
        preloadUpcomingSizes()
    }

    func goToPrevious() {
        guard currentIndex > 0 else {
            showToast("已经是第一张照片啦")
            return
        }
        currentIndex -= 1
        hapticImpact(.light)
        preloadUpcomingSizes()
    }

    func jumpTo(index: Int) {
        let deck = filteredAssets
        guard index >= 0, index < deck.count else { return }
        currentIndex = index
        preloadUpcomingSizes()
    }

    func toggleFavoriteCurrent(advanceAfter: Bool) {
        let deck = filteredAssets
        guard !deck.isEmpty else { return }
        let safeIdx = min(currentIndex, deck.count - 1)
        let asset = deck[safeIdx]
        let oldValue = isFavorited(asset)
        let newValue = !oldValue

        favoriteOverrides[asset.localIdentifier] = newValue
        undoStack.append(.favorite(assetID: asset.localIdentifier, previousValue: oldValue, previousIndex: safeIdx))
        hapticImpact(.light)

        PHPhotoLibrary.shared().performChanges({
            let req = PHAssetChangeRequest(for: asset)
            req.isFavorite = newValue
        }) { [weak self] success, _ in
            if !success {
                Task { @MainActor in
                    self?.favoriteOverrides[asset.localIdentifier] = oldValue
                }
            }
        }

        showToast(newValue ? "已收藏并保留" : "已取消收藏")

        if advanceAfter && currentIndex < filteredAssets.count - 1 {
            currentIndex += 1
            preloadUpcomingSizes()
        } else {
            clampCurrentIndex()
        }
    }

    func undoLastAction() {
        guard let record = undoStack.popLast() else { return }
        hapticImpact(.soft)

        switch record {
        case .trash(let assetID, let prevIndex):
            trashQueueIDs.removeAll { $0 == assetID }
            if let idx = filteredAssets.firstIndex(where: { $0.localIdentifier == assetID }) {
                currentIndex = idx
            } else {
                currentIndex = max(0, min(prevIndex, max(0, filteredAssets.count - 1)))
            }
            showToast("已撤回：恢复到浏览列表")

        case .keep(_, let prevIndex):
            currentIndex = max(0, min(prevIndex, max(0, filteredAssets.count - 1)))
            showToast("已返回上一张照片")

        case .favorite(let assetID, let prevValue, let prevIndex):
            favoriteOverrides[assetID] = prevValue
            if let asset = allAssets.first(where: { $0.localIdentifier == assetID }) {
                PHPhotoLibrary.shared().performChanges({
                    let req = PHAssetChangeRequest(for: asset)
                    req.isFavorite = prevValue
                }, completionHandler: nil)
            }
            currentIndex = max(0, min(prevIndex, max(0, filteredAssets.count - 1)))
            showToast("已撤销收藏状态")
        }
    }

    // MARK: - Trash Queue Management & Single Batch System Delete
    func restoreFromTrash(assetID: String) {
        trashQueueIDs.removeAll { $0 == assetID }
        hapticImpact(.light)
        showToast("已移出待删清单")
        clampCurrentIndex()
    }

    func restoreAllTrash() {
        let count = trashQueueIDs.count
        trashQueueIDs.removeAll()
        hapticImpact(.light)
        showToast("已恢复全部 \(count) 项")
        clampCurrentIndex()
    }

    /// Invokes iOS PhotoKit once for the entire queued batch, triggering only ONE system confirmation alert.
    func commitBatchDelete(completion: @escaping (Bool) -> Void) {
        let targets = trashAssets
        guard !targets.isEmpty, !isBatchDeleting else {
            completion(false)
            return
        }

        isBatchDeleting = true
        let targetIDs = Set(targets.map(\.localIdentifier))
        let batchCount = targets.count
        let batchBytes = targets.reduce(Int64(0)) { $0 + (sizeCache[$1.localIdentifier] ?? 0) }

        PHPhotoLibrary.shared().performChanges({
            PHAssetChangeRequest.deleteAssets(targets as NSArray)
        }) { [weak self] success, error in
            Task { @MainActor in
                guard let self = self else { return }
                self.isBatchDeleting = false

                if success {
                    self.confirmedDeletedCount += batchCount
                    self.confirmedFreedBytes += batchBytes
                    self.trashQueueIDs.removeAll { targetIDs.contains($0) }
                    self.allAssets.removeAll { targetIDs.contains($0.localIdentifier) }
                    self.undoStack.removeAll { record in
                        switch record {
                        case .trash(let id, _), .keep(let id, _), .favorite(let id, _, _):
                            return targetIDs.contains(id)
                        }
                    }
                    self.clampCurrentIndex()
                    self.hapticNotification(.success)
                    self.showToast("已批量移入「最近删除」\(batchCount) 项，释放 \(ByteFormatter.string(fromBytes: batchBytes))")
                    completion(true)
                } else {
                    if let error = error {
                        // User tapping "Don't Allow" in the iOS dialog is not an app failure
                        self.lastErrorMessage = error.localizedDescription
                    }
                    self.showToast("已取消批量删除，待删清单已保留")
                    completion(false)
                }
            }
        }
    }

    // MARK: - Helpers
    func resetFilters() {
        selectedCategory = .all
        selectedScope = .all
        currentIndex = 0
    }

    private func clampCurrentIndex() {
        let count = filteredAssets.count
        if count == 0 {
            currentIndex = 0
        } else if currentIndex >= count {
            currentIndex = count - 1
        }
    }

    private func preloadUpcomingSizes() {
        let deck = filteredAssets
        let upper = min(deck.count, currentIndex + 4)
        for i in currentIndex..<upper {
            ensureSizeCached(for: deck[i])
        }
    }

    func showToast(_ message: String) {
        toastTask?.cancel()
        withAnimation(.easeInOut(duration: 0.2)) {
            toastMessage = message
        }
        toastTask = Task { [weak self] in
            try? await Task.sleep(nanoseconds: 2_100_000_000)
            guard !Task.isCancelled else { return }
            await MainActor.run {
                withAnimation(.easeInOut(duration: 0.2)) {
                    self?.toastMessage = nil
                }
            }
        }
    }

    private func hapticImpact(_ style: UIImpactFeedbackGenerator.FeedbackStyle) {
        let generator = UIImpactFeedbackGenerator(style: style)
        generator.impactOccurred()
    }

    private func hapticNotification(_ type: UINotificationFeedbackGenerator.FeedbackType) {
        let generator = UINotificationFeedbackGenerator()
        generator.notificationOccurred(type)
    }
}
