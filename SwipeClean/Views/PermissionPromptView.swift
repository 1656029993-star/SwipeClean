import Photos
import SwiftUI

struct PermissionPromptView: View {
    let status: PHAuthorizationStatus
    let onRequestAccess: () -> Void

    var body: some View {
        VStack(spacing: 20) {
            Spacer()

            ZStack {
                Circle()
                    .fill(Color.accentColor.opacity(0.14))
                    .frame(width: 88, height: 88)
                Image(systemName: "photo.stack.fill")
                    .font(.system(size: 38))
                    .foregroundColor(.accentColor)
            }

            VStack(spacing: 8) {
                Text("需要访问你的照片图库")
                    .font(.title3.bold())
                Text("轻扫相册仅在你本机读取照片，帮你通过上滑快速整理待删清单，并在最后统一移入「最近删除」。绝不上传任何照片。")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 28)
            }

            if status == .denied || status == .restricted {
                Button {
                    if let url = URL(string: UIApplication.openSettingsURLString) {
                        UIApplication.shared.open(url)
                    }
                } label: {
                    Text("前往系统设置开启相册权限")
                        .font(.headline)
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(Color.accentColor)
                        .cornerRadius(16)
                }
                .padding(.horizontal, 32)
            } else {
                Button(action: onRequestAccess) {
                    Text("授权访问照片")
                        .font(.headline)
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(Color.accentColor)
                        .cornerRadius(16)
                }
                .padding(.horizontal, 32)
            }

            Spacer()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(uiColor: .systemBackground))
    }
}
