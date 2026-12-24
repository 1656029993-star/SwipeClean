import Photos
import SwiftUI

struct PhotoSwipeCardView: View {
    let asset: PHAsset
    let fileSizeText: String
    let isFavorited: Bool
    let canGoPrevious: Bool

    let onDragProgress: (CGSize) -> Void
    let onSwipeUpTrash: () -> Void
    let onSwipeLeftKeep: () -> Void
    let onSwipeRightPrev: () -> Void
    let onSwipeDownFavorite: () -> Void

    @State private var offset: CGSize = .zero
    @State private var isAnimatingOut: Bool = false

    private enum DragDirection {
        case up, down, left, right, none
    }

    private var activeDirection: DragDirection {
        let absX = abs(offset.width)
        let absY = abs(offset.height)
        guard max(absX, absY) > 22 else { return .none }
        if absY >= absX {
            return offset.height < 0 ? .up : .down
        } else {
            return offset.width < 0 ? .left : .right
        }
    }

    private var dragIntensity: Double {
        let dist = max(abs(offset.width), abs(offset.height))
        return min(1.0, max(0.0, Double(dist - 20) / 95.0))
    }

    private var rotationAngle: Angle {
        let clamped = max(-14.0, min(14.0, Double(offset.width) * 0.04))
        return .degrees(clamped)
    }

    private var dragScale: CGFloat {
        if offset.height < 0 {
            return max(0.90, 1.0 + offset.height * 0.00035)
        }
        return 1.0
    }

    var body: some View {
        ZStack {
            AssetImageView(
                asset: asset,
                targetSize: CGSize(width: 720, height: 960),
                contentMode: .aspectFit,
                backgroundColor: Color(white: 0.08)
            )
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            // Video indicator in center
            if asset.mediaType == .video {
                ZStack {
                    Circle()
                        .fill(Color.black.opacity(0.48))
                        .frame(width: 58, height: 58)
                        .overlay(Circle().stroke(Color.white.opacity(0.35), lineWidth: 1))
                    Image(systemName: "play.fill")
                        .font(.title2)
                        .foregroundColor(.white)
                        .offset(x: 2)
                }
            }

            // Top & Bottom metadata overlays
            VStack {
                HStack(alignment: .top) {
                    Text(asset.badgeText)
                        .font(.caption.bold())
                        .foregroundColor(.white)
                        .padding(.horizontal, 9)
                        .padding(.vertical, 5)
                        .background(Color.black.opacity(0.55))
                        .cornerRadius(8)

                    Spacer()

                    HStack(spacing: 6) {
                        if isFavorited {
                            Image(systemName: "heart.fill")
                                .font(.caption.bold())
                                .foregroundColor(.white)
                                .frame(width: 26, height: 26)
                                .background(Color.orange)
                                .clipShape(Circle())
                        }

                        if !fileSizeText.isEmpty {
                            Text(fileSizeText)
                                .font(.caption.bold().monospacedDigit())
                                .foregroundColor(.white)
                                .padding(.horizontal, 9)
                                .padding(.vertical, 5)
                                .background(Color.black.opacity(0.55))
                                .cornerRadius(8)
                        }
                    }
                }
                .padding(12)
                .background(
                    LinearGradient(
                        colors: [Color.black.opacity(0.62), Color.clear],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )

                Spacer()

                HStack(alignment: .bottom) {
                    VStack(alignment: .leading, spacing: 3) {
                        Text(asset.shortDateString)
                            .font(.subheadline.bold())
                            .foregroundColor(.white)
                            .lineLimit(1)
                        Text(asset.resolutionLabel)
                            .font(.caption)
                            .foregroundColor(.white.opacity(0.82))
                            .lineLimit(1)
                    }
                    Spacer()
                }
                .padding(.horizontal, 14)
                .padding(.bottom, 14)
                .padding(.top, 28)
                .background(
                    LinearGradient(
                        colors: [Color.clear, Color.black.opacity(0.75)],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
            }

            // Live Directional Feedback Stamp
            if activeDirection != .none {
                gestureOverlay(for: activeDirection)
                    .opacity(dragIntensity)
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .stroke(Color.primary.opacity(0.1), lineWidth: 1)
        )
        .shadow(color: Color.black.opacity(0.22), radius: 14, x: 0, y: 8)
        .offset(offset)
        .rotationEffect(rotationAngle)
        .scaleEffect(dragScale)
        .gesture(
            DragGesture(minimumDistance: 8)
                .onChanged { value in
                    guard !isAnimatingOut else { return }
                    offset = value.translation
                    onDragProgress(value.translation)
                }
                .onEnded { value in
                    guard !isAnimatingOut else { return }
                    handleDragEnd(value)
                }
        )
        .onChange(of: asset.localIdentifier) { _ in
            offset = .zero
            isAnimatingOut = false
            onDragProgress(.zero)
        }
    }

    @ViewBuilder
    private func gestureOverlay(for dir: DragDirection) -> some View {
        switch dir {
        case .up:
            ZStack {
                Color.red.opacity(0.26)
                Label(
                    fileSizeText.isEmpty ? "松手移入待删" : "松手移入待删 · \(fileSizeText)",
                    systemImage: "trash.fill"
                )
                .font(.subheadline.bold())
                .foregroundColor(.white)
                .padding(.horizontal, 16)
                .padding(.vertical, 10)
                .background(Color.red.opacity(0.92))
                .overlay(RoundedRectangle(cornerRadius: 14).stroke(Color.white.opacity(0.6), lineWidth: 1.5))
                .cornerRadius(14)
            }
        case .down:
            ZStack {
                Color.orange.opacity(0.22)
                Label("收藏并保留", systemImage: "heart.fill")
                    .font(.subheadline.bold())
                    .foregroundColor(.white)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 10)
                    .background(Color.orange.opacity(0.92))
                    .overlay(RoundedRectangle(cornerRadius: 14).stroke(Color.white.opacity(0.6), lineWidth: 1.5))
                    .cornerRadius(14)
            }
        case .left:
            ZStack {
                Color.green.opacity(0.20)
                Label("保留 · 下一张", systemImage: "checkmark.circle.fill")
                    .font(.subheadline.bold())
                    .foregroundColor(.white)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 10)
                    .background(Color.green.opacity(0.92))
                    .overlay(RoundedRectangle(cornerRadius: 14).stroke(Color.white.opacity(0.6), lineWidth: 1.5))
                    .cornerRadius(14)
            }
        case .right:
            ZStack {
                Color.blue.opacity(0.20)
                Label(canGoPrevious ? "回看上一张" : "已是第一张", systemImage: "arrow.left.circle.fill")
                    .font(.subheadline.bold())
                    .foregroundColor(.white)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 10)
                    .background(Color.blue.opacity(0.92))
                    .overlay(RoundedRectangle(cornerRadius: 14).stroke(Color.white.opacity(0.6), lineWidth: 1.5))
                    .cornerRadius(14)
            }
        case .none:
            EmptyView()
        }
    }

    private func handleDragEnd(_ value: DragGesture.Value) {
        let tx = value.translation.width
        let ty = value.translation.height
        let px = value.predictedEndTranslation.width
        let py = value.predictedEndTranslation.height

        let absX = abs(tx)
        let absY = abs(ty)

        // Swipe UP -> Trash
        if absY >= absX && (ty < -92 || (py < -220 && ty < -35)) {
            flyOut(to: CGSize(width: tx * 0.4, height: -620)) {
                onSwipeUpTrash()
            }
        }
        // Swipe DOWN -> Favorite & Keep
        else if absY >= absX && (ty > 95 || (py > 220 && ty > 40)) {
            flyOut(to: CGSize(width: tx * 0.3, height: 340)) {
                onSwipeDownFavorite()
            }
        }
        // Swipe LEFT -> Keep & Next
        else if absX > absY && (tx < -92 || (px < -220 && tx < -35)) {
            flyOut(to: CGSize(width: -480, height: ty * 0.3)) {
                onSwipeLeftKeep()
            }
        }
        // Swipe RIGHT -> Previous
        else if absX > absY && (tx > 92 || (px > 220 && tx > 35)) {
            if canGoPrevious {
                flyOut(to: CGSize(width: 440, height: ty * 0.2)) {
                    onSwipeRightPrev()
                }
            } else {
                snapBack()
                onSwipeRightPrev()
            }
        } else {
            snapBack()
        }
    }

    private func flyOut(to target: CGSize, completion: @escaping () -> Void) {
        isAnimatingOut = true
        withAnimation(.easeOut(duration: 0.22)) {
            offset = target
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.21) {
            onDragProgress(.zero)
            completion()
            offset = .zero
            isAnimatingOut = false
        }
    }

    private func snapBack() {
        withAnimation(.spring(response: 0.34, dampingFraction: 0.72)) {
            offset = .zero
        }
        onDragProgress(.zero)
    }
}
