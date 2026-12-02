import Foundation

/// Where the Workout Player is in a list of steps. Countdowns are stored as `endsAt`, never
/// counted, so the state stays right while the app is in the background: `tick(now:)` catches
/// up on every countdown that ended meanwhile. Pure value type; the caller passes the clock.
public struct PlayerState: Hashable, Sendable {
    public let steps: [PlayerStep]
    public private(set) var index: Int
    public let startedAt: Date
    /// When the current step began (moved forward by pauses), for the stopwatch on open steps.
    public private(set) var stepStartedAt: Date
    /// End of the current countdown while it runs.
    public private(set) var endsAt: Date?
    /// Set while paused.
    public private(set) var pausedAt: Date?
    /// Countdown left when paused.
    public private(set) var pausedRemaining: TimeInterval?
    /// Total time spent paused, excluded from the session length.
    public private(set) var pausedTotal: TimeInterval = 0
    /// Set once the last step is done.
    public private(set) var finishedAt: Date?
    /// Seconds held on each open-ended hold step (`.maxHold`), by step index, when it ended.
    public private(set) var holdSeconds: [Int: Int] = [:]

    public init(steps: [PlayerStep], now: Date) {
        self.steps = steps
        index = 0
        startedAt = now
        stepStartedAt = now
        if steps.isEmpty {
            finishedAt = now
        } else {
            enter(0, at: now)
        }
    }

    // MARK: Reading

    public var current: PlayerStep? { steps.indices.contains(index) ? steps[index] : nil }
    public var isPaused: Bool { pausedAt != nil }
    public var isFinished: Bool { finishedAt != nil }

    /// Seconds left on the current countdown, or nil for a step the person ends.
    public func remaining(at now: Date) -> TimeInterval? {
        if let pausedRemaining { return pausedRemaining }
        return endsAt.map { max(0, $0.timeIntervalSince(now)) }
    }

    /// Seconds since the current step began, not counting pauses.
    public func elapsedInStep(at now: Date) -> TimeInterval {
        max(0, (pausedAt ?? now).timeIntervalSince(stepStartedAt))
    }

    /// Session length so far (or in total once finished), not counting pauses.
    public func activeSeconds(at now: Date) -> TimeInterval {
        let end = finishedAt ?? pausedAt ?? now
        return max(0, end.timeIntervalSince(startedAt) - pausedTotal)
    }

    /// Work steps only: total, and the 1-based position of the current or next one.
    public var workCount: Int { steps.filter { $0.work != nil }.count }
    public var workPosition: Int {
        let upTo = isFinished ? steps.count : min(index + 1, steps.count)
        let done = steps[..<upTo].filter { $0.work != nil }.count
        return current?.work == nil ? min(done + 1, workCount) : done
    }

    /// The next work step after the current one.
    public var nextWork: WorkStep? {
        guard index + 1 < steps.count else { return nil }
        return steps[(index + 1)...].lazy.compactMap(\.work).first
    }

    /// Different library exercises done so far (all of them once finished).
    public var exercisesDone: Int {
        let upTo = isFinished ? steps.count : index
        return Set(steps[..<upTo].compactMap { $0.work?.exerciseID ?? $0.work?.name }).count
    }

    // MARK: Changing

    /// Ends the current step and starts the next one (or finishes).
    public mutating func next(now: Date) {
        guard !isFinished else { return }
        resumeIfPaused(now: now)
        if current?.work?.target == .maxHold {
            holdSeconds[index] = Int(elapsedInStep(at: now))
        }
        enter(index + 1, at: now)
    }

    /// The whole second (3, 2 or 1) a running countdown is in, for the spoken "3-2-1";
    /// nil while paused or with more than 3 seconds left.
    public func countdownSecond(at now: Date) -> Int? {
        guard !isPaused, let endsAt else { return nil }
        let left = endsAt.timeIntervalSince(now)
        guard left > 0 else { return nil }
        let second = Int(left.rounded(.up))
        return second <= 3 ? second : nil
    }

    /// Back to the previous work step, skipping rests; restarts it.
    public mutating func previous(now: Date) {
        guard !isFinished else { return }
        resumeIfPaused(now: now)
        let earlier = steps[..<index].lastIndex { $0.work != nil }
        enter(earlier ?? index, at: now)
    }

    public mutating func pause(now: Date) {
        guard !isFinished, pausedAt == nil else { return }
        pausedAt = now
        if let endsAt {
            pausedRemaining = max(0, endsAt.timeIntervalSince(now))
            self.endsAt = nil
        }
    }

    public mutating func resume(now: Date) {
        resumeIfPaused(now: now)
    }

    /// Adds time to the current countdown (rest only in the UI).
    public mutating func extend(by seconds: TimeInterval) {
        if let pausedRemaining {
            self.pausedRemaining = pausedRemaining + seconds
        } else if let endsAt {
            self.endsAt = endsAt.addingTimeInterval(seconds)
        }
    }

    /// Moves past every countdown that has ended by `now`; each next step starts when the
    /// previous countdown ended. Returns true if the step changed.
    @discardableResult
    public mutating func tick(now: Date) -> Bool {
        var changed = false
        while !isFinished, pausedAt == nil, let endsAt, endsAt <= now {
            enter(index + 1, at: endsAt)
            changed = true
        }
        return changed
    }

    private mutating func resumeIfPaused(now: Date) {
        guard let pausedAt else { return }
        let paused = max(0, now.timeIntervalSince(pausedAt))
        pausedTotal += paused
        stepStartedAt = stepStartedAt.addingTimeInterval(paused)
        if let pausedRemaining { endsAt = now.addingTimeInterval(pausedRemaining) }
        self.pausedAt = nil
        pausedRemaining = nil
    }

    private mutating func enter(_ newIndex: Int, at date: Date) {
        endsAt = nil
        pausedRemaining = nil
        guard steps.indices.contains(newIndex) else {
            index = steps.count
            finishedAt = date
            return
        }
        index = newIndex
        stepStartedAt = date
        if let seconds = steps[newIndex].seconds {
            endsAt = date.addingTimeInterval(TimeInterval(seconds))
        }
    }
}
