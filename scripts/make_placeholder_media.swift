// Generates uniform placeholder frames for every exercise in content/exercises:
// 1200×900 PNG (4:3), neutral background, exercise name + START/END label.
// Run: swift scripts/make_placeholder_media.swift   (macOS only, AppKit; no dependencies)
// Real illustrations replace these files under the same names.
import AppKit
import Foundation

let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
let exercisesDir = root.appendingPathComponent("content/exercises")
let mediaDir = root.appendingPathComponent("content/media")

let width = 1200
let height = 900
let background = NSColor(srgbRed: 0.894, green: 0.894, blue: 0.910, alpha: 1)  // #E4E4E8
let ink = NSColor(srgbRed: 0.110, green: 0.110, blue: 0.118, alpha: 1)  // #1C1C1E
let muted = NSColor(srgbRed: 0.388, green: 0.388, blue: 0.400, alpha: 1)  // #636366

struct Exercise: Decodable {
    struct Media: Decodable { let start: String, end: String }
    let id: String
    let name: String
    let media: Media
}

/// Draws text centred horizontally; vertically centred on `centerY`, or sitting on `bottom` if given.
func centered(
    _ text: String, font: NSFont, color: NSColor, centerY: CGFloat = 0, bottom: CGFloat? = nil
) {
    let paragraph = NSMutableParagraphStyle()
    paragraph.alignment = .center
    let attributes: [NSAttributedString.Key: Any] = [
        .font: font, .foregroundColor: color, .paragraphStyle: paragraph,
    ]
    let string = NSAttributedString(string: text, attributes: attributes)
    let box = string.boundingRect(
        with: NSSize(width: CGFloat(width) - 160, height: .greatestFiniteMagnitude),
        options: [.usesLineFragmentOrigin])
    string.draw(
        with: NSRect(
            x: 80, y: bottom ?? (centerY - box.height / 2), width: CGFloat(width) - 160, height: box.height),
        options: [.usesLineFragmentOrigin])
}

func render(name: String, label: String, index: Int) throws -> Data {
    guard
        let rep = NSBitmapImageRep(
            bitmapDataPlanes: nil, pixelsWide: width, pixelsHigh: height, bitsPerSample: 8,
            samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB,
            bytesPerRow: 0, bitsPerPixel: 0),
        let context = NSGraphicsContext(bitmapImageRep: rep)
    else { throw CocoaError(.featureUnsupported) }
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = context

    background.setFill()
    NSRect(x: 0, y: 0, width: width, height: height).fill()

    centered(name, font: .systemFont(ofSize: 84, weight: .bold), color: ink, bottom: 450)

    // START / END capsule, identical geometry for every exercise.
    let badge = NSRect(x: (CGFloat(width) - 300) / 2, y: 290, width: 300, height: 100)
    ink.setFill()
    NSBezierPath(roundedRect: badge, xRadius: 50, yRadius: 50).fill()
    centered(
        label, font: .monospacedSystemFont(ofSize: 52, weight: .semibold), color: background,
        centerY: badge.midY)

    centered(
        "\(index)/2", font: .monospacedDigitSystemFont(ofSize: 36, weight: .regular),
        color: muted, centerY: 150)

    NSGraphicsContext.restoreGraphicsState()
    guard let png = rep.representation(using: .png, properties: [:]) else {
        throw CocoaError(.fileWriteUnknown)
    }
    return png
}

let files = try FileManager.default.contentsOfDirectory(
    at: exercisesDir, includingPropertiesForKeys: nil
).filter { $0.pathExtension == "json" }.sorted { $0.path < $1.path }

try FileManager.default.createDirectory(at: mediaDir, withIntermediateDirectories: true)
for file in files {
    let exercise = try JSONDecoder().decode(Exercise.self, from: Data(contentsOf: file))
    try render(name: exercise.name, label: "START", index: 1)
        .write(to: mediaDir.appendingPathComponent(exercise.media.start))
    try render(name: exercise.name, label: "END", index: 2)
        .write(to: mediaDir.appendingPathComponent(exercise.media.end))
}
print("wrote \(files.count * 2) placeholder frames to content/media")
