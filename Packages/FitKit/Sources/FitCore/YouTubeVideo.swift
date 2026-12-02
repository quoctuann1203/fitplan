import Foundation

/// A YouTube video that demonstrates an exercise, optionally clipped to one segment.
///
/// Exercise content stores the link a person pastes from YouTube
/// (`"video": { "youtube": "https://youtu.be/l83R5PblSMA?t=12", "end": 45 }`);
/// `init?(link:)` turns any common link shape into the 11-character id plus start time.
public struct YouTubeVideo: Hashable, Sendable, Codable {
    /// 11-character video id, e.g. "l83R5PblSMA".
    public let id: String
    /// Where playback starts, in whole seconds.
    public let startSeconds: Int?
    /// Where playback stops, in whole seconds. Always after `startSeconds`.
    public let endSeconds: Int?

    /// Fails when `id` is not a valid YouTube id or `end` is not after `start`.
    public init?(id: String, startSeconds: Int? = nil, endSeconds: Int? = nil) {
        guard Self.isValidID(id) else { return nil }
        if let startSeconds, startSeconds < 0 { return nil }
        if let endSeconds {
            guard endSeconds > (startSeconds ?? 0) else { return nil }
        }
        self.id = id
        self.startSeconds = startSeconds == 0 ? nil : startSeconds
        self.endSeconds = endSeconds
    }

    /// Accepts a bare id or a link: `youtu.be/<id>`, `youtube.com/watch?v=<id>`,
    /// `/shorts/<id>`, `/embed/<id>`, `/live/<id>`, on `www.`, `m.` or `youtube-nocookie.com`.
    /// Reads the start from `t=` or `start=` ("90", "90s", "1m30s", "1h2m3s").
    /// `endSeconds` overrides any `end=` in the link.
    public init?(link: String, endSeconds: Int? = nil) {
        let trimmed = link.trimmingCharacters(in: .whitespacesAndNewlines)
        if Self.isValidID(trimmed) {
            self.init(id: trimmed, endSeconds: endSeconds)
            return
        }
        let withScheme = trimmed.contains("://") ? trimmed : "https://\(trimmed)"
        guard let components = URLComponents(string: withScheme),
            let host = components.host?.lowercased()
        else { return nil }

        let query = components.queryItems ?? []
        func value(_ name: String) -> String? { query.first { $0.name == name }?.value }
        let path = components.path.split(separator: "/").map(String.init)

        let id: String?
        switch host {
        case "youtu.be", "www.youtu.be":
            id = path.first
        case _ where Self.youtubeHosts.contains(host):
            if path.first == "watch" {
                id = value("v")
            } else if path.count >= 2, ["shorts", "embed", "live", "v"].contains(path[0]) {
                id = path[1]
            } else {
                id = nil
            }
        default:
            id = nil
        }
        guard let id else { return nil }
        let start = (value("t") ?? value("start")).flatMap(Self.seconds(from:))
        let end = endSeconds ?? value("end").flatMap(Self.seconds(from:))
        self.init(id: id, startSeconds: start, endSeconds: end)
    }

    // MARK: URLs

    /// Privacy-enhanced embed player: plays inline, no related videos from other channels,
    /// clipped to `startSeconds`…`endSeconds`. `origin` should be the page origin the player
    /// is embedded in (the app's `https://<bundle id>`). `loopsMuted` plays without sound and
    /// starts over at the end (the Workout Player's demo).
    public func embedURL(origin: String? = nil, loopsMuted: Bool = false) -> URL {
        var components = URLComponents()
        components.scheme = "https"
        components.host = "www.youtube-nocookie.com"
        components.path = "/embed/\(id)"
        var items = [
            URLQueryItem(name: "playsinline", value: "1"),
            URLQueryItem(name: "rel", value: "0"),
            URLQueryItem(name: "modestbranding", value: "1"),
            URLQueryItem(name: "autoplay", value: "1"),
        ]
        if let startSeconds { items.append(URLQueryItem(name: "start", value: "\(startSeconds)")) }
        if let endSeconds { items.append(URLQueryItem(name: "end", value: "\(endSeconds)")) }
        if let origin { items.append(URLQueryItem(name: "origin", value: origin)) }
        if loopsMuted {
            // A single video only loops when it is also its own playlist.
            items += [
                URLQueryItem(name: "mute", value: "1"), URLQueryItem(name: "loop", value: "1"),
                URLQueryItem(name: "playlist", value: id),
            ]
        }
        components.queryItems = items
        return components.url!  // Every part is fixed or validated: id is [A-Za-z0-9_-]{11}.
    }

    /// Opens in the YouTube app (universal link) or Safari, at the start time.
    public var watchURL: URL {
        var components = URLComponents()
        components.scheme = "https"
        components.host = "www.youtube.com"
        components.path = "/watch"
        var items = [URLQueryItem(name: "v", value: id)]
        if let startSeconds { items.append(URLQueryItem(name: "t", value: "\(startSeconds)s")) }
        components.queryItems = items
        return components.url!  // See embedURL.
    }

    /// 480×360 still frame; exists for every public video.
    public var thumbnailURL: URL {
        URL(string: "https://i.ytimg.com/vi/\(id)/hqdefault.jpg")!  // See embedURL.
    }

    // MARK: Parsing helpers

    static let youtubeHosts: Set<String> = [
        "youtube.com", "www.youtube.com", "m.youtube.com", "music.youtube.com",
        "youtube-nocookie.com", "www.youtube-nocookie.com",
    ]

    static func isValidID(_ id: String) -> Bool {
        id.count == 11
            && id.unicodeScalars.allSatisfy {
                CharacterSet.alphanumerics.contains($0) && $0.isASCII || $0 == "-" || $0 == "_"
            }
    }

    /// "90", "90s", "1m30s", "1h2m3s" → seconds; nil for anything else.
    static func seconds(from text: String) -> Int? {
        if let plain = Int(text) { return plain >= 0 ? plain : nil }
        var total = 0
        var digits = ""
        var sawUnit = false
        for character in text.lowercased() {
            if character.isASCII, character.isNumber {
                digits.append(character)
                continue
            }
            guard let number = Int(digits) else { return nil }
            switch character {
            case "h": total += number * 3600
            case "m": total += number * 60
            case "s": total += number
            default: return nil
            }
            digits = ""
            sawUnit = true
        }
        return digits.isEmpty && sawUnit ? total : nil
    }
}
