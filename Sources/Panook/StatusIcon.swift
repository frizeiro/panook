//
//  StatusIcon.swift
//  Panook
//
//  Created by Felipe Frizeiro on 28/12/26.
//

import AppKit

/// The one-color menu bar version of the app icon: a tilted window outline behind a solid one.
enum StatusIcon {

    // MARK: - Internal Methods

    /// Template image, so macOS tints it for light, dark and highlighted menu bars.
    static func make() -> NSImage {
        let image = NSImage(size: NSSize(width: 18, height: 18), flipped: true) { _ in
            NSColor.black.set()

            // Back window: outline, tilted like the app icon's fan.
            let back = NSBezierPath(roundedRect: NSRect(x: 2, y: 3.5, width: 11, height: 8.5), xRadius: 1.6, yRadius: 1.6)
            let tilt = NSAffineTransform()
            tilt.translateX(by: 9, yBy: 9)
            // The image is flipped (top-left origin), so a positive angle tilts it the same way as the app icon.
            tilt.rotate(byDegrees: 14)
            tilt.translateX(by: -9, yBy: -9)
            back.transform(using: tilt as AffineTransform)
            back.lineWidth = 1.4
            back.stroke()

            // Front window: solid.
            NSBezierPath(roundedRect: NSRect(x: 5, y: 6.5, width: 11.5, height: 8.5), xRadius: 1.6, yRadius: 1.6).fill()
            return true
        }
        image.isTemplate = true
        image.accessibilityDescription = "Panook"
        return image
    }
}
