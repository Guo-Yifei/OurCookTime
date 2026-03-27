import AppKit

let outputDirectory = URL(fileURLWithPath: CommandLine.arguments[1], isDirectory: true)
let baseURL = outputDirectory.appendingPathComponent("AppIcon-1024.png")

let imageSize = NSSize(width: 1024, height: 1024)
let image = NSImage(size: imageSize)

image.lockFocus()

let bounds = NSRect(origin: .zero, size: imageSize)
let backgroundPath = NSBezierPath(roundedRect: bounds, xRadius: 240, yRadius: 240)
let gradient = NSGradient(colors: [
    NSColor(calibratedRed: 0.99, green: 0.78, blue: 0.62, alpha: 1.0),
    NSColor(calibratedRed: 0.84, green: 0.42, blue: 0.27, alpha: 1.0)
])!
gradient.draw(in: backgroundPath, angle: 315)

let innerRect = bounds.insetBy(dx: 120, dy: 120)
NSColor(calibratedWhite: 1.0, alpha: 0.18).setFill()
NSBezierPath(roundedRect: innerRect, xRadius: 170, yRadius: 170).fill()

let symbolConfiguration = NSImage.SymbolConfiguration(pointSize: 380, weight: .bold)
if let symbol = NSImage(systemSymbolName: "fork.knife.circle.fill", accessibilityDescription: nil)?
    .withSymbolConfiguration(symbolConfiguration) {
    symbol.lockFocus()
    NSColor.white.set()
    NSRect(origin: .zero, size: symbol.size).fill(using: .sourceAtop)
    symbol.unlockFocus()

    let symbolRect = NSRect(x: 232, y: 240, width: 560, height: 560)
    symbol.draw(in: symbolRect)
}

let title = NSAttributedString(
    string: "Home Kitchen",
    attributes: [
        .font: NSFont.systemFont(ofSize: 72, weight: .semibold),
        .foregroundColor: NSColor.white.withAlphaComponent(0.96)
    ]
)
title.draw(at: NSPoint(x: 244, y: 146))

image.unlockFocus()

guard
    let tiffData = image.tiffRepresentation,
    let bitmap = NSBitmapImageRep(data: tiffData),
    let pngData = bitmap.representation(using: .png, properties: [:])
else {
    fatalError("Failed to render icon.")
}

try pngData.write(to: baseURL)
