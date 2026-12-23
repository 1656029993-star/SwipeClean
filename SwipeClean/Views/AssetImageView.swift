import Photos
import SwiftUI

struct AssetImageView: View {
    let asset: PHAsset
    let targetSize: CGSize
    let contentMode: PHImageContentMode

    @EnvironmentObject private var library: PhotoLibraryManager
    @State private var image: UIImage?
    @State private var requestID: PHImageRequestID = PHInvalidImageRequestID

    init(
        asset: PHAsset,
        targetSize: CGSize = CGSize(width: 900, height: 1200),
        contentMode: PHImageContentMode = .aspectFill
    ) {
        self.asset = asset
        self.targetSize = targetSize
        self.contentMode = contentMode
    }

    var body: some View {
        ZStack {
            Color(uiColor: .secondarySystemBackground)
            if let image = image {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
            } else {
                ProgressView()
                    .tint(.secondary)
            }
        }
        .clipped()
        .onAppear {
            loadImage()
        }
        .onChange(of: asset.localIdentifier) { _ in
            loadImage()
        }
        .onDisappear {
            cancelRequest()
        }
    }

    private func loadImage() {
        cancelRequest()
        let options = PHImageRequestOptions()
        options.deliveryMode = .opportunistic
        options.resizeMode = .fast
        options.isNetworkAccessAllowed = true

        let scale = UIScreen.main.scale
        let pixelSize = CGSize(width: targetSize.width * scale, height: targetSize.height * scale)
        let expectedID = asset.localIdentifier

        requestID = library.imageManager.requestImage(
            for: asset,
            targetSize: pixelSize,
            contentMode: contentMode,
            options: options
        ) { result, _ in
            guard let result = result else { return }
            DispatchQueue.main.async {
                if self.asset.localIdentifier == expectedID {
                    self.image = result
                }
            }
        }
    }

    private func cancelRequest() {
        if requestID != PHInvalidImageRequestID {
            library.imageManager.cancelImageRequest(requestID)
            requestID = PHInvalidImageRequestID
        }
    }
}
