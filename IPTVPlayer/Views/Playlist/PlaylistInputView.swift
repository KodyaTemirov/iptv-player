import SwiftUI

struct PlaylistInputView: View {
    @ObservedObject var viewModel: PlaylistViewModel
    @FocusState private var isTextFieldFocused: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            TextField("URL плейлиста", text: $viewModel.urlInput)
                .textFieldStyle(.squareBorder)
                .focused($isTextFieldFocused)
                .onSubmit {
                    Task {
                        await viewModel.loadPlaylist()
                    }
                }
                .onAppear {
                    isTextFieldFocused = true
                }

            HStack {
                Button(action: {
                    Task {
                        await viewModel.loadPlaylist()
                    }
                }) {
                    if viewModel.isLoading {
                        ProgressView()
                            .scaleEffect(0.7)
                            .frame(width: 16, height: 16)
                    } else {
                        Text("Загрузить")
                    }
                }
                .disabled(viewModel.isLoading || viewModel.urlInput.isEmpty)

                if viewModel.currentPlaylist != nil {
                    Button("Очистить") {
                        viewModel.clearPlaylist()
                    }
                    .foregroundColor(.secondary)
                }
            }

            if let playlist = viewModel.currentPlaylist {
                HStack {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundColor(.green)
                    Text("\(playlist.totalChannels) каналов")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }

            if let error = viewModel.errorMessage {
                HStack {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .foregroundColor(.orange)
                    Text(error)
                        .font(.caption)
                        .foregroundColor(.red)
                }
            }
        }
        .padding(.vertical, 4)
    }
}
