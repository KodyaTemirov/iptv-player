import SwiftUI
import AVKit
import AppKit
import VLCKitSPM

// MARK: - Key Event Handler

struct KeyEventHandlerView: NSViewRepresentable {
    var onKeyEvent: (NSEvent) -> Void

    func makeNSView(context: Context) -> KeyEventNSView {
        let view = KeyEventNSView()
        view.onKeyEvent = onKeyEvent
        return view
    }

    func updateNSView(_ nsView: KeyEventNSView, context: Context) {
        nsView.onKeyEvent = onKeyEvent
    }
}

class KeyEventNSView: NSView {
    var onKeyEvent: ((NSEvent) -> Void)?

    override var acceptsFirstResponder: Bool { true }

    override func keyDown(with event: NSEvent) {
        onKeyEvent?(event)
    }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        window?.makeFirstResponder(self)
    }
}

// MARK: - Player Control Button with Hover

struct PlayerControlButton: View {
    let icon: String
    var size: CGFloat = 48
    var iconSize: CGFloat = 22
    var isEnabled: Bool = true
    let action: () -> Void

    @State private var isHovered = false

    var body: some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.system(size: iconSize))
                .foregroundColor(isEnabled ? .white : .white.opacity(0.25))
                .frame(width: size, height: size)
                .background {
                    ZStack {
                        Circle()
                            .fill(.ultraThinMaterial)

                        Circle()
                            .fill(
                                RadialGradient(
                                    colors: [
                                        Color.white.opacity(isHovered ? 0.35 : 0.25),
                                        Color.white.opacity(isHovered ? 0.15 : 0.08)
                                    ],
                                    center: .topLeading,
                                    startRadius: 0,
                                    endRadius: size / 2
                                )
                            )
                    }
                }
                .overlay(
                    Circle()
                        .stroke(
                            LinearGradient(
                                colors: [
                                    Color.white.opacity(isHovered ? 0.8 : 0.6),
                                    Color.white.opacity(isHovered ? 0.3 : 0.1)
                                ],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            lineWidth: isHovered ? 1 : 0.5
                        )
                )
                .shadow(color: Color.black.opacity(isHovered ? 0.35 : 0.25), radius: isHovered ? 14 : 10, x: 0, y: isHovered ? 7 : 5)
                .scaleEffect(isHovered ? 1.08 : 1.0)
        }
        .buttonStyle(.plain)
        .disabled(!isEnabled)
        .opacity(isEnabled ? 1 : 0.5)
        .onHover { hovering in
            withAnimation(.easeOut(duration: 0.15)) {
                isHovered = hovering && isEnabled
            }
        }
    }
}

// MARK: - Clean Player View

struct CleanPlayerViewRepresentable: NSViewRepresentable {
    let player: AVPlayer

    func makeNSView(context: Context) -> AVPlayerView {
        let view = AVPlayerView()
        view.player = player
        view.controlsStyle = .none
        view.showsFullScreenToggleButton = false
        view.allowsPictureInPicturePlayback = true
        return view
    }

    func updateNSView(_ nsView: AVPlayerView, context: Context) {
        if nsView.player !== player {
            nsView.player = player
        }
    }
}

// MARK: - Fullscreen Right Sidebar (Categories + Channels)

struct FullscreenRightSidebar: View {
    let channels: [Channel]
    let groups: [ChannelGroup]
    let favoritesCount: Int
    let selectedSection: SidebarSection
    let currentChannel: Channel?
    let onChannelSelect: (Channel) -> Void
    let onSectionSelect: (SidebarSection) -> Void
    let onClose: () -> Void

    @State private var searchText = ""
    @State private var hoveredChannelId: UUID?
    @State private var hoveredSection: SidebarSection?
    @State private var showCategories = false

    private var filteredChannels: [Channel] {
        if searchText.isEmpty {
            return channels
        }
        return channels.filter { $0.name.localizedCaseInsensitiveContains(searchText) }
    }

    private var currentIndex: Int? {
        guard let current = currentChannel else { return nil }
        return channels.firstIndex(where: { $0.id == current.id })
    }

    private var sectionTitle: String {
        switch selectedSection {
        case .all: return "Все каналы"
        case .favorites: return "Избранное"
        case .recent: return "Недавние"
        case .group(let group): return group.name
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                // Category selector button
                Button(action: {
                    withAnimation(.easeInOut(duration: 0.2)) {
                        showCategories.toggle()
                    }
                }) {
                    HStack(spacing: 8) {
                        Image(systemName: "folder.fill")
                            .font(.system(size: 12))
                        Text(sectionTitle)
                            .font(.system(size: 14, weight: .semibold))
                            .lineLimit(1)
                        Image(systemName: showCategories ? "chevron.up" : "chevron.down")
                            .font(.system(size: 10, weight: .bold))
                    }
                    .foregroundColor(.white)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(Color.white.opacity(0.1))
                    .clipShape(RoundedRectangle(cornerRadius: 8))
                }
                .buttonStyle(.plain)

                Spacer()

                if let index = currentIndex {
                    Text("\(index + 1)/\(channels.count)")
                        .font(.system(size: 11, weight: .medium, design: .monospaced))
                        .foregroundColor(.white.opacity(0.5))
                }

                Button(action: onClose) {
                    Image(systemName: "xmark")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundColor(.white.opacity(0.7))
                        .frame(width: 26, height: 26)
                        .background(Circle().fill(Color.white.opacity(0.1)))
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 10)

            // Categories dropdown
            if showCategories {
                VStack(spacing: 2) {
                    // Main sections
                    categorySectionItem(icon: "list.bullet", title: "Все каналы", section: .all, iconColor: .accentColor)
                    categorySectionItem(icon: "star.fill", title: "Избранное", section: .favorites, iconColor: .yellow, badge: favoritesCount)
                    categorySectionItem(icon: "clock.fill", title: "Недавние", section: .recent, iconColor: .orange)

                    if !groups.isEmpty {
                        Rectangle()
                            .fill(Color.white.opacity(0.1))
                            .frame(height: 1)
                            .padding(.vertical, 6)

                        ScrollView {
                            LazyVStack(spacing: 2) {
                                ForEach(groups) { group in
                                    categoryGroupItem(group: group)
                                }
                            }
                        }
                        .frame(maxHeight: 200)
                    }
                }
                .padding(.horizontal, 8)
                .padding(.bottom, 8)
                .transition(.opacity.combined(with: .move(edge: .top)))
            }

            // Divider
            Rectangle()
                .fill(Color.white.opacity(0.1))
                .frame(height: 1)

            // Search field
            HStack(spacing: 8) {
                Image(systemName: "magnifyingglass")
                    .font(.system(size: 12))
                    .foregroundColor(.white.opacity(0.4))

                TextField("Поиск...", text: $searchText)
                    .textFieldStyle(.plain)
                    .font(.system(size: 13))
                    .foregroundColor(.white)

                if !searchText.isEmpty {
                    Button(action: { searchText = "" }) {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 12))
                            .foregroundColor(.white.opacity(0.4))
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 8)
            .background(Color.white.opacity(0.06))

            // Channel list
            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(spacing: 1) {
                        ForEach(Array(filteredChannels.enumerated()), id: \.element.id) { index, channel in
                            channelRow(channel: channel, index: index)
                                .id(channel.id)
                        }
                    }
                    .padding(.vertical, 4)
                }
                .onAppear {
                    if let current = currentChannel {
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                            withAnimation {
                                proxy.scrollTo(current.id, anchor: .center)
                            }
                        }
                    }
                }
                .onChange(of: currentChannel?.id) { newId in
                    if let id = newId {
                        withAnimation {
                            proxy.scrollTo(id, anchor: .center)
                        }
                    }
                }
            }
        }
        .background(
            ZStack {
                Color.black.opacity(0.92)
                LinearGradient(
                    colors: [Color.white.opacity(0.05), Color.clear],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            }
        )
        .overlay(
            Rectangle()
                .fill(Color.white.opacity(0.1))
                .frame(width: 1),
            alignment: .leading
        )
    }

    private func categorySectionItem(icon: String, title: String, section: SidebarSection, iconColor: Color, badge: Int = 0) -> some View {
        let isSelected = selectedSection == section
        let isHovered = hoveredSection == section

        return Button(action: {
            onSectionSelect(section)
            withAnimation { showCategories = false }
        }) {
            HStack(spacing: 10) {
                Image(systemName: icon)
                    .font(.system(size: 12))
                    .foregroundColor(iconColor)
                    .frame(width: 20)

                Text(title)
                    .font(.system(size: 12, weight: isSelected ? .semibold : .medium))
                    .foregroundColor(.white)

                Spacer()

                if badge > 0 {
                    Text("\(badge)")
                        .font(.system(size: 9, weight: .bold))
                        .foregroundColor(.white)
                        .padding(.horizontal, 5)
                        .padding(.vertical, 2)
                        .background(Capsule().fill(iconColor))
                }

                if isSelected {
                    Image(systemName: "checkmark")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundColor(.accentColor)
                }
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 8)
            .background(
                RoundedRectangle(cornerRadius: 6)
                    .fill(isHovered ? Color.white.opacity(0.08) : Color.clear)
            )
        }
        .buttonStyle(.plain)
        .onHover { hovering in
            hoveredSection = hovering ? section : nil
        }
    }

    private func categoryGroupItem(group: ChannelGroup) -> some View {
        let section = SidebarSection.group(group)
        let isSelected = selectedSection == section
        let isHovered = hoveredSection == section

        return Button(action: {
            onSectionSelect(section)
            withAnimation { showCategories = false }
        }) {
            HStack(spacing: 10) {
                Image(systemName: "folder.fill")
                    .font(.system(size: 11))
                    .foregroundColor(.white.opacity(0.4))
                    .frame(width: 20)

                Text(group.name)
                    .font(.system(size: 12, weight: isSelected ? .semibold : .medium))
                    .foregroundColor(.white)
                    .lineLimit(1)

                Spacer()

                Text("\(group.channelCount)")
                    .font(.system(size: 10))
                    .foregroundColor(.white.opacity(0.4))

                if isSelected {
                    Image(systemName: "checkmark")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundColor(.accentColor)
                }
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(
                RoundedRectangle(cornerRadius: 6)
                    .fill(isHovered ? Color.white.opacity(0.08) : Color.clear)
            )
        }
        .buttonStyle(.plain)
        .onHover { hovering in
            hoveredSection = hovering ? section : nil
        }
    }

    private func channelRow(channel: Channel, index: Int) -> some View {
        let isSelected = currentChannel?.id == channel.id
        let isHovered = hoveredChannelId == channel.id

        return Button(action: {
            onChannelSelect(channel)
        }) {
            HStack(spacing: 10) {
                // Number
                Text("\(index + 1)")
                    .font(.system(size: 10, weight: .medium, design: .monospaced))
                    .foregroundColor(isSelected ? .white : .white.opacity(0.3))
                    .frame(width: 24, alignment: .trailing)

                // Logo
                CachedAsyncImage(url: channel.logoURL) {
                    Image(systemName: "tv")
                        .font(.system(size: 12))
                        .foregroundColor(.white.opacity(0.3))
                }
                .frame(width: 36, height: 36)
                .background(Color.white.opacity(0.05))
                .clipShape(RoundedRectangle(cornerRadius: 6))

                // Info
                VStack(alignment: .leading, spacing: 1) {
                    Text(channel.name)
                        .font(.system(size: 12, weight: isSelected ? .semibold : .medium))
                        .foregroundColor(.white)
                        .lineLimit(1)

                    Text(channel.groupTitle)
                        .font(.system(size: 10))
                        .foregroundColor(.white.opacity(0.35))
                        .lineLimit(1)
                }

                Spacer()

                if isSelected {
                    AnimatedEqualizer()
                        .frame(width: 14, height: 10)
                }
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 6)
            .background(
                RoundedRectangle(cornerRadius: 8)
                    .fill(
                        isSelected
                            ? Color.accentColor.opacity(0.25)
                            : (isHovered ? Color.white.opacity(0.06) : Color.clear)
                    )
            )
            .padding(.horizontal, 4)
        }
        .buttonStyle(.plain)
        .onHover { hovering in
            hoveredChannelId = hovering ? channel.id : nil
        }
    }
}

// MARK: - Video Player View

struct VideoPlayerView: View {
    @ObservedObject var viewModel: PlayerViewModel
    @ObservedObject var epgService: EPGService
    var channels: [Channel] = []
    var groups: [ChannelGroup] = []
    var favoritesCount: Int = 0
    var selectedSection: SidebarSection = .all
    var showChannelListButton: Bool = false
    var isChannelListVisible: Bool = true
    var onChannelSelect: ((Channel) -> Void)?
    var onSectionSelect: ((SidebarSection) -> Void)?
    var onToggleChannelList: (() -> Void)?

    @State private var showControls = true
    @State private var hideControlsTask: Task<Void, Never>?
    @State private var vlcIsPlaying = false

    private var currentIndex: Int? {
        guard let current = viewModel.currentChannel else { return nil }
        return channels.firstIndex(where: { $0.id == current.id })
    }

    private var previousChannel: Channel? {
        guard let index = currentIndex, index > 0 else { return nil }
        return channels[index - 1]
    }

    private var nextChannel: Channel? {
        guard let index = currentIndex, index < channels.count - 1 else { return nil }
        return channels[index + 1]
    }

    var body: some View {
        GeometryReader { geometry in
            ZStack {
                Color.black

                if let channel = viewModel.currentChannel {
                    // Use VLC for all streams (better HEVC/4K support)
                    VLCPlayerViewRepresentable(
                        url: channel.streamURL,
                        isPlaying: $vlcIsPlaying,
                        onReady: {
                            viewModel.isPlaying = true
                        },
                        onError: { error in
                            viewModel.errorMessage = error
                            viewModel.isPlaying = false
                        }
                    )

                    playerOverlay(geometry: geometry)
                } else {
                    placeholderView
                }

                if viewModel.currentChannel != nil, let error = viewModel.errorMessage {
                    errorOverlay(error: error)
                }
            }
        }
        .onChange(of: viewModel.isPlaying) { newValue in
            vlcIsPlaying = newValue
        }
        .onHover { hovering in
            if hovering {
                showControls = true
                scheduleHideControls()
            }
        }
        .onTapGesture(count: 2) {
            toggleFullscreen()
        }
        .onTapGesture {
            showControls.toggle()
            if showControls {
                scheduleHideControls()
            }
        }
    }

    // MARK: - Player Overlay

    private func playerOverlay(geometry: GeometryProxy) -> some View {
        ZStack {
            if showControls {
                VStack {
                    LinearGradient(
                        colors: [Color.black.opacity(0.7), Color.clear],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                    .frame(height: 80)

                    Spacer()

                    LinearGradient(
                        colors: [Color.clear, Color.black.opacity(0.7)],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                    .frame(height: 100)
                }
            }

            VStack(spacing: 0) {
                if showControls {
                    topBar
                }

                Spacer()

                if showControls {
                    centerControls
                }

                Spacer()

                if showControls {
                    bottomBar
                }
            }
        }
        .animation(.easeInOut(duration: 0.2), value: showControls)
    }

    // MARK: - Top Bar

    private var topBar: some View {
        HStack(spacing: 12) {
            if let channel = viewModel.currentChannel {
                CachedAsyncImage(url: channel.logoURL) {
                    Image(systemName: "tv.fill")
                        .font(.system(size: 14))
                        .foregroundColor(.white.opacity(0.6))
                }
                .frame(width: 40, height: 40)
                .liquidGlass(cornerRadius: 10)

                VStack(alignment: .leading, spacing: 2) {
                    Text(channel.name)
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundColor(.white)
                        .lineLimit(1)

                    // Show EPG program or category
                    if let program = epgService.currentProgram(for: channel) {
                        HStack(spacing: 6) {
                            Text(program.title)
                                .font(.system(size: 11, weight: .medium))
                                .foregroundColor(.white.opacity(0.7))
                                .lineLimit(1)

                            Text("•")
                                .foregroundColor(.white.opacity(0.4))

                            Text(program.timeRangeString)
                                .font(.system(size: 10))
                                .foregroundColor(.white.opacity(0.5))
                        }
                    } else {
                        Text(channel.groupTitle)
                            .font(.system(size: 11))
                            .foregroundColor(.white.opacity(0.5))
                            .lineLimit(1)
                    }
                }
            }

            Spacer()

            if viewModel.isPlaying {
                liveBadge
            }

            // Toggle channel list button (only in fullscreen)
            if showChannelListButton {
                PlayerControlButton(
                    icon: isChannelListVisible ? "sidebar.right" : "sidebar.left",
                    size: 36,
                    iconSize: 13,
                    isEnabled: true,
                    action: {
                        onToggleChannelList?()
                    }
                )
                .help(isChannelListVisible ? "Скрыть панель" : "Показать панель")
            }

            // Fullscreen button
            PlayerControlButton(
                icon: "arrow.up.left.and.arrow.down.right",
                size: 36,
                iconSize: 13,
                isEnabled: true,
                action: { toggleFullscreen() }
            )
            .help("Полноэкранный режим")
        }
        .padding(.horizontal, 16)
        .padding(.top, 12)
    }

    private var liveBadge: some View {
        HStack(spacing: 5) {
            PulsingDot(color: .red)
            Text("LIVE")
                .font(.system(size: 10, weight: .bold))
                .foregroundColor(.white)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .background {
            Capsule()
                .fill(.ultraThinMaterial)
            Capsule()
                .fill(Color.red.opacity(0.3))
        }
        .overlay(
            Capsule()
                .stroke(Color.red.opacity(0.5), lineWidth: 0.5)
        )
    }

    // MARK: - Center Controls

    private var centerControls: some View {
        HStack(spacing: 36) {
            PlayerControlButton(
                icon: "backward.fill",
                size: 48,
                iconSize: 22,
                isEnabled: previousChannel != nil,
                action: { goToPrevious() }
            )

            PlayerControlButton(
                icon: viewModel.isPlaying ? "pause.fill" : "play.fill",
                size: 72,
                iconSize: 28,
                isEnabled: true,
                action: { viewModel.togglePlayPause() }
            )

            PlayerControlButton(
                icon: "forward.fill",
                size: 48,
                iconSize: 22,
                isEnabled: nextChannel != nil,
                action: { goToNext() }
            )
        }
    }

    // MARK: - Bottom Bar

    private var bottomBar: some View {
        HStack(spacing: 12) {
            // Previous preview
            if let prev = previousChannel {
                miniPreview(channel: prev, direction: .previous)
            }

            Spacer()

            // Position
            if let index = currentIndex {
                Text("\(index + 1)/\(channels.count)")
                    .font(.system(size: 11, weight: .medium, design: .monospaced))
                    .foregroundColor(.white)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .liquidGlass(cornerRadius: 12)
            }

            Spacer()

            // Next preview
            if let next = nextChannel {
                miniPreview(channel: next, direction: .next)
            }
        }
        .padding(.horizontal, 16)
        .padding(.bottom, 12)
    }

    private func miniPreview(channel: Channel, direction: NavigationDirection) -> some View {
        Button(action: {
            direction == .previous ? goToPrevious() : goToNext()
        }) {
            HStack(spacing: 8) {
                if direction == .previous {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundColor(.white.opacity(0.6))
                }

                CachedAsyncImage(url: channel.logoURL) {
                    Image(systemName: "tv")
                        .font(.system(size: 12))
                        .foregroundColor(.white.opacity(0.5))
                }
                .frame(width: 30, height: 30)
                .liquidGlass(cornerRadius: 6)

                Text(channel.name)
                    .font(.system(size: 11, weight: .medium))
                    .foregroundColor(.white)
                    .lineLimit(1)
                    .frame(maxWidth: 100, alignment: direction == .previous ? .trailing : .leading)

                if direction == .next {
                    Image(systemName: "chevron.right")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundColor(.white.opacity(0.6))
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .liquidGlass(cornerRadius: 12)
        }
        .buttonStyle(PressableButtonStyle())
    }

    // MARK: - Placeholder

    private var placeholderView: some View {
        VStack(spacing: 24) {
            ZStack {
                Circle()
                    .fill(.ultraThinMaterial)
                    .frame(width: 110, height: 110)

                Circle()
                    .fill(
                        RadialGradient(
                            colors: [Color.accentGradientStart.opacity(0.3), Color.clear],
                            center: .center,
                            startRadius: 0,
                            endRadius: 55
                        )
                    )
                    .frame(width: 110, height: 110)

                Circle()
                    .stroke(
                        LinearGradient(
                            colors: [Color.white.opacity(0.4), Color.white.opacity(0.1)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 1
                    )
                    .frame(width: 110, height: 110)

                Image(systemName: "play.tv.fill")
                    .font(.system(size: 40, weight: .light))
                    .foregroundStyle(Color.brandGradient)
            }

            VStack(spacing: 8) {
                Text("Выберите канал")
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundColor(.white)

                Text("из списка для просмотра")
                    .font(.system(size: 14))
                    .foregroundColor(.white.opacity(0.5))
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    // MARK: - Error Overlay

    private func errorOverlay(error: String) -> some View {
        VStack(spacing: 16) {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.system(size: 36))
                .foregroundColor(.errorColor)

            Text(error)
                .font(.system(size: 14))
                .foregroundColor(.white.opacity(0.7))
                .multilineTextAlignment(.center)

            if let channel = viewModel.currentChannel {
                Button(action: { viewModel.play(channel: channel) }) {
                    HStack(spacing: 6) {
                        Image(systemName: "arrow.clockwise")
                        Text("Повторить")
                    }
                    .font(.system(size: 13, weight: .medium))
                    .foregroundColor(.white)
                    .padding(.horizontal, 20)
                    .padding(.vertical, 10)
                }
                .buttonStyle(PressableButtonStyle())
                .liquidGlass(cornerRadius: 12)
            }
        }
        .padding(28)
        .liquidGlass(cornerRadius: 20)
    }

    // MARK: - Navigation

    private enum NavigationDirection {
        case previous, next
    }

    private func goToPrevious() {
        if let prev = previousChannel {
            onChannelSelect?(prev)
        }
    }

    private func goToNext() {
        if let next = nextChannel {
            onChannelSelect?(next)
        }
    }

    private func toggleFullscreen() {
        if let window = NSApplication.shared.keyWindow {
            window.toggleFullScreen(nil)
        }
    }

    private func scheduleHideControls() {
        hideControlsTask?.cancel()
        hideControlsTask = Task {
            try? await Task.sleep(nanoseconds: 3_500_000_000)
            if !Task.isCancelled {
                showControls = false
            }
        }
    }
}

