import Photos
import SwiftUI
import UIKit

struct AssetImageView: View {
    let asset: PHAsset
    let targetSize: CGSize
    let contentMode: PHImageContentMode
    let backgroundColor: Color

    @EnvironmentObject private var library: PhotoLibraryManager
    @State private var image: UIImage?
    @State private var loadedAssetID: String = ""
    @State private var requestID: PHImageRequestID = PHInvalidImageRequestID

    init(
        asset: PHAsset,
        targetSize: CGSize = CGSize(width: 720, height: 960),
        contentMode: PHImageContentMode = .aspectFit,
        backgroundColor: Color = Color(uiColor: .secondarySystemBackground)
    ) {
        self.asset = asset
        self.targetSize = targetSize
        self.contentMode = contentMode
        self.backgroundColor = backgroundColor
    }

    var body: some View {
        GeometryReader { geo in
            ZStack {
                backgroundColor

                if let image = image {
                    if contentMode == .aspectFit {
                        Image(uiImage: image)
                            .resizable()
                            .scaledToFit()
                            .frame(width: geo.size.width, height: geo.size.height)
                    } else {
                        Image(uiImage: image)
                            .resizable()
                            .scaledToFill()
                            .frame(width: geo.size.width, height: geo.size.height)
                            .clipped()
                    }
                } else {
                    ProgressView()
                        .tint(.secondary)
                }
            }
            .frame(width: geo.size.width, height: geo.size.height)
            .clipped()
        }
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
        let expectedID = asset.localIdentifier
        if loadedAssetID == expectedID && image != nil {
            return
        }

        cancelRequest()
        if loadedAssetID != expectedID {
            image = nil
            loadedAssetID = expectedID
        }

        let options = PHImageRequestOptions()
        options.deliveryMode = .opportunistic
        options.resizeMode = .fast
        options.isNetworkAccessAllowed = true

        let scale = min(UIScreen.main.scale, 3.0)
        let pixelSize = CGSize(width: targetSize.width * scale, height: targetSize.height * scale)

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
