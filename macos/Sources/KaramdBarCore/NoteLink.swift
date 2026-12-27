import Foundation

/// A web link found in a task's notes.
public struct NoteLink: Equatable, Sendable {
    public let url: URL
    public let label: String

    static let maxLabel = 40

    /// Markdown links and bare http(s) URLs in reading order, one per URL.
    public static func find(in text: String) -> [NoteLink] {
        // Balanced parentheses belong to the URL: https://en.wikipedia.org/wiki/Rust_(fungus)
        let pattern =
            /\[([^\[\]]+)\]\((https?:\/\/(?:[^\s()]|\([^\s()]*\))+)(?:\s+"[^"]*")?\)|https?:\/\/(?:[^\s<>()\[\]"`]|\([^\s<>()]*\))+/
            .ignoresCase()
        var seen = Set<URL>()
        return text.matches(of: pattern).compactMap { m in
            let raw = m.output.2.map(String.init) ?? trimPunctuation(m.output.0)
            guard let url = URL(string: raw), let host = url.host(), !host.isEmpty,
                seen.insert(url).inserted
            else { return nil }
            let named = m.output.1.map(String.init).flatMap { $0.contains("://") ? nil : $0 }
            return NoteLink(url: url, label: shorten(named ?? shortName(url, host: host)))
        }
    }

    private static func trimPunctuation(_ s: Substring) -> String {
        var s = s
        while let c = s.last, ".,;:!?*'".contains(c) { s.removeLast() }
        return String(s)
    }

    /// Host plus the last path part, so two links to one site stay distinct.
    private static func shortName(_ url: URL, host: String) -> String {
        let site = host.hasPrefix("www.") ? String(host.dropFirst(4)) : host
        let parts = url.pathComponents.filter { $0 != "/" }
        guard let last = parts.last else { return site }
        return site + (parts.count > 1 ? "/…/" : "/") + last
    }

    private static func shorten(_ s: String) -> String {
        s.count > maxLabel ? s.prefix(maxLabel - 1) + "…" : s
    }
}
