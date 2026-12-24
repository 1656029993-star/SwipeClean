import Photos
import SwiftUI

struct ContentView: View {
    @EnvironmentObject private var library: PhotoLibraryManager
    @AppStorage("swipeclean_onboarding_seen_v1") private var hasSeenOnboarding: Bool = false

    @State private var showTrashSheet: Bool = false
    @State private var showOnboarding: Bool = false
    @State private var activeDragOffset: CGSize = .zero

    private var isDraggingUp: Bool {
        abs(activeDragOffset.height) > abs(activeDragOffset.width) && activeDragOffset.height < -24
    }

    private var isAuthorized: Bool {
        library.authorizationStatus == .authorized || library.authorizationStatus == .limited
    }

    var body: some View {
        ZStack {
            Group {
                if isAuthorized {
                    mainCleanerView
                } else {
                    PermissionPromptView(status: library.authorizationStatus) {
                        library.requestAuthorization()
                    }
                }
            }

            if showOnboarding && isAuthorized {
                OnboardingOverlayView {
                    withAnimation(.easeOut(duration: 0.22)) {
                        showOnboarding = false
                        hasSeenOnboarding = true
                    }
                }
                .transition(.opacity)
                .zIndex(50)
            }
        }
        .onAppear {
            library.checkAndLoadLibrary()
            if isAuthorized && !hasSeenOnboarding {
                showOnboarding = true
            }
        }
        .onChange(of: library.authorizationStatus) { _ in
            if isAuthorized && !hasSeenOnboarding {
                showOnboarding = true
            }
        }
        .sheet(isPresented: $showTrashSheet) {
            TrashSheetView()
                .environmentObject(library)
        }
    }

    // MARK: - Main Cleaner Interface
    private var mainCleanerView: some View {
        VStack(spacing: 0) {
            headerSection

            Divider()

            stageSection
                .frame(maxWidth: .infinity, maxHeight: .infinity)

            Divider()

            bottomActionBar
        }
        .background(Color(uiColor: .systemBackground))
        .overlay(alignment: .bottom) {
            if let toast = library.toastMessage {
                Text(toast)
                    .font(.caption.bold())
                    .foregroundColor(.white)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 9)
                    .background(Color.black.opacity(0.84))
                    .clipShape(Capsule())
                    .shadow(radius: 8)
                    .padding(.bottom, 92)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
    }

    // MARK: - Top Header, Filters & Live Savings Bar
    private var headerSection: some View {
        VStack(spacing: 10) {
            // Row 1: Title + Month/Album Scope Picker + Help (?) + Trash Pill
            HStack(spacing: 8) {
                Text("轻扫相册")
                    .font(.headline.bold())

                Menu {
                    Button {
                        library.selectedScope = .all
                    } label: {
                        Label("全部相册", systemImage: library.selectedScope == .all ? "checkmark" : "photo.on.rectangle")
                    }

                    if !library.availableMonths.isEmpty {
                        Section("按月份筛选") {
                            ForEach(Array(library.availableMonths.prefix(18))) { ym in
                                let scope = LibraryScope.month(year: ym.year, month: ym.month)
                                Button {
                                    library.selectedScope = scope
                                } label: {
                                    Text(scope.displayTitle)
                                }
                            }
                        }
                    }

                    if !library.userAlbums.isEmpty {
                        Section("按相册筛选") {
                            ForEach(library.userAlbums) { album in
                                let scope = LibraryScope.album(id: album.id, title: album.title)
                                Button {
                                    library.selectedScope = scope
                                } label: {
                                    Text(album.title)
                                }
                            }
                        }
                    }
                } label: {
                    HStack(spacing: 4) {
                        Text(library.selectedScope.displayTitle)
                            .font(.caption.weight(.medium))
                            .lineLimit(1)
                        Image(systemName: "chevron.down")
                            .font(.caption2.bold())
                    }
                    .foregroundColor(.primary)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(Color(uiColor: .secondarySystemBackground))
                    .clipShape(Capsule())
                }

                Spacer()

                Button {
                    withAnimation(.easeInOut(duration: 0.2)) {
                        showOnboarding = true
                    }
                } label: {
                    Image(systemName: "questionmark")
                        .font(.caption.bold())
                        .foregroundColor(.secondary)
                        .frame(width: 28, height: 28)
                        .background(Color(uiColor: .secondarySystemBackground))
                        .clipShape(Circle())
                }
                .accessibilityLabel("查看手势引导")

                Button {
                    showTrashSheet = true
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: "trash")
                            .font(.caption.bold())
                        if library.trashQueueIDs.isEmpty {
                            Text("待删 0")
                                .font(.caption.bold().monospacedDigit())
                        } else {
                            Text("待删 \(library.trashQueueIDs.count) · \(ByteFormatter.string(fromBytes: library.queuedFreedBytes))")
                                .font(.caption.bold().monospacedDigit())
                                .lineLimit(1)
                        }
                    }
                    .foregroundColor(library.trashQueueIDs.isEmpty ? .secondary : .red)
                    .padding(.horizontal, 11)
                    .padding(.vertical, 6)
                    .background(library.trashQueueIDs.isEmpty ? Color(uiColor: .secondarySystemBackground) : Color.red.opacity(0.14))
                    .overlay(
                        Capsule()
                            .stroke(library.trashQueueIDs.isEmpty ? Color.clear : Color.red.opacity(0.35), lineWidth: 1)
                    )
                    .clipShape(Capsule())
                }
            }

            // Row 2: Category Chips
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 7) {
                    ForEach(PhotoCategory.allCases) { category in
                        let isSelected = library.selectedCategory == category
                        let count = library.count(for: category)
                        Button {
                            library.selectedCategory = category
                        } label: {
                            Text("\(category.title) \(count)")
                                .font(.caption.weight(isSelected ? .bold : .medium))
                                .foregroundColor(isSelected ? .white : .secondary)
                                .padding(.horizontal, 11)
                                .padding(.vertical, 6)
                                .background(isSelected ? Color.accentColor : Color(uiColor: .secondarySystemBackground))
                                .clipShape(Capsule())
                        }
                        .buttonStyle(.plain)
                    }
                }
            }

            // Row 3: Live Progress & Estimated Space Freed
            VStack(spacing: 5) {
                let deckCount = library.filteredAssets.count
                HStack {
                    if deckCount > 0 {
                        Text("第 \(library.currentIndex + 1) / \(deckCount) 张")
                            .font(.caption.monospacedDigit())
                            .foregroundColor(.secondary)
                    } else {
                        Text("0 / 0")
                            .font(.caption.monospacedDigit())
                            .foregroundColor(.secondary)
                    }

                    Spacer()

                    HStack(spacing: 4) {
                        Text("预计释放")
                            .foregroundColor(.secondary)
                        Text(ByteFormatter.string(fromBytes: library.totalEstimatedFreedBytes))
                            .fontWeight(.semibold)
                            .foregroundColor(.primary)
                        if library.confirmedDeletedCount > 0 {
                            Text("（已清 \(library.confirmedDeletedCount) 项）")
                                .foregroundColor(.green)
                        }
                    }
                    .font(.caption.monospacedDigit())
                }

                GeometryReader { geo in
                    let progress: CGFloat = deckCount > 0
                        ? CGFloat(library.currentIndex + 1) / CGFloat(deckCount)
                        : 1.0
                    ZStack(alignment: .leading) {
                        Capsule()
                            .fill(Color(uiColor: .secondarySystemBackground))
                        Capsule()
                            .fill(Color.accentColor)
                            .frame(width: max(8, geo.size.width * min(1.0, progress)))
                            .animation(.easeOut(duration: 0.25), value: progress)
                    }
                }
                .frame(height: 4)
            }
        }
        .padding(.horizontal, 16)
        .padding(.top, 10)
        .padding(.bottom, 10)
    }

    // MARK: - Main Card Swipe Stage
    private var stageSection: some View {
        VStack(spacing: 10) {
            if library.isLoading {
                Spacer()
                ProgressView("正在读取系统相册…")
                    .font(.subheadline)
                Spacer()
            } else if let current = library.currentAsset {
                // Top swipe-up drop zone hint
                HStack(spacing: 5) {
                    Image(systemName: "arrow.up")
                        .font(.caption.bold())
                    Text(isDraggingUp ? "松手加入待删清单" : "上滑移入待删")
                        .font(.caption.weight(.semibold))
                }
                .foregroundColor(isDraggingUp ? .white : .secondary)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(isDraggingUp ? Color.red : Color(uiColor: .secondarySystemBackground))
                .clipShape(Capsule())
                .scaleEffect(isDraggingUp ? 1.06 : 1.0)
                .animation(.easeOut(duration: 0.16), value: isDraggingUp)
                .padding(.top, 8)

                // Card Stack
                ZStack {
                    if let next = library.nextAsset {
                        let dist = min(1.0, Double(hypot(activeDragOffset.width, activeDragOffset.height)) / 140.0)
                        AssetImageView(
                            asset: next,
                            targetSize: CGSize(width: 720, height: 960),
                            contentMode: .aspectFit,
                            backgroundColor: Color(white: 0.08)
                        )
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                        .scaleEffect(CGFloat(0.94 + dist * 0.05))
                        .offset(y: CGFloat(10 - dist * 8))
                        .opacity(0.52 + dist * 0.38)
                        .allowsHitTesting(false)
                    }

                    let bytes = library.cachedFileSizeBytes(for: current)
                    let sizeLabel = bytes > 0 ? ByteFormatter.string(fromBytes: bytes) : ""

                    PhotoSwipeCardView(
                        asset: current,
                        fileSizeText: sizeLabel,
                        isFavorited: library.isFavorited(current),
                        canGoPrevious: library.currentIndex > 0,
                        onDragProgress: { offset in
                            activeDragOffset = offset
                        },
                        onSwipeUpTrash: {
                            library.queueCurrentForTrash()
                        },
                        onSwipeLeftKeep: {
                            library.keepAndNext()
                        },
                        onSwipeRightPrev: {
                            library.goToPrevious()
                        },
                        onSwipeDownFavorite: {
                            library.toggleFavoriteCurrent(advanceAfter: true)
                        }
                    )
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .onAppear {
                        library.ensureSizeCached(for: current)
                    }
                    .onChange(of: current.localIdentifier) { _ in
                        library.ensureSizeCached(for: current)
                    }
                }
                .padding(.horizontal, 16)
                .frame(maxWidth: .infinity, maxHeight: .infinity)

                // Bottom Filmstrip Scrubber
                FilmstripView(
                    assets: library.filteredAssets,
                    currentIndex: library.currentIndex,
                    isFavorited: { library.isFavorited($0) },
                    onSelect: { idx in
                        library.jumpTo(index: idx)
                    }
                )
                .padding(.bottom, 6)
            } else {
                emptyStageView
            }
        }
    }

    private var emptyStageView: some View {
        VStack(spacing: 14) {
            Spacer()
            ZStack {
                Circle()
                    .fill(Color.green.opacity(0.14))
                    .frame(width: 64, height: 64)
                Image(systemName: "checkmark")
                    .font(.title.bold())
                    .foregroundColor(.green)
            }

            Text(library.selectedCategory == .all && library.selectedScope == .all
                 ? "相册已全部整理完毕！"
                 : "当前筛选分类已全部审阅")
                .font(.headline)

            Text("你可以打开右上角待删清单一次性批量删除，或切换其他月份/分类继续整理。")
                .font(.caption)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 36)

            HStack(spacing: 10) {
                if !library.trashQueueIDs.isEmpty {
                    Button {
                        showTrashSheet = true
                    } label: {
                        Text("去清空待删（\(library.trashQueueIDs.count)）")
                            .font(.caption.bold())
                            .foregroundColor(.white)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 10)
                            .background(Color.red)
                            .clipShape(Capsule())
                    }
                }

                if library.selectedCategory != .all || library.selectedScope != .all {
                    Button {
                        library.resetFilters()
                    } label: {
                        Text("查看全部照片")
                            .font(.caption.bold())
                            .foregroundColor(.primary)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 10)
                            .background(Color(uiColor: .secondarySystemBackground))
                            .clipShape(Capsule())
                    }
                }
            }
            Spacer()
        }
    }

    // MARK: - Bottom 4-Button Tactile Control Bar
    private var bottomActionBar: some View {
        HStack(spacing: 10) {
            actionButton(
                title: "撤销",
                icon: "arrow.uturn.backward",
                tint: .primary,
                bg: Color(uiColor: .secondarySystemBackground),
                disabled: !library.canUndo
            ) {
                library.undoLastAction()
            }

            let isFav = library.currentAsset.map { library.isFavorited($0) } ?? false
            actionButton(
                title: "收藏",
                icon: isFav ? "heart.fill" : "heart",
                tint: .orange,
                bg: Color(uiColor: .secondarySystemBackground),
                disabled: library.currentAsset == nil
            ) {
                library.toggleFavoriteCurrent(advanceAfter: false)
            }

            actionButton(
                title: "待删",
                icon: "arrow.up",
                tint: .red,
                bg: Color.red.opacity(0.12),
                disabled: library.currentAsset == nil
            ) {
                library.queueCurrentForTrash()
            }

            actionButton(
                title: "保留",
                icon: "checkmark",
                tint: .green,
                bg: Color.green.opacity(0.12),
                disabled: library.currentAsset == nil
            ) {
                library.keepAndNext()
            }
        }
        .padding(.horizontal, 16)
        .padding(.top, 10)
        .padding(.bottom, 12)
    }

    private func actionButton(
        title: String,
        icon: String,
        tint: Color,
        bg: Color,
        disabled: Bool,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            VStack(spacing: 4) {
                Image(systemName: icon)
                    .font(.body.weight(.semibold))
                    .foregroundColor(tint)
                Text(title)
                    .font(.caption.weight(.medium))
                    .foregroundColor(.primary)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 10)
            .background(bg)
            .cornerRadius(14)
        }
        .disabled(disabled)
        .opacity(disabled ? 0.4 : 1.0)
        .buttonStyle(.plain)
    }
}
