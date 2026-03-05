import SwiftUI

struct PlaylistHistoryView: View {
    let history: [PlaylistHistoryItem]
    let onSelect: (PlaylistHistoryItem) -> Void

    var body: some View {
        ForEach(history) { item in
            Button(action: {
                onSelect(item)
            }) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(item.name)
                        .font(.caption)
                        .lineLimit(1)

                    HStack {
                        Text("\(item.channelCount) каналов")
                            .font(.caption2)
                            .foregroundColor(.secondary)

                        Spacer()

                        Text(item.lastUsed, style: .relative)
                            .font(.caption2)
                            .foregroundColor(.secondary)
                    }
                }
            }
            .buttonStyle(.plain)
        }
    }
}
