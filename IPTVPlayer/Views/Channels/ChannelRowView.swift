import SwiftUI

struct ChannelRowView: View {
    let channel: Channel
    let isPlaying: Bool
    let isFavorite: Bool
    var currentProgram: EPGProgram?
    let onPlay: () -> Void
    let onFavorite: () -> Void

    @State private var isHovered = false
    @State private var favoriteScale: CGFloat = 1.0

    var body: some View {
        HStack(spacing: DesignTokens.Spacing.md) {
            // Channel logo with gradient border when playing
            channelLogo

            // Channel info
            channelInfo

            Spacer()

            // Favorite button
            favoriteButton

            // Playing indicator
            if isPlaying {
                playingIndicator
            }
        }
        .padding(.vertical, DesignTokens.Spacing.sm)
        .padding(.horizontal, DesignTokens.Spacing.md)
        .background(rowBackground)
        .clipShape(RoundedRectangle(cornerRadius: DesignTokens.Radius.md))
        .overlay(
            RoundedRectangle(cornerRadius: DesignTokens.Radius.md)
                .stroke(
                    isPlaying ? Color.accentColor.opacity(0.4) : Color.clear,
                    lineWidth: 1.5
                )
        )
        .contentShape(Rectangle())
        .onTapGesture(perform: onPlay)
        .onHover { hovering in
            withAnimation(DesignTokens.Animation.fast) {
                isHovered = hovering
            }
        }
        .animation(DesignTokens.Animation.fast, value: isPlaying)
        .animation(DesignTokens.Animation.fast, value: isHovered)
    }

    // MARK: - Row Background

    private var rowBackground: some View {
        Group {
            if isPlaying {
                LinearGradient(
                    colors: [
                        Color.accentColor.opacity(0.15),
                        Color.accentColor.opacity(0.08)
                    ],
                    startPoint: .leading,
                    endPoint: .trailing
                )
            } else if isHovered {
                Color.backgroundTertiary
            } else {
                Color.clear
            }
        }
    }

    // MARK: - Channel Logo

    private var channelLogo: some View {
        ZStack {
            // Glow effect when playing
            if isPlaying {
                Circle()
                    .fill(Color.accentColor.opacity(0.2))
                    .frame(width: 48, height: 48)
                    .blur(radius: 8)
            }

            CachedAsyncImage(url: channel.logoURL) {
                defaultLogo
            }
            .frame(width: 44, height: 44)
            .background(
                LinearGradient(
                    colors: [Color.gray.opacity(0.15), Color.gray.opacity(0.08)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            )
            .clipShape(RoundedRectangle(cornerRadius: DesignTokens.Radius.md))
            .overlay(
                RoundedRectangle(cornerRadius: DesignTokens.Radius.md)
                    .stroke(
                        isPlaying
                            ? Color.accentColor.opacity(0.5)
                            : Color.borderSubtle,
                        lineWidth: 1
                    )
            )
        }
    }

    private var defaultLogo: some View {
        Image(systemName: "tv")
            .font(.system(size: 18, weight: .light))
            .foregroundColor(.textTertiary)
    }

    // MARK: - Channel Info

    private var channelInfo: some View {
        VStack(alignment: .leading, spacing: DesignTokens.Spacing.xxs) {
            Text(channel.name)
                .font(.system(size: 14, weight: isPlaying ? .semibold : .medium))
                .foregroundColor(isPlaying ? .accentColor : .textPrimary)
                .lineLimit(1)

            if let program = currentProgram {
                // Show current program
                HStack(spacing: DesignTokens.Spacing.xs) {
                    Text(program.title)
                        .font(.system(size: 11, weight: .medium))
                        .foregroundColor(.textSecondary)
                        .lineLimit(1)

                    Text("•")
                        .foregroundColor(.textTertiary)

                    Text(program.timeRangeString)
                        .font(.system(size: 10))
                        .foregroundColor(.textTertiary)
                }
            } else {
                // Show category
                HStack(spacing: DesignTokens.Spacing.xs) {
                    Text(channel.groupTitle)
                        .font(.system(size: 11, weight: .medium))
                        .foregroundColor(.textTertiary)
                        .lineLimit(1)
                }
            }
        }
    }

    // MARK: - Favorite Button

    private var favoriteButton: some View {
        Button(action: {
            // Haptic-like animation
            withAnimation(DesignTokens.Animation.bouncy) {
                favoriteScale = 1.4
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                withAnimation(DesignTokens.Animation.bouncy) {
                    favoriteScale = 1.0
                }
            }
            onFavorite()
        }) {
            ZStack {
                // Glow for favorites
                if isFavorite {
                    Circle()
                        .fill(Color.yellow.opacity(0.2))
                        .frame(width: 32, height: 32)
                        .blur(radius: 4)
                }

                Image(systemName: isFavorite ? "star.fill" : "star")
                    .font(.system(size: 14, weight: .medium))
                    .foregroundColor(isFavorite ? .yellow : .textTertiary)
                    .scaleEffect(favoriteScale)
            }
            .frame(width: 32, height: 32)
        }
        .buttonStyle(.plain)
        .opacity(isHovered || isFavorite ? 1 : 0.4)
    }

    // MARK: - Playing Indicator

    private var playingIndicator: some View {
        HStack(spacing: DesignTokens.Spacing.xs) {
            AnimatedEqualizer()
        }
        .padding(.horizontal, DesignTokens.Spacing.sm)
        .padding(.vertical, DesignTokens.Spacing.xs)
        .background(Color.accentColor.opacity(0.15))
        .clipShape(Capsule())
    }
}

// MARK: - Channel Card Style (Alternative Grid View)

struct ChannelCardView: View {
    let channel: Channel
    let isPlaying: Bool
    let isFavorite: Bool
    let onPlay: () -> Void
    let onFavorite: () -> Void

    @State private var isHovered = false

    var body: some View {
        VStack(spacing: DesignTokens.Spacing.sm) {
            // Logo
            ZStack(alignment: .topTrailing) {
                CachedAsyncImage(url: channel.logoURL) {
                    Image(systemName: "tv")
                        .font(.system(size: 32, weight: .light))
                        .foregroundColor(.textTertiary)
                }
                .frame(width: 80, height: 80)
                .background(Color.backgroundTertiary)
                .clipShape(RoundedRectangle(cornerRadius: DesignTokens.Radius.lg))

                // Favorite indicator
                if isFavorite {
                    Image(systemName: "star.fill")
                        .font(.system(size: 12))
                        .foregroundColor(.yellow)
                        .padding(6)
                        .background(Color.black.opacity(0.5))
                        .clipShape(Circle())
                        .offset(x: 4, y: -4)
                }
            }

            // Info
            VStack(spacing: 2) {
                Text(channel.name)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(.textPrimary)
                    .lineLimit(2)
                    .multilineTextAlignment(.center)

                Text(channel.groupTitle)
                    .font(.system(size: 10))
                    .foregroundColor(.textTertiary)
                    .lineLimit(1)
            }
        }
        .frame(width: 120)
        .padding(DesignTokens.Spacing.md)
        .background(
            RoundedRectangle(cornerRadius: DesignTokens.Radius.lg)
                .fill(isPlaying ? Color.accentColor.opacity(0.1) : (isHovered ? Color.backgroundTertiary : Color.clear))
        )
        .overlay(
            RoundedRectangle(cornerRadius: DesignTokens.Radius.lg)
                .stroke(isPlaying ? Color.accentColor.opacity(0.3) : Color.clear, lineWidth: 1.5)
        )
        .contentShape(Rectangle())
        .onTapGesture(perform: onPlay)
        .onHover { hovering in
            withAnimation(DesignTokens.Animation.fast) {
                isHovered = hovering
            }
        }
        .contextMenu {
            Button(action: onFavorite) {
                Label(
                    isFavorite ? "Удалить из избранного" : "В избранное",
                    systemImage: isFavorite ? "star.slash" : "star"
                )
            }
        }
    }
}
