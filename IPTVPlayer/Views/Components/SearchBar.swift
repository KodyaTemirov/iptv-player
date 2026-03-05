import SwiftUI

struct SearchBar: View {
    @Binding var text: String
    var placeholder: String = "Поиск каналов..."
    @FocusState private var isFocused: Bool
    @State private var isHovered = false

    var body: some View {
        HStack(spacing: DesignTokens.Spacing.sm) {
            // Search icon with animation
            Image(systemName: "magnifyingglass")
                .font(.system(size: 14, weight: .medium))
                .foregroundColor(isFocused ? .accentColor : .textTertiary)
                .animation(DesignTokens.Animation.fast, value: isFocused)

            // Text field
            TextField(placeholder, text: $text)
                .textFieldStyle(.plain)
                .font(.system(size: 14))
                .focused($isFocused)

            // Clear button with animation
            if !text.isEmpty {
                Button(action: {
                    withAnimation(DesignTokens.Animation.fast) {
                        text = ""
                    }
                }) {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 14))
                        .foregroundColor(.textTertiary)
                }
                .buttonStyle(PressableButtonStyle())
                .transition(.scale.combined(with: .opacity))
            }

            // Keyboard shortcut hint
            if !isFocused && text.isEmpty {
                Text("⌘F")
                    .font(.system(size: 10, weight: .medium, design: .monospaced))
                    .foregroundColor(.textTertiary)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 3)
                    .background(Color.backgroundTertiary)
                    .clipShape(RoundedRectangle(cornerRadius: 4))
                    .transition(.opacity)
            }
        }
        .padding(.horizontal, DesignTokens.Spacing.md)
        .padding(.vertical, DesignTokens.Spacing.sm + 2)
        .background(
            RoundedRectangle(cornerRadius: DesignTokens.Radius.md)
                .fill(isFocused ? Color.backgroundTertiary : Color.backgroundTertiary.opacity(0.5))
        )
        .overlay(
            RoundedRectangle(cornerRadius: DesignTokens.Radius.md)
                .stroke(
                    isFocused ? Color.accentColor : (isHovered ? Color.borderMedium : Color.borderSubtle),
                    lineWidth: isFocused ? 2 : 1
                )
        )
        .animation(DesignTokens.Animation.fast, value: isFocused)
        .animation(DesignTokens.Animation.fast, value: isHovered)
        .animation(DesignTokens.Animation.fast, value: text.isEmpty)
        .onHover { hovering in
            isHovered = hovering
        }
        .onReceive(NotificationCenter.default.publisher(for: .doFocusSearch)) { _ in
            isFocused = true
        }
    }
}

// MARK: - Advanced Search Bar with filters

struct AdvancedSearchBar: View {
    @Binding var text: String
    @Binding var selectedFilter: SearchFilter
    var placeholder: String = "Поиск..."
    @FocusState private var isFocused: Bool

    enum SearchFilter: String, CaseIterable {
        case all = "Все"
        case name = "Имя"
        case group = "Категория"
    }

    var body: some View {
        HStack(spacing: DesignTokens.Spacing.sm) {
            // Filter picker
            Menu {
                ForEach(SearchFilter.allCases, id: \.self) { filter in
                    Button(action: { selectedFilter = filter }) {
                        HStack {
                            Text(filter.rawValue)
                            if selectedFilter == filter {
                                Image(systemName: "checkmark")
                            }
                        }
                    }
                }
            } label: {
                HStack(spacing: 4) {
                    Image(systemName: filterIcon)
                        .font(.system(size: 12))
                    Image(systemName: "chevron.down")
                        .font(.system(size: 8, weight: .bold))
                }
                .foregroundColor(.textSecondary)
                .padding(.horizontal, 8)
                .padding(.vertical, 6)
                .background(Color.backgroundTertiary)
                .clipShape(RoundedRectangle(cornerRadius: DesignTokens.Radius.sm))
            }
            .menuStyle(.borderlessButton)

            // Search field
            HStack(spacing: DesignTokens.Spacing.sm) {
                Image(systemName: "magnifyingglass")
                    .font(.system(size: 14))
                    .foregroundColor(isFocused ? .accentColor : .textTertiary)

                TextField(placeholder, text: $text)
                    .textFieldStyle(.plain)
                    .font(.system(size: 14))
                    .focused($isFocused)

                if !text.isEmpty {
                    Button(action: { text = "" }) {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 14))
                            .foregroundColor(.textTertiary)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, DesignTokens.Spacing.md)
            .padding(.vertical, DesignTokens.Spacing.sm)
            .background(Color.backgroundTertiary)
            .clipShape(RoundedRectangle(cornerRadius: DesignTokens.Radius.md))
            .overlay(
                RoundedRectangle(cornerRadius: DesignTokens.Radius.md)
                    .stroke(isFocused ? Color.accentColor : Color.borderSubtle, lineWidth: isFocused ? 2 : 1)
            )
        }
    }

    private var filterIcon: String {
        switch selectedFilter {
        case .all: return "line.3.horizontal.decrease.circle"
        case .name: return "textformat"
        case .group: return "folder"
        }
    }
}
