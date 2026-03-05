import SwiftUI
import AppKit

struct CachedAsyncImage: View {
    let url: URL?
    let placeholder: AnyView

    @State private var image: NSImage?
    @State private var isLoading = false

    init(url: URL?, @ViewBuilder placeholder: () -> some View) {
        self.url = url
        self.placeholder = AnyView(placeholder())
    }

    var body: some View {
        Group {
            if let image = image {
                Image(nsImage: image)
                    .resizable()
                    .aspectRatio(contentMode: .fit)
            } else if isLoading {
                ProgressView()
                    .scaleEffect(0.5)
            } else {
                placeholder
            }
        }
        .onAppear {
            loadImage()
        }
        .onChange(of: url) { _ in
            loadImage()
        }
    }

    private func loadImage() {
        guard let url = url else {
            image = nil
            return
        }

        isLoading = true

        Task {
            let loadedImage = await ImageCacheService.shared.image(for: url)
            await MainActor.run {
                self.image = loadedImage
                self.isLoading = false
            }
        }
    }
}
