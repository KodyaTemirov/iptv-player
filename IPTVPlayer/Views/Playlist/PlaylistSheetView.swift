import SwiftUI
import AppKit

struct PlaylistSheetView: View {
    @ObservedObject var viewModel: PlaylistViewModel
    @Binding var isPresented: Bool
    @StateObject private var recommendationsService = PlaylistRecommendationsService()
    @State private var urlText: String = ""
    @FocusState private var isTextFieldFocused: Bool
    @State private var showClearHistoryAlert = false
    @State private var isUrlValid = false
    @State private var showRecommendations = true

    var body: some View {
        VStack(spacing: 0) {
            // Header
            headerSection

            // Main content
            VStack(spacing: DesignTokens.Spacing.xl) {
                // URL Input section
                urlInputSection

                // Loading state
                if viewModel.isLoading {
                    loadingSection
                }

                // Error message
                if let error = viewModel.errorMessage {
                    errorSection(error: error)
                }

                // Action buttons
                actionButtons

                // Recommendations section
                recommendationsSection

                // History section
                if !viewModel.playlistHistory.isEmpty {
                    historySection
                }
            }
            .padding(DesignTokens.Spacing.xl)
        }
        .frame(width: 560)
        .background(Color.backgroundPrimary)
        .onAppear {
            urlText = viewModel.urlInput
            validateUrl()
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                isTextFieldFocused = true
            }
            // Fetch fresh recommendations from server
            Task {
                await recommendationsService.fetchRecommendations()
            }
        }
        .onChange(of: viewModel.currentPlaylist) { newValue in
            if newValue != nil {
                isPresented = false
            }
        }
        .onChange(of: urlText) { _ in
            validateUrl()
        }
        .alert("Очистить историю?", isPresented: $showClearHistoryAlert) {
            Button("Отмена", role: .cancel) { }
            Button("Очистить", role: .destructive) {
                viewModel.clearHistory()
            }
        } message: {
            Text("Вся история плейлистов будет удалена.")
        }
    }

    // MARK: - Header Section

    private var headerSection: some View {
        VStack(spacing: DesignTokens.Spacing.md) {
            // Close button
            HStack {
                Spacer()
                Button(action: {
                    viewModel.cancelLoading()
                    isPresented = false
                }) {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 24))
                        .foregroundColor(.textTertiary)
                }
                .buttonStyle(.plain)
                .keyboardShortcut(.cancelAction)
            }
            .padding(.horizontal, DesignTokens.Spacing.lg)
            .padding(.top, DesignTokens.Spacing.md)

            // Icon and title
            VStack(spacing: DesignTokens.Spacing.md) {
                ZStack {
                    Circle()
                        .fill(Color.brandGradient.opacity(0.1))
                        .frame(width: 80, height: 80)

                    Circle()
                        .stroke(Color.brandGradient.opacity(0.3), lineWidth: 2)
                        .frame(width: 80, height: 80)

                    Image(systemName: "play.tv.fill")
                        .font(.system(size: 32, weight: .light))
                        .foregroundStyle(Color.brandGradient)
                }

                VStack(spacing: DesignTokens.Spacing.xs) {
                    Text("Загрузка плейлиста")
                        .font(.system(size: 22, weight: .bold))
                        .foregroundColor(.textPrimary)

                    Text("Введите URL M3U/M3U8 плейлиста")
                        .font(.system(size: 14))
                        .foregroundColor(.textSecondary)
                }
            }
            .padding(.bottom, DesignTokens.Spacing.md)
        }
    }

    // MARK: - URL Input Section

    private var urlInputSection: some View {
        VStack(alignment: .leading, spacing: DesignTokens.Spacing.sm) {
            // Label
            HStack {
                Text("URL плейлиста")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(.textSecondary)

                Spacer()

                if !urlText.isEmpty {
                    if isUrlValid {
                        HStack(spacing: 4) {
                            Image(systemName: "checkmark.circle.fill")
                                .font(.system(size: 12))
                            Text("Валидный URL")
                                .font(.system(size: 11))
                        }
                        .foregroundColor(.successColor)
                    } else {
                        HStack(spacing: 4) {
                            Image(systemName: "exclamationmark.circle.fill")
                                .font(.system(size: 12))
                            Text("Некорректный URL")
                                .font(.system(size: 11))
                        }
                        .foregroundColor(.errorColor)
                    }
                }
            }

            // Text field
            HStack(spacing: DesignTokens.Spacing.sm) {
                Image(systemName: "link")
                    .font(.system(size: 14))
                    .foregroundColor(.textTertiary)

                TextField("https://example.com/playlist.m3u", text: $urlText)
                    .textFieldStyle(.plain)
                    .font(.system(size: 14))
                    .focused($isTextFieldFocused)
                    .onSubmit {
                        loadPlaylist()
                    }

                if !urlText.isEmpty {
                    Button(action: { urlText = "" }) {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 14))
                            .foregroundColor(.textTertiary)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(DesignTokens.Spacing.md)
            .background(Color.backgroundTertiary)
            .clipShape(RoundedRectangle(cornerRadius: DesignTokens.Radius.md))
            .overlay(
                RoundedRectangle(cornerRadius: DesignTokens.Radius.md)
                    .stroke(
                        isTextFieldFocused
                            ? Color.accentColor
                            : (isUrlValid || urlText.isEmpty ? Color.borderSubtle : Color.errorColor),
                        lineWidth: isTextFieldFocused ? 2 : 1
                    )
            )

            // Hint
            Text("Поддерживаются форматы M3U и M3U8. Можно также перетащить ссылку в окно приложения.")
                .font(.system(size: 11))
                .foregroundColor(.textTertiary)
        }
    }

    // MARK: - Loading Section

    private var loadingSection: some View {
        HStack(spacing: DesignTokens.Spacing.md) {
            ProgressView()
                .scaleEffect(0.8)

            VStack(alignment: .leading, spacing: 2) {
                Text("Загрузка плейлиста...")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundColor(.textPrimary)

                Text("Это может занять несколько секунд")
                    .font(.system(size: 11))
                    .foregroundColor(.textTertiary)
            }

            Spacer()

            Button("Отменить") {
                viewModel.cancelLoading()
            }
            .font(.system(size: 12, weight: .medium))
            .foregroundColor(.errorColor)
            .buttonStyle(.plain)
        }
        .padding(DesignTokens.Spacing.md)
        .background(Color.accentColor.opacity(0.08))
        .clipShape(RoundedRectangle(cornerRadius: DesignTokens.Radius.md))
    }

    // MARK: - Error Section

    private func errorSection(error: String) -> some View {
        HStack(spacing: DesignTokens.Spacing.md) {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.system(size: 20))
                .foregroundColor(.errorColor)

            VStack(alignment: .leading, spacing: 2) {
                Text("Ошибка загрузки")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundColor(.textPrimary)

                Text(error)
                    .font(.system(size: 11))
                    .foregroundColor(.textSecondary)
                    .lineLimit(2)
            }

            Spacer()
        }
        .padding(DesignTokens.Spacing.md)
        .background(Color.errorColor.opacity(0.08))
        .clipShape(RoundedRectangle(cornerRadius: DesignTokens.Radius.md))
        .overlay(
            RoundedRectangle(cornerRadius: DesignTokens.Radius.md)
                .stroke(Color.errorColor.opacity(0.2), lineWidth: 1)
        )
    }

    // MARK: - Action Buttons

    private var actionButtons: some View {
        HStack(spacing: DesignTokens.Spacing.md) {
            Button("Закрыть") {
                viewModel.cancelLoading()
                isPresented = false
            }
            .buttonStyle(SecondaryButtonStyle())

            Button(action: openFilePicker) {
                HStack(spacing: DesignTokens.Spacing.sm) {
                    Image(systemName: "folder")
                    Text("Открыть файл")
                }
            }
            .buttonStyle(SecondaryButtonStyle())
            .disabled(viewModel.isLoading)

            Button(action: loadPlaylist) {
                HStack(spacing: DesignTokens.Spacing.sm) {
                    Image(systemName: "arrow.down.circle.fill")
                    Text("Загрузить")
                }
            }
            .buttonStyle(PrimaryButtonStyle(isLoading: viewModel.isLoading))
            .disabled(urlText.isEmpty || !isUrlValid || viewModel.isLoading)
            .keyboardShortcut(.defaultAction)
        }
    }

    // MARK: - Recommendations Section

    private var recommendationsSection: some View {
        VStack(spacing: DesignTokens.Spacing.md) {
            // Header with toggle
            Button(action: {
                withAnimation(DesignTokens.Animation.fast) {
                    showRecommendations.toggle()
                }
            }) {
                HStack {
                    Rectangle()
                        .fill(Color.borderSubtle)
                        .frame(height: 1)

                    HStack(spacing: DesignTokens.Spacing.xs) {
                        Image(systemName: "star.fill")
                            .font(.system(size: 10))
                            .foregroundColor(.yellow)

                        Text("РЕКОМЕНДАЦИИ")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundColor(.textTertiary)
                            .tracking(0.5)

                        Image(systemName: showRecommendations ? "chevron.up" : "chevron.down")
                            .font(.system(size: 9, weight: .bold))
                            .foregroundColor(.textTertiary)
                    }

                    Rectangle()
                        .fill(Color.borderSubtle)
                        .frame(height: 1)
                }
            }
            .buttonStyle(.plain)

            if showRecommendations {
                let categories = ["Бесплатное", "Россия", "Спорт", "Фильмы", "Музыка", "Микс", "Спутниковое", "Страны", "Авторские", "Другое"]
                let filteredCategories = categories.filter { cat in
                    recommendationsService.recommendations.contains { $0.category == cat }
                }

                let leftCategories = Array(filteredCategories.prefix(filteredCategories.count / 2 + filteredCategories.count % 2))
                let rightCategories = Array(filteredCategories.dropFirst(filteredCategories.count / 2 + filteredCategories.count % 2))

                HStack(alignment: .top, spacing: DesignTokens.Spacing.lg) {
                    VStack(alignment: .leading, spacing: DesignTokens.Spacing.md) {
                        ForEach(leftCategories, id: \.self) { category in
                            categorySection(category: category)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)

                    VStack(alignment: .leading, spacing: DesignTokens.Spacing.md) {
                        ForEach(rightCategories, id: \.self) { category in
                            categorySection(category: category)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
        }
    }

    private func categorySection(category: String) -> some View {
        VStack(alignment: .leading, spacing: DesignTokens.Spacing.xs) {
            Text(category)
                .font(.system(size: 11, weight: .semibold))
                .foregroundColor(.textSecondary)

            FlowLayout(spacing: DesignTokens.Spacing.xs) {
                ForEach(recommendationsService.recommendations.filter { $0.category == category }) { playlist in
                    recommendationChip(playlist: playlist)
                }
            }
        }
    }

    private func recommendationChip(playlist: RecommendedPlaylist) -> some View {
        Button(action: {
            urlText = playlist.url.absoluteString
            validateUrl()
        }) {
            HStack(spacing: DesignTokens.Spacing.xs) {
                Image(systemName: "play.circle.fill")
                    .font(.system(size: 12))
                    .foregroundStyle(Color.brandGradient)

                Text(playlist.name)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(.textPrimary)
            }
            .padding(.horizontal, DesignTokens.Spacing.sm)
            .padding(.vertical, DesignTokens.Spacing.xs)
            .background(Color.backgroundTertiary)
            .clipShape(Capsule())
            .overlay(
                Capsule()
                    .stroke(Color.borderSubtle, lineWidth: 1)
            )
        }
        .buttonStyle(PressableButtonStyle())
    }

    // MARK: - History Section

    private var historySection: some View {
        VStack(spacing: DesignTokens.Spacing.md) {
            // Divider
            HStack {
                Rectangle()
                    .fill(Color.borderSubtle)
                    .frame(height: 1)

                Text("ИСТОРИЯ")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundColor(.textTertiary)
                    .tracking(0.5)

                Rectangle()
                    .fill(Color.borderSubtle)
                    .frame(height: 1)
            }

            // History list
            ScrollView {
                VStack(spacing: DesignTokens.Spacing.sm) {
                    ForEach(viewModel.playlistHistory) { item in
                        historyItem(item: item)
                    }
                }
            }
            .frame(maxHeight: 180)

            // Clear history button
            Button(action: { showClearHistoryAlert = true }) {
                HStack(spacing: DesignTokens.Spacing.xs) {
                    Image(systemName: "trash")
                        .font(.system(size: 11))
                    Text("Очистить историю")
                        .font(.system(size: 11, weight: .medium))
                }
                .foregroundColor(.textTertiary)
            }
            .buttonStyle(.plain)
        }
    }

    // MARK: - History Item

    private func historyItem(item: PlaylistHistoryItem) -> some View {
        Button(action: {
            urlText = item.url.absoluteString
        }) {
            HStack(spacing: DesignTokens.Spacing.md) {
                // Icon
                ZStack {
                    Circle()
                        .fill(Color.backgroundTertiary)
                        .frame(width: 36, height: 36)

                    Image(systemName: "doc.text.fill")
                        .font(.system(size: 14))
                        .foregroundColor(.textTertiary)
                }

                // Info
                VStack(alignment: .leading, spacing: 2) {
                    Text(item.name)
                        .font(.system(size: 13, weight: .medium))
                        .foregroundColor(.textPrimary)
                        .lineLimit(1)

                    HStack(spacing: DesignTokens.Spacing.sm) {
                        Label("\(item.channelCount)", systemImage: "tv")
                            .font(.system(size: 10))
                            .foregroundColor(.textTertiary)

                        Text("•")
                            .foregroundColor(.textTertiary)

                        Text(item.lastUsed, style: .relative)
                            .font(.system(size: 10))
                            .foregroundColor(.textTertiary)
                    }
                }

                Spacer()

                Image(systemName: "chevron.right")
                    .font(.system(size: 12))
                    .foregroundColor(.textTertiary)
            }
            .padding(DesignTokens.Spacing.sm)
            .background(Color.backgroundTertiary.opacity(0.5))
            .clipShape(RoundedRectangle(cornerRadius: DesignTokens.Radius.sm))
        }
        .buttonStyle(PressableButtonStyle())
    }

    // MARK: - Helpers

    private func validateUrl() {
        isUrlValid = NetworkService.validateURL(urlText)
    }

    private func loadPlaylist() {
        guard isUrlValid else { return }
        viewModel.urlInput = urlText
        Task {
            await viewModel.loadPlaylist()
        }
    }

    private func openFilePicker() {
        let panel = NSOpenPanel()
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = false
        panel.canChooseFiles = true
        panel.allowedContentTypes = [
            .init(filenameExtension: "m3u")!,
            .init(filenameExtension: "m3u8")!
        ]
        panel.message = "Выберите M3U или M3U8 плейлист"
        panel.prompt = "Открыть"

        if panel.runModal() == .OK, let url = panel.url {
            Task {
                await viewModel.loadPlaylistFromFile(url)
            }
        }
    }
}
