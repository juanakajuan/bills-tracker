// Renders App/Assets.xcassets/AppIcon.appiconset/AppIcon.png. Run: swift Tools/make-icon.swift
import AppKit
import UniformTypeIdentifiers

let size = 1024
let cg = CGContext(data: nil, width: size, height: size, bitsPerComponent: 8, bytesPerRow: 0,
                   space: CGColorSpace(name: CGColorSpace.sRGB)!,
                   bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!
NSGraphicsContext.current = NSGraphicsContext(cgContext: cg, flipped: false)
let rect = NSRect(x: 0, y: 0, width: size, height: size)
NSGradient(starting: NSColor(white: 0.17, alpha: 1), ending: NSColor(white: 0.04, alpha: 1))!.draw(in: rect, angle: -90)

let mint = NSColor(srgbRed: 0, green: 0.78, blue: 0.75, alpha: 1)
let config = NSImage.SymbolConfiguration(pointSize: 520, weight: .medium)
    .applying(.init(paletteColors: [mint, .white]))
let symbol = NSImage(systemSymbolName: "calendar.badge.checkmark", accessibilityDescription: nil)!
    .withSymbolConfiguration(config)!
let s = symbol.size
symbol.draw(in: NSRect(x: (CGFloat(size) - s.width) / 2, y: (CGFloat(size) - s.height) / 2, width: s.width, height: s.height))
NSGraphicsContext.current = nil

let out = URL(fileURLWithPath: "App/Assets.xcassets/AppIcon.appiconset/AppIcon.png") as CFURL
let dest = CGImageDestinationCreateWithURL(out, UTType.png.identifier as CFString, 1, nil)!
CGImageDestinationAddImage(dest, cg.makeImage()!, nil)
CGImageDestinationFinalize(dest)
