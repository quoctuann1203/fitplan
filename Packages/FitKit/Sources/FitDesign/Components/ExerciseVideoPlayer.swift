// Mẫu: component — video hướng dẫn ở đầu màn chi tiết động tác (mẫu C) và Workout Player (mẫu E).
import SwiftUI

#if canImport(UIKit) && canImport(WebKit)
    import WebKit
#endif

/// Where an exercise video lives. Build it in the feature from `FitCore.YouTubeVideo`:
/// `FitVideo(embedURL: v.embedURL(), thumbnailURL: v.thumbnailURL, watchURL: v.watchURL)`.
public struct FitVideo: Hashable, Sendable {
    public var embedURL: URL
    public var thumbnailURL: URL
    public var watchURL: URL
    /// Who made the video, shown under the player ("PureGym").
    public var credit: String?

    public init(embedURL: URL, thumbnailURL: URL, watchURL: URL, credit: String? = nil) {
        self.embedURL = embedURL
        self.thumbnailURL = thumbnailURL
        self.watchURL = watchURL
        self.credit = credit
    }
}

/// 16:9 YouTube player. Shows the thumbnail with a play button first, so nothing loads until
/// the person asks for it; then plays inline. Always offers "Mở YouTube" as a way out
/// (offline, region-blocked or embedding-disabled videos).
public struct ExerciseVideoPlayer: View {
    private let video: FitVideo?
    private let title: String

    @State private var phase: Phase = .idle
    @Environment(\.openURL) private var openURL

    enum Phase: Equatable { case idle, loading, playing, failed }

    /// - Parameters:
    ///   - video: nil shows "Chưa có video hướng dẫn".
    ///   - title: exercise name, used for VoiceOver ("Phát video hướng dẫn Squat").
    ///   - autoplays: loads and plays at once instead of waiting for a tap. Only in the
    ///     Workout Player, where the person already pressed "Bắt đầu"; pair it with an
    ///     embed URL from `embedURL(loopsMuted: true)`.
    public init(video: FitVideo?, title: String, autoplays: Bool = false) {
        self.video = video
        self.title = title
        #if canImport(UIKit) && canImport(WebKit)
            _phase = State(initialValue: autoplays && video != nil ? .loading : .idle)
        #endif
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: FitSpacing.s) {
            ZStack {
                if let video {
                    FitColor.mediaScrim
                    if phase == .loading || phase == .playing {
                        player(video)
                    }
                    if phase != .playing {
                        thumbnail(video)
                    }
                } else {
                    placeholder
                }
            }
            .aspectRatio(16 / 9, contentMode: .fit)
            .frame(maxWidth: .infinity)
            .clipShape(RoundedRectangle(cornerRadius: FitRadius.card, style: .continuous))
            .animation(.easeOut(duration: 0.25), value: phase)

            if let video {
                footer(video)
            }
        }
    }

    // MARK: States

    private var placeholder: some View {
        ZStack {
            FitColor.fill
            VStack(spacing: FitSpacing.s) {
                Image(systemName: FitIcon.video).font(FitFont.sectionTitle)
                Text("Chưa có video hướng dẫn").font(FitFont.caption)
            }
            .foregroundStyle(FitColor.textSecondary)
        }
        .accessibilityElement(children: .combine)
    }

    private func thumbnail(_ video: FitVideo) -> some View {
        Button {
            #if canImport(UIKit) && canImport(WebKit)
                phase = .loading
            #else
                openURL(video.watchURL)
            #endif
        } label: {
            // The colour takes the 16:9 size; the image is an overlay so `scaledToFill` crops
            // (YouTube's 4:3 still has black bars baked in) instead of growing the frame.
            FitColor.mediaScrim
                .overlay {
                    AsyncImage(
                        url: video.thumbnailURL, transaction: Transaction(animation: .easeIn)
                    ) { image in
                        if case .success(let image) = image {
                            image.resizable().scaledToFill()
                        }
                    }
                }
                .overlay {
                    // Darkens the image slightly so the play button reads on any thumbnail.
                    LinearGradient(
                        colors: [
                            FitColor.mediaScrim.opacity(0.05), FitColor.mediaScrim.opacity(0.4),
                        ],
                        startPoint: .top, endPoint: .bottom)
                }
                .overlay { centerOverlay.environment(\.colorScheme, .dark) }
                .clipped()
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(phase == .loading)
        .accessibilityLabel(
            phase == .failed ? "Không phát được video. Thử lại" : "Phát video hướng dẫn \(title)")
    }

    @ViewBuilder private var centerOverlay: some View {
        switch phase {
        case .loading:
            ProgressView()
                .controlSize(.large)
                .tint(FitColor.onMedia)
                .frame(width: 64, height: 64)
                .fitGlass(in: Circle())
        case .failed:
            VStack(spacing: FitSpacing.s) {
                Label("Không phát được video", systemImage: FitIcon.error)
                    .font(FitFont.cardTitle)
                Label("Thử lại", systemImage: FitIcon.retry)
                    .font(FitFont.caption)
            }
            .foregroundStyle(FitColor.onMedia)
            .padding(FitSpacing.l)
            .fitGlass(in: RoundedRectangle(cornerRadius: FitRadius.control, style: .continuous))
        default:
            Image(systemName: FitIcon.play)
                .font(FitFont.sectionTitle)
                .foregroundStyle(FitColor.onMedia)
                .frame(width: 64, height: 64)
                .fitGlass(in: Circle(), interactive: true)
        }
    }

    @ViewBuilder private func player(_ video: FitVideo) -> some View {
        #if canImport(UIKit) && canImport(WebKit)
            YouTubeWebView(embedURL: video.embedURL) { result in
                phase = result ? .playing : .failed
            }
            .accessibilityLabel("Video hướng dẫn \(title)")
        #else
            EmptyView()
        #endif
    }

    private func footer(_ video: FitVideo) -> some View {
        ViewThatFits(in: .horizontal) {
            HStack {
                credit(video)
                Spacer(minLength: FitSpacing.s)
                openButton(video)
            }
            VStack(alignment: .leading, spacing: FitSpacing.xs) {
                credit(video)
                openButton(video)
            }
        }
    }

    private func credit(_ video: FitVideo) -> some View {
        Label(
            video.credit.map { "Video YouTube · \($0)" } ?? "Video YouTube",
            systemImage: FitIcon.video
        )
        .font(FitFont.caption)
        .foregroundStyle(FitColor.textSecondary)
    }

    private func openButton(_ video: FitVideo) -> some View {
        Link(destination: video.watchURL) {
            Label("Mở YouTube", systemImage: FitIcon.openExternal)
                .font(FitFont.caption.weight(.semibold))
                .frame(minHeight: FitSize.minTapTarget)
        }
        .tint(FitColor.accent)
        .accessibilityHint("Mở video trong ứng dụng YouTube")
    }
}

#if canImport(UIKit) && canImport(WebKit)
    /// Embeds the YouTube player in an iframe inside a local page. YouTube refuses embeds that
    /// send no Referer (error 153), so the page gets an https origin from the app's bundle id
    /// and the iframe keeps `strict-origin-when-cross-origin`.
    private struct YouTubeWebView: UIViewRepresentable {
        let embedURL: URL
        let onLoad: @MainActor (Bool) -> Void

        static var origin: URL {
            let id = (Bundle.main.bundleIdentifier ?? "fitplan.app").lowercased()
            return URL(string: "https://\(id)") ?? URL(string: "https://fitplan.app")!
        }

        func makeCoordinator() -> Coordinator { Coordinator(onLoad: onLoad) }

        func makeUIView(context: Context) -> WKWebView {
            let configuration = WKWebViewConfiguration()
            configuration.allowsInlineMediaPlayback = true
            configuration.allowsPictureInPictureMediaPlayback = true
            // The person already tapped play on our thumbnail.
            configuration.mediaTypesRequiringUserActionForPlayback = []
            let webView = WKWebView(frame: .zero, configuration: configuration)
            webView.isOpaque = false
            webView.backgroundColor = .black
            webView.scrollView.isScrollEnabled = false
            webView.scrollView.contentInsetAdjustmentBehavior = .never
            webView.navigationDelegate = context.coordinator
            webView.loadHTMLString(html, baseURL: Self.origin)
            return webView
        }

        func updateUIView(_ webView: WKWebView, context: Context) {}

        static func dismantleUIView(_ webView: WKWebView, coordinator: Coordinator) {
            webView.stopLoading()
            webView.loadHTMLString("", baseURL: nil)  // Stops audio when the view goes away.
        }

        private var html: String {
            """
            <!doctype html><html><head>
            <meta name="viewport" content="width=device-width,initial-scale=1,maximum-scale=1">
            <meta name="referrer" content="strict-origin-when-cross-origin">
            <style>html,body{margin:0;height:100%;background:#000;overflow:hidden}
            iframe{position:absolute;inset:0;width:100%;height:100%;border:0}</style>
            </head><body>
            <iframe src="\(embedURL.absoluteString)" title="YouTube"
              allow="autoplay; encrypted-media; picture-in-picture; fullscreen" allowfullscreen
              referrerpolicy="strict-origin-when-cross-origin"></iframe>
            </body></html>
            """
        }

        @MainActor
        final class Coordinator: NSObject, WKNavigationDelegate {
            let onLoad: @MainActor (Bool) -> Void

            init(onLoad: @escaping @MainActor (Bool) -> Void) {
                self.onLoad = onLoad
            }

            func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
                onLoad(true)
            }

            func webView(
                _ webView: WKWebView, didFail navigation: WKNavigation!, withError error: any Error
            ) {
                onLoad(false)
            }

            func webView(
                _ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!,
                withError error: any Error
            ) {
                onLoad(false)
            }

            /// Links inside the player ("Watch on YouTube", the logo) open outside the app.
            func webView(
                _ webView: WKWebView, decidePolicyFor action: WKNavigationAction
            ) async -> WKNavigationActionPolicy {
                if action.navigationType == .linkActivated, let url = action.request.url {
                    await UIApplication.shared.open(url)
                    return .cancel
                }
                return .allow
            }
        }
    }
#endif

extension FitVideo {
    /// Verified public videos, for previews and the gallery only.
    static let sampleSquat = FitVideo(
        embedURL: URL(
            string:
                "https://www.youtube-nocookie.com/embed/l83R5PblSMA?playsinline=1&rel=0&autoplay=1"
        )!,
        thumbnailURL: URL(string: "https://i.ytimg.com/vi/l83R5PblSMA/hqdefault.jpg")!,
        watchURL: URL(string: "https://www.youtube.com/watch?v=l83R5PblSMA")!,
        credit: "PureGym")
    static let samplePushUp = FitVideo(
        embedURL: URL(
            string:
                "https://www.youtube-nocookie.com/embed/IODxDxX7oi4?playsinline=1&rel=0&autoplay=1"
        )!,
        thumbnailURL: URL(string: "https://i.ytimg.com/vi/IODxDxX7oi4/hqdefault.jpg")!,
        watchURL: URL(string: "https://www.youtube.com/watch?v=IODxDxX7oi4")!,
        credit: "Calisthenicmovement")
}

private struct ExerciseVideoPlayerSample: View {
    var body: some View {
        FitScreen {
            ExerciseVideoPlayer(video: .sampleSquat, title: "Squat")
            ExerciseVideoPlayer(video: nil, title: "Plank")
        }
    }
}

#Preview("Light") { ExerciseVideoPlayerSample() }
#Preview("Dark") { ExerciseVideoPlayerSample().preferredColorScheme(.dark) }
#Preview("A11y 3") { ExerciseVideoPlayerSample().dynamicTypeSize(.accessibility3) }
