import Photos
import SwiftUI

struct TrashSheetView: View {
    @EnvironmentObject private var library: PhotoLibraryManager
    @Environment(\.dismiss) private var dismiss

    private let columns = [
        GridItem(.flexible(), spacing: 8),
        GridItem(.flexible(), spacing: 8),
        GridItem(.flexible(), spacing: 8)
    ]

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                if library.trashAssets.isEmpty {
                    VStack(spacing: 12) {
                        Spacer()
                        Image(systemName: "trash.slash")
                            .font(.system(size: 40))
                            .foregroundColor(.secondary)
                        Text("待删清单是空的")
                            .font(.headline)
                        Text("在主界面把不要的照片向上滑动，就会先暂存到这里。")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 36)
                        Spacer()
                    }
                } else {
                    ScrollView {
                        LazyVGrid(columns: columns, spacing: 8) {
                            ForEach(library.trashAssets, id: \.localIdentifier) { asset in
                                ZStack(alignment: .topTrailing) {
                                    Color.clear
                                        .aspectRatio(1, contentMode: .fit)
                                        .overlay(
                                            AssetImageView(
                                                asset: asset,
                                                targetSize: CGSize(width: 180, height: 180),
                                                contentMode: .aspectFill
                                            )
                                        )
                                        .clipped()
                                        .cornerRadius(12)
                                        .overlay(alignment: .bottomLeading) {
                                            let bytes = library.cachedFileSizeBytes(for: asset)
                                            if bytes > 0 {
                                                Text(ByteFormatter.string(fromBytes: bytes))
                                                    .font(.caption2.bold().monospacedDigit())
                                                    .foregroundColor(.white)
                                                    .padding(.horizontal, 6)
                                                    .padding(.vertical, 3)
                                                    .background(Color.black.opacity(0.65))
                                                    .cornerRadius(6)
                                                    .padding(6)
                                            }
                                        }
                                        .onAppear {
                                            library.ensureSizeCached(for: asset)
                                        }

                                    Button {
                                        library.restoreFromTrash(assetID: asset.localIdentifier)
                                    } label: {
                                        Text("恢复")
                                            .font(.caption2.bold())
                                            .foregroundColor(.white)
                                            .padding(.horizontal, 8)
                                            .padding(.vertical, 4)
                                            .background(Color.black.opacity(0.72))
                                            .clipShape(Capsule())
                                    }
                                    .padding(6)
                                }
                            }
                        }
                        .padding(14)
                    }

                    // Bottom Batch Delete Bar
                    VStack(spacing: 8) {
                        Divider()
                        Button {
                            library.commitBatchDelete { succeeded in
                                if succeeded {
                                    dismiss()
                                }
                            }
                        } label: {
                            HStack(spacing: 8) {
                                if library.isBatchDeleting {
                                    ProgressView()
                                        .tint(.white)
                                } else {
                                    Image(systemName: "trash.fill")
                                }
                                Text("一次性删除 \(library.trashAssets.count) 项（释放 \(ByteFormatter.string(fromBytes: library.queuedFreedBytes))）")
                                    .font(.subheadline.bold())
                            }
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .background(Color.red)
                            .cornerRadius(16)
                        }
                        .disabled(library.isBatchDeleting)
                        .padding(.horizontal, 16)
                        .padding(.top, 8)

                        Text("点击后 iOS 仅弹出一次系统确认框，照片将移入「最近删除」，30 天内仍可恢复。")
                            .font(.caption)
                            .foregroundColor(.secondary)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 20)
                            .padding(.bottom, 10)
                    }
                    .background(Color(uiColor: .systemBackground))
                }
            }
            .navigationTitle("待删清单（\(library.trashAssets.count)）")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    if !library.trashAssets.isEmpty {
                        Button("全部恢复") {
                            library.restoreAllTrash()
                        }
                    }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("关闭") {
                        dismiss()
                    }
                }
            }
        }
    }
}
