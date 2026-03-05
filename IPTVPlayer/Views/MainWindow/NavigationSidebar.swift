import SwiftUI

struct NavigationSidebar: View {
    @Binding var selectedSection: SidebarSection
    @ObservedObject var playlistViewModel: PlaylistViewModel
    @ObservedObject var favoritesManager: FavoritesManager
    @Binding var showPlaylistSheet: Bool

    var body: some View {
        VStack(spacing: 0) {
            // Header with playlist button
            headerSection

            Divider()
                .padding(.horizontal, DesignTokens.Spacing.md)

            // Navigation list
            navigationList
        }
        .background(Color.backgroundPrimary)
    }

    // MARK: - Header Section

    private var headerSection: some View {
        VStack(spacing: DesignTokens.Spacing.md) {
            // App branding
            HStack(spacing: DesignTokens.Spacing.sm) {
                Image(systemName: "play.tv.fill")
                    .font(.system(size: 20))
                    .foregroundStyle(Color.brandGradient)

                Text("IPTV Player")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundColor(.textPrimary)

                Spacer()
            }
            .padding(.horizontal, DesignTokens.Spacing.lg)
            .padding(.top, DesignTokens.Spacing.lg)

            // Playlist button
            Button(action: { showPlaylistSheet = true }) {
                HStack(spacing: DesignTokens.Spacing.sm) {
                    ZStack {
                        Circle()
                            .fill(Color.brandGradient.opacity(0.15))
                            .frame(width: 32, height: 32)

                        Image(systemName: playlistViewModel.currentPlaylist != nil ? "arrow.triangle.2.circlepath" : "plus")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(Color.brandGradient)
                    }

                    VStack(alignment: .leading, spacing: 1) {
                        Text(playlistViewModel.currentPlaylist != nil ? "Сменить плейлист" : "Загрузить плейлист")
                            .font(.system(size: 13, weight: .medium))
                            .foregroundColor(.textPrimary)

                        if playlistViewModel.currentPlaylist == nil {
                            Text("M3U, M3U8 форматы")
                                .font(.system(size: 10))
                                .foregroundColor(.textTertiary)
                        }
                    }

                    Spacer()

                    Image(systemName: "chevron.right")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(.textTertiary)
                }
                .padding(DesignTokens.Spacing.md)
                .background(Color.backgroundTertiary)
                .clipShape(RoundedRectangle(cornerRadius: DesignTokens.Radius.md))
                .overlay(
                    RoundedRectangle(cornerRadius: DesignTokens.Radius.md)
                        .stroke(Color.borderSubtle, lineWidth: 1)
                )
            }
            .buttonStyle(PressableButtonStyle())
            .padding(.horizontal, DesignTokens.Spacing.md)
        }
        .padding(.bottom, DesignTokens.Spacing.md)
    }

    // MARK: - Navigation List

    private var navigationList: some View {
        List(selection: $selectedSection) {
            if let playlist = playlistViewModel.currentPlaylist {
                // Main sections
                Section {
                    navigationItem(
                        icon: "list.bullet",
                        title: "Все каналы",
                        badge: playlist.totalChannels,
                        tag: .all,
                        iconColor: .accentColor
                    )

                    navigationItem(
                        icon: "star.fill",
                        title: "Избранное",
                        badge: favoritesManager.favoriteIds.count > 0 ? favoritesManager.favoriteIds.count : nil,
                        tag: .favorites,
                        iconColor: .yellow
                    )

                    navigationItem(
                        icon: "clock.fill",
                        title: "Недавние",
                        badge: nil,
                        tag: .recent,
                        iconColor: .orange
                    )
                } header: {
                    sectionHeader("Каналы")
                }

                // Categories
                if !playlist.groups.isEmpty {
                    Section {
                        ForEach(playlist.groups) { group in
                            categoryItem(group: group)
                        }
                    } header: {
                        sectionHeader("Категории")
                    }
                }
            } else {
                // Empty state
                emptyState
            }
        }
        .listStyle(.sidebar)
        .scrollContentBackground(.hidden)
    }

    // MARK: - Navigation Item

    private func navigationItem(icon: String, title: String, badge: Int?, tag: SidebarSection, iconColor: Color) -> some View {
        HStack(spacing: DesignTokens.Spacing.sm) {
            Image(systemName: icon)
                .font(.system(size: 14))
                .foregroundColor(iconColor)
                .frame(width: 24)

            Text(title)
                .font(.system(size: 13, weight: .medium))

            Spacer()

            if let badge = badge {
                Badge(count: badge, color: iconColor == .yellow ? .yellow : .accentColor)
            }
        }
        .tag(tag)
    }

    // MARK: - Category Item

    private func categoryItem(group: ChannelGroup) -> some View {
        HStack(spacing: DesignTokens.Spacing.sm) {
            Image(systemName: "folder.fill")
                .font(.system(size: 13))
                .foregroundColor(.textTertiary)
                .frame(width: 24)

            Text(group.name)
                .font(.system(size: 13))
                .lineLimit(1)

            Spacer()

            Text("\(group.channelCount)")
                .font(.system(size: 11, weight: .medium))
                .foregroundColor(.textTertiary)
                .padding(.horizontal, 6)
                .padding(.vertical, 2)
                .background(Color.backgroundTertiary)
                .clipShape(Capsule())
        }
        .tag(SidebarSection.group(group))
    }

    // MARK: - Section Header

    private func sectionHeader(_ title: String) -> some View {
        Text(title.uppercased())
            .font(.system(size: 10, weight: .bold))
            .foregroundColor(.textTertiary)
            .tracking(0.5)
    }

    // MARK: - Empty State

    private var emptyState: some View {
        VStack(spacing: DesignTokens.Spacing.lg) {
            Image(systemName: "tv.slash")
                .font(.system(size: 32, weight: .light))
                .foregroundStyle(Color.brandGradient.opacity(0.5))

            VStack(spacing: DesignTokens.Spacing.xs) {
                Text("Нет плейлиста")
                    .font(.system(size: 14, weight: .medium))
                    .foregroundColor(.textSecondary)

                Text("Загрузите плейлист для начала")
                    .font(.system(size: 12))
                    .foregroundColor(.textTertiary)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, DesignTokens.Spacing.xxxl)
    }
}
