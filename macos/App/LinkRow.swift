import KaramdBarCore
import SwiftUI

/// One chip per link in the notes; a click opens it in the default browser.
struct LinkRow: View {
    @Environment(\.openURL) private var openURL
    let links: [NoteLink]

    private static let maxChips = 8

    var body: some View {
        FlowLayout(spacing: 6) {
            ForEach(links.prefix(Self.maxChips), id: \.url) { l in
                Button {
                    openURL(l.url)
                } label: {
                    Chip(icon: "link", text: l.label, tint: .accentColor)
                }
                .buttonStyle(.plain)
                .help(l.url.absoluteString)
            }
            if links.count > Self.maxChips {
                Menu {
                    ForEach(links.dropFirst(Self.maxChips), id: \.url) { l in
                        Button(l.label) { openURL(l.url) }
                    }
                } label: {
                    Chip(icon: "ellipsis", text: "\(links.count - Self.maxChips) more")
                }
                .chipMenu()
            }
        }
    }
}

/// Left-aligned rows that wrap at the available width.
struct FlowLayout: Layout {
    let spacing: CGFloat

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        arrange(subviews, width: proposal.width ?? .infinity).size
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        for (view, p) in zip(subviews, arrange(subviews, width: bounds.width).points) {
            view.place(at: CGPoint(x: bounds.minX + p.x, y: bounds.minY + p.y), proposal: .unspecified)
        }
    }

    private func arrange(_ subviews: Subviews, width: CGFloat) -> (points: [CGPoint], size: CGSize) {
        var points: [CGPoint] = []
        var x: CGFloat = 0
        var y: CGFloat = 0
        var rowHeight: CGFloat = 0
        var maxX: CGFloat = 0
        for view in subviews {
            let size = view.sizeThatFits(.unspecified)
            if x > 0, x + size.width > width {
                x = 0
                y += rowHeight + spacing
                rowHeight = 0
            }
            points.append(CGPoint(x: x, y: y))
            maxX = max(maxX, x + size.width)
            x += size.width + spacing
            rowHeight = max(rowHeight, size.height)
        }
        return (points, CGSize(width: maxX, height: y + rowHeight))
    }
}
