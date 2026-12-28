#!/usr/bin/env swift
//
//  make-icon.swift
//  Panook
//
//  Created by Felipe Frizeiro on 28/12/26.
//
//  Draws the Panook app icon ("fan of windows") at every size macOS needs and builds Resources/AppIcon.icns.
//
//  Usage: swift scripts/make-icon.swift
//

import AppKit

// MARK: - Artwork

/// Colors of the icon.
enum Palette {
    static let background = NSColor(srgbRed: 0x1F / 255, green: 0x4F / 255, blue: 0x5C / 255, alpha: 1)
    static let back = NSColor(srgbRed: 0x6F / 255, green: 0xB3 / 255, blue: 0xC2 / 255, alpha: 1)
    static let middle = NSColor(srgbRed: 0xA9 / 255, green: 0xD6 / 255, blue: 0xDF / 255, alpha: 1)
    static let front = NSColor(srgbRed: 0xFD / 255, green: 0xF8 / 255, blue: 0xEF / 255, alpha: 1)
    static let titleBar = NSColor(srgbRed: 0xF2 / 255, green: 0xB5 / 255, blue: 0x41 / 255, alpha: 1)
}

/// Draws the icon on a 1024 × 1024 canvas (top-left origin), following Apple's macOS icon grid: an 824 pt rounded square inset by 100 pt.
func drawIcon() {
    // The artwork was designed on a 128 grid whose rounded square spans 4…124; map it onto the macOS grid.
    let scale: CGFloat = 824 / 120
    let offset: CGFloat = 100 - 4 * scale
    func point(_ x: CGFloat, _ y: CGFloat) -> NSPoint { NSPoint(x: offset + x * scale, y: offset + y * scale) }
    func rect(_ x: CGFloat, _ y: CGFloat, _ width: CGFloat, _ height: CGFloat) -> NSRect {
        NSRect(origin: point(x, y), size: NSSize(width: width * scale, height: height * scale))
    }

    // Body with a soft shadow.
    let body = NSBezierPath(roundedRect: NSRect(x: 100, y: 100, width: 824, height: 824), xRadius: 185, yRadius: 185)
    NSGraphicsContext.saveGraphicsState()
    let shadow = NSShadow()
    shadow.shadowColor = NSColor.black.withAlphaComponent(0.28)
    shadow.shadowBlurRadius = 20
    shadow.shadowOffset = NSSize(width: 0, height: -10)
    shadow.set()
    Palette.background.setFill()
    body.fill()
    NSGraphicsContext.restoreGraphicsState()

    body.addClip()

    // A window rotated around the artwork's center of the fan.
    func window(_ frame: NSRect, color: NSColor, degrees: CGFloat) {
        let pivot = point(64, 70)
        let transform = NSAffineTransform()
        transform.translateX(by: pivot.x, yBy: pivot.y)
        // The canvas is flipped (top-left origin), so the sign turns to match the design.
        transform.rotate(byDegrees: -degrees)
        transform.translateX(by: -pivot.x, yBy: -pivot.y)
        let path = NSBezierPath(roundedRect: frame, xRadius: 7 * scale, yRadius: 7 * scale)
        path.transform(using: transform as AffineTransform)
        color.setFill()
        path.fill()
    }

    window(rect(30, 40, 60, 44), color: Palette.back, degrees: -14)
    window(rect(32, 44, 60, 44), color: Palette.middle, degrees: -4)

    // Front window with its title bar and two buttons.
    let frontFrame = rect(36, 50, 60, 44)
    let front = NSBezierPath(roundedRect: frontFrame, xRadius: 7 * scale, yRadius: 7 * scale)
    Palette.front.setFill()
    front.fill()

    NSGraphicsContext.saveGraphicsState()
    front.addClip()
    Palette.titleBar.setFill()
    NSBezierPath(rect: rect(36, 50, 60, 9)).fill()
    NSGraphicsContext.restoreGraphicsState()

    Palette.background.setFill()
    for x in [43.0, 50.0] {
        let center = point(x, 54.5)
        let radius = 2 * scale
        NSBezierPath(ovalIn: NSRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2)).fill()
    }
}

// MARK: - Export

/// Renders the icon at a pixel size as PNG data.
func png(pixels: Int) -> Data {
    let rep = NSBitmapImageRep(
        bitmapDataPlanes: nil,
        pixelsWide: pixels,
        pixelsHigh: pixels,
        bitsPerSample: 8,
        samplesPerPixel: 4,
        hasAlpha: true,
        isPlanar: false,
        colorSpaceName: .calibratedRGB,
        bytesPerRow: 0,
        bitsPerPixel: 0
    )!
    rep.size = NSSize(width: pixels, height: pixels)

    NSGraphicsContext.saveGraphicsState()
    let context = NSGraphicsContext(bitmapImageRep: rep)!
    NSGraphicsContext.current = context
    context.imageInterpolation = .high

    // Flip to a top-left origin and scale the 1024 canvas down to the requested size.
    let transform = NSAffineTransform()
    transform.translateX(by: 0, yBy: CGFloat(pixels))
    transform.scaleX(by: CGFloat(pixels) / 1024, yBy: -CGFloat(pixels) / 1024)
    transform.concat()
    drawIcon()

    NSGraphicsContext.restoreGraphicsState()
    return rep.representation(using: .png, properties: [:])!
}

let root = URL(fileURLWithPath: CommandLine.arguments[0]).deletingLastPathComponent().deletingLastPathComponent()
let iconset = root.appendingPathComponent("build/AppIcon.iconset")
let output = root.appendingPathComponent("Resources/AppIcon.icns")

try? FileManager.default.removeItem(at: iconset)
try FileManager.default.createDirectory(at: iconset, withIntermediateDirectories: true)

for points in [16, 32, 128, 256, 512] {
    try png(pixels: points).write(to: iconset.appendingPathComponent("icon_\(points)x\(points).png"))
    try png(pixels: points * 2).write(to: iconset.appendingPathComponent("icon_\(points)x\(points)@2x.png"))
}

let iconutil = Process()
iconutil.executableURL = URL(fileURLWithPath: "/usr/bin/iconutil")
iconutil.arguments = ["-c", "icns", iconset.path, "-o", output.path]
try iconutil.run()
iconutil.waitUntilExit()
try? FileManager.default.removeItem(at: iconset)

guard iconutil.terminationStatus == 0 else {
    FileHandle.standardError.write("error: iconutil failed\n".data(using: .utf8)!)
    exit(1)
}
print("==> \(output.path)")
