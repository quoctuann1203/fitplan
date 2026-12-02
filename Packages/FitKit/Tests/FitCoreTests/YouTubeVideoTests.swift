import Foundation
import Testing

@testable import FitCore

@Suite("YouTubeVideo")
struct YouTubeVideoTests {
    @Test(arguments: [
        "l83R5PblSMA",
        "https://www.youtube.com/watch?v=l83R5PblSMA",
        "https://m.youtube.com/watch?v=l83R5PblSMA&feature=share",
        "youtube.com/watch?v=l83R5PblSMA",
        "https://youtu.be/l83R5PblSMA",
        "https://youtu.be/l83R5PblSMA?si=abc123",
        "https://www.youtube.com/shorts/l83R5PblSMA",
        "https://www.youtube.com/embed/l83R5PblSMA",
        "https://www.youtube-nocookie.com/embed/l83R5PblSMA",
        "https://www.youtube.com/live/l83R5PblSMA",
        "  https://youtu.be/l83R5PblSMA \n",
    ])
    func parsesID(_ link: String) {
        #expect(YouTubeVideo(link: link)?.id == "l83R5PblSMA")
    }

    @Test(arguments: [
        "",
        "l83R5PblSM",  // 10 characters
        "l83R5PblSMA1",  // 12 characters
        "l83R5Pbl$MA",
        "https://vimeo.com/l83R5PblSMA",
        "https://www.youtube.com/channel/UC1234567890",
        "https://www.youtube.com/watch?list=PL123",
        "https://evil-youtube.com/watch?v=l83R5PblSMA",
    ])
    func rejectsInvalid(_ link: String) {
        #expect(YouTubeVideo(link: link) == nil)
    }

    @Test(arguments: [
        ("https://youtu.be/l83R5PblSMA?t=90", 90),
        ("https://youtu.be/l83R5PblSMA?t=90s", 90),
        ("https://youtu.be/l83R5PblSMA?t=1m30s", 90),
        ("https://www.youtube.com/watch?v=l83R5PblSMA&t=1h2m3s", 3723),
        ("https://www.youtube.com/embed/l83R5PblSMA?start=12", 12),
    ])
    func readsStartTime(_ link: String, _ seconds: Int) {
        #expect(YouTubeVideo(link: link)?.startSeconds == seconds)
    }

    @Test func zeroStartIsDropped() {
        #expect(YouTubeVideo(link: "https://youtu.be/l83R5PblSMA?t=0")?.startSeconds == nil)
    }

    @Test func malformedStartIsIgnored() {
        let video = YouTubeVideo(link: "https://youtu.be/l83R5PblSMA?t=abc")
        #expect(video?.id == "l83R5PblSMA")
        #expect(video?.startSeconds == nil)
    }

    @Test func endMustBeAfterStart() {
        #expect(YouTubeVideo(id: "l83R5PblSMA", startSeconds: 30, endSeconds: 30) == nil)
        #expect(YouTubeVideo(id: "l83R5PblSMA", startSeconds: 30, endSeconds: 20) == nil)
        #expect(YouTubeVideo(id: "l83R5PblSMA", startSeconds: -1) == nil)
        #expect(YouTubeVideo(id: "l83R5PblSMA", startSeconds: 30, endSeconds: 45)?.endSeconds == 45)
        #expect(YouTubeVideo(link: "https://youtu.be/l83R5PblSMA?t=10", endSeconds: 40) != nil)
    }

    @Test func embedURL() throws {
        let video = try #require(YouTubeVideo(id: "l83R5PblSMA", startSeconds: 12, endSeconds: 40))
        let url = video.embedURL(origin: "https://com.example.app")
        let components = try #require(URLComponents(url: url, resolvingAgainstBaseURL: false))
        #expect(components.host == "www.youtube-nocookie.com")
        #expect(components.path == "/embed/l83R5PblSMA")
        let items = Dictionary(
            uniqueKeysWithValues: (components.queryItems ?? []).map { ($0.name, $0.value) })
        #expect(items["playsinline"] == "1")
        #expect(items["rel"] == "0")
        #expect(items["start"] == "12")
        #expect(items["end"] == "40")
        #expect(items["origin"] == "https://com.example.app")
        #expect(items["mute"] == nil)

        let looping = video.embedURL(loopsMuted: true)
        let loopItems = Dictionary(
            uniqueKeysWithValues: (URLComponents(url: looping, resolvingAgainstBaseURL: false)?
                .queryItems ?? []).map { ($0.name, $0.value) })
        #expect(loopItems["mute"] == "1")
        #expect(loopItems["loop"] == "1")
        #expect(loopItems["playlist"] == "l83R5PblSMA")
    }

    @Test func watchAndThumbnailURLs() throws {
        let video = try #require(YouTubeVideo(id: "l83R5PblSMA", startSeconds: 12))
        #expect(
            video.watchURL.absoluteString == "https://www.youtube.com/watch?v=l83R5PblSMA&t=12s")
        #expect(
            video.thumbnailURL.absoluteString == "https://i.ytimg.com/vi/l83R5PblSMA/hqdefault.jpg")
        let plain = try #require(YouTubeVideo(id: "l83R5PblSMA"))
        #expect(plain.watchURL.absoluteString == "https://www.youtube.com/watch?v=l83R5PblSMA")
    }

    @Test func codableRoundTrip() throws {
        let video = try #require(YouTubeVideo(id: "IODxDxX7oi4", startSeconds: 5, endSeconds: 60))
        let data = try JSONEncoder().encode(video)
        #expect(try JSONDecoder().decode(YouTubeVideo.self, from: data) == video)
    }
}
