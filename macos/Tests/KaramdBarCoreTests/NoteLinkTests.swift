import Testing

@testable import KaramdBarCore

@Suite struct NoteLinkTests {
    private func urls(_ s: String) -> [String] { NoteLink.find(in: s).map(\.url.absoluteString) }
    private func labels(_ s: String) -> [String] { NoteLink.find(in: s).map(\.label) }

    @Test func findsMarkdownAndBareLinksInOrder() {
        let text = "See https://a.example/x, then [the doc](https://b.example/y \"Title\").\n- <http://c.example>"
        #expect(urls(text) == ["https://a.example/x", "https://b.example/y", "http://c.example"])
        #expect(labels(text) == ["a.example/x", "the doc", "c.example"])
    }

    @Test func leavesSurroundingPunctuationOut() {
        #expect(
            urls("(https://a.example/x). **https://b.example/y**!")
                == ["https://a.example/x", "https://b.example/y"])
    }

    @Test func keepsBalancedParentheses() {
        let u = "https://en.wikipedia.org/wiki/Rust_(fungus)"
        #expect(urls("(\(u))") == [u])
        #expect(urls("[rust](\(u))") == [u])
    }

    @Test func listsEachURLOnce() {
        #expect(urls("[a](https://a.example/x) https://a.example/x") == ["https://a.example/x"])
    }

    @Test func ignoresTextWithoutWebLinks() {
        #expect(urls("plain [[Klaus]] [x](file:///etc/hosts) mailto:a@b.example https://.") == [])
    }

    @Test func shortensLabels() {
        #expect(labels("https://www.gitlab.example/g/p/-/issues/12?a=b") == ["gitlab.example/…/12"])
        #expect(labels("[https://a.example/x](https://a.example/x)") == ["a.example/x"])
        let long = labels("[\(String(repeating: "x", count: 60))](https://a.example)")
        #expect(long == [String(repeating: "x", count: 39) + "…"])
    }
}
