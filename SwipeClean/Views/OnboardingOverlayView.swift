import SwiftUI

struct OnboardingOverlayView: View {
    let onDismiss: () -> Void
    @State private var floatUp = false

    var body: some View {
        ZStack {
            Color.black.opacity(0.84)
                .ignoresSafeArea()

            VStack(spacing: 20) {
                // Header
                VStack(spacing: 8) {
                    Text("首次使用 · 手势指南")
                        .font(.caption.bold())
                        .padding(.horizontal, 12)
                        .padding(.vertical, 5)
                        .background(Color.white.opacity(0.14))
                        .clipShape(Capsule())
                        .foregroundColor(.white)

                    Text("4 个手势，轻松清相册")
                        .font(.title2.bold())
                        .foregroundColor(.white)

                    Text("按住照片向任意方向滑动即可快速整理")
                        .font(.subheadline)
                        .foregroundColor(.white.opacity(0.75))
                }
                .padding(.top, 28)

                Spacer()

                // 4-Way Gesture Compass
                VStack(spacing: 12) {
                    // UP: Delete
                    VStack(spacing: 0) {
                        VStack(spacing: 3) {
                            Label("上滑 · 加入待删", systemImage: "arrow.up")
                                .font(.subheadline.bold())
                                .foregroundColor(.white)
                            Text("不逐张弹窗，最后统一删")
                                .font(.caption)
                                .foregroundColor(.white.opacity(0.9))
                        }
                        .padding(.horizontal, 18)
                        .padding(.vertical, 10)
                        .background(Color.red.opacity(0.9))
                        .overlay(
                            RoundedRectangle(cornerRadius: 16)
                                .stroke(Color.white.opacity(0.35), lineWidth: 1)
                        )
                        .cornerRadius(16)
                        .offset(y: floatUp ? -5 : 0)

                        Rectangle()
                            .fill(Color.red.opacity(0.6))
                            .frame(width: 2, height: 18)
                    }

                    // MIDDLE: Left + Center + Right
                    HStack(spacing: 12) {
                        VStack(spacing: 3) {
                            Text("← 左滑")
                                .font(.subheadline.bold())
                                .foregroundColor(.white)
                            Text("保留下一张")
                                .font(.caption)
                                .foregroundColor(.white.opacity(0.9))
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .background(Color.green.opacity(0.85))
                        .overlay(
                            RoundedRectangle(cornerRadius: 16)
                                .stroke(Color.white.opacity(0.3), lineWidth: 1)
                        )
                        .cornerRadius(16)

                        VStack(spacing: 5) {
                            Image(systemName: "photo")
                                .font(.title2)
                                .foregroundColor(.white)
                            Text("拖动照片")
                                .font(.caption2.bold())
                                .foregroundColor(.white.opacity(0.85))
                        }
                        .frame(width: 74, height: 88)
                        .background(Color.white.opacity(0.12))
                        .overlay(
                            RoundedRectangle(cornerRadius: 14)
                                .stroke(Color.white.opacity(0.55), style: StrokeStyle(lineWidth: 1.5, dash: [5]))
                        )
                        .cornerRadius(14)

                        VStack(spacing: 3) {
                            Text("右滑 →")
                                .font(.subheadline.bold())
                                .foregroundColor(.white)
                            Text("回看上一张")
                                .font(.caption)
                                .foregroundColor(.white.opacity(0.9))
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .background(Color.blue.opacity(0.85))
                        .overlay(
                            RoundedRectangle(cornerRadius: 16)
                                .stroke(Color.white.opacity(0.3), lineWidth: 1)
                        )
                        .cornerRadius(16)
                    }

                    // DOWN: Favorite
                    VStack(spacing: 0) {
                        Rectangle()
                            .fill(Color.orange.opacity(0.7))
                            .frame(width: 2, height: 18)

                        VStack(spacing: 3) {
                            Label("下滑 · 收藏 ♥ 并保留", systemImage: "arrow.down")
                                .font(.subheadline.bold())
                                .foregroundColor(.black)
                            Text("标记精选并看下一张")
                                .font(.caption)
                                .foregroundColor(.black.opacity(0.8))
                        }
                        .padding(.horizontal, 18)
                        .padding(.vertical, 10)
                        .background(Color.orange)
                        .overlay(
                            RoundedRectangle(cornerRadius: 16)
                                .stroke(Color.white.opacity(0.45), lineWidth: 1)
                        )
                        .cornerRadius(16)
                    }
                }
                .padding(.horizontal, 16)

                Spacer()

                // Safety note & CTA
                VStack(spacing: 12) {
                    Text("误操作随时点底部「撤销」；在右上角「待删清单」确认前，不会真正删除任何照片。")
                        .font(.caption)
                        .foregroundColor(.white.opacity(0.85))
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 10)
                        .background(Color.white.opacity(0.1))
                        .cornerRadius(12)

                    Button(action: onDismiss) {
                        Text("知道了，开始清理")
                            .font(.headline)
                            .foregroundColor(.black)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .background(Color.white)
                            .cornerRadius(16)
                    }

                    Text("后续可随时点击右上角「?」再次查看")
                        .font(.caption)
                        .foregroundColor(.white.opacity(0.6))
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 22)
            }
        }
        .onAppear {
            withAnimation(.easeInOut(duration: 1.2).repeatForever(autoreverses: true)) {
                floatUp = true
            }
        }
    }
}
