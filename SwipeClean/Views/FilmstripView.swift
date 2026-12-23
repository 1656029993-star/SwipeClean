import Photos
import SwiftUI

struct FilmstripView: View {
    let assets: [PHAsset]
    let currentIndex: Int
    let isFavorited: (PHAsset) -> Bool
    let onSelect: (Int) -> Void

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView(.horizontal, showsIndicators: false) {
                LazyHStack(spacing: 6) {
                    // Window around currentIndex so huge libraries stay silky smooth
                    let windowStart = max(0, currentIndex - 30)
                    let windowEnd = min(assets.count, currentIndex + 35)
                    ForEach(windowStart..<windowEnd, id: \.self) { idx in
                        let asset = assets[idx]
                        let isCurrent = idx == currentIndex

                        Button {
                            onSelect(idx)
                        } label: {
                            ZStack(alignment: .topTrailing) {
                                AssetImageView(
                                    asset: asset,
                                    targetSize: CGSize(width: 60, height: 60),
                                    contentMode: .aspectFill
                                )
                                .frame(width: 42, height: 42)
                                .cornerRadius(8)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 8)
                                        .stroke(isCurrent ? Color.accentColor : Color.clear, lineWidth: 2.5)
                                )
                                .opacity(isCurrent ? 1.0 : 0.62)
                                .scaleEffect(isCurrent ? 1.06 : 1.0)

                                if isFavorited(asset) {
                                    Circle()
                                        .fill(Color.orange)
                                        .frame(width: 9, height: 9)
                                        .overlay(Circle().stroke(Color.black.opacity(0.4), lineWidth: 1))
                                        .padding(3)
                                }
                            }
                        }
                        .buttonStyle(.plain)
                        .id(idx)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 4)
            }
            .frame(height: 52)
            .onChange(of: currentIndex) { newIdx in
                withAnimation(.easeInOut(duration: 0.2)) {
                    proxy.scrollTo(newIdx, anchor: .center)
                }
            }
        }
    }
}
