import FitCore
import Foundation

/// One exercise as authored in `content/exercises/<id>.json` (see `content/schema`).
public struct Exercise: Codable, Hashable, Identifiable, Sendable {
    public enum Pattern: String, Codable, Sendable {
        case squat, lunge, hinge, calf, core, pull
        case pushHorizontal = "push_horizontal"
        case pushVertical = "push_vertical"
    }

    public enum Equipment: String, Codable, Sendable {
        case dumbbell, band, chair, table
    }

    /// `reps`: counted repetitions; `time`: hold in seconds.
    public enum Measure: String, Codable, Sendable {
        case reps, time
    }

    public struct Mistake: Codable, Hashable, Sendable {
        public let mistake: String
        public let fix: String
    }

    /// File names of the start and end frames, under `Resources/media`.
    public struct Media: Codable, Hashable, Sendable {
        public let start: String
        public let end: String
    }

    /// A YouTube demo (`content/schema`: `video`). The link is checked by the validator;
    /// use `youTubeVideo` to get the parsed id and clip.
    public struct Video: Codable, Hashable, Sendable {
        /// YouTube link or bare 11-character id, as authored.
        public let youtube: String
        /// Start second; overrides `?t=` in the link.
        public let start: Int?
        /// Stop second.
        public let end: Int?
        /// Channel name, shown under the player.
        public let credit: String

        /// Parsed video, clipped to `start`…`end`; nil if the link is not a valid YouTube link.
        public var youTubeVideo: YouTubeVideo? {
            guard let parsed = YouTubeVideo(link: youtube) else { return nil }
            return YouTubeVideo(
                id: parsed.id, startSeconds: start ?? parsed.startSeconds,
                endSeconds: end ?? parsed.endSeconds)
        }
    }

    public let id: String
    /// English name, shown as-is.
    public let name: String
    public let reviewed: Bool
    public let pattern: Pattern
    /// Empty means bodyweight only.
    public let equipment: [Equipment]
    public let muscles: [String]
    public let measure: Measure
    /// Reps or seconds count per side.
    public let perSide: Bool
    /// One line describing the movement, used as the media accessibility label.
    public let summary: String
    public let steps: [String]
    public let breathing: String
    public let mistakes: [Mistake]
    public let easier: String?
    public let harder: String?
    public let media: Media
    /// Demo video; nil until one is chosen and reviewed.
    public let video: Video?
}
