#!/usr/bin/env swift
import AppKit
import CoreGraphics
import CoreText

let width: CGFloat = 1000
let height: CGFloat = 620

guard CommandLine.arguments.count == 2 else {
  fputs("usage: render_dmg_background.swift <output.pdf>\n", stderr)
  exit(2)
}

let outputURL = URL(fileURLWithPath: CommandLine.arguments[1])
try FileManager.default.createDirectory(
  at: outputURL.deletingLastPathComponent(),
  withIntermediateDirectories: true
)

var mediaBox = CGRect(x: 0, y: 0, width: width, height: height)
guard
  let consumer = CGDataConsumer(url: outputURL as CFURL),
  let context = CGContext(consumer: consumer, mediaBox: &mediaBox, nil)
else {
  fputs("error: could not create PDF context\n", stderr)
  exit(1)
}

func yFromTop(_ y: CGFloat, _ objectHeight: CGFloat = 0) -> CGFloat {
  height - y - objectHeight
}

func drawCentered(_ text: String, top: CGFloat, fontName: String, size: CGFloat, color: NSColor) {
  let ctFont = CTFontCreateWithName(fontName as CFString, size, nil)
  let attributes: [NSAttributedString.Key: Any] = [
    NSAttributedString.Key(kCTFontAttributeName as String): ctFont,
    NSAttributedString.Key(kCTForegroundColorAttributeName as String): color.cgColor,
  ]
  let attributed = NSAttributedString(string: text, attributes: attributes)
  let line = CTLineCreateWithAttributedString(attributed)
  var ascent: CGFloat = 0
  var descent: CGFloat = 0
  var leading: CGFloat = 0
  let lineWidth = CGFloat(CTLineGetTypographicBounds(line, &ascent, &descent, &leading))
  let baseline = height - top - ascent

  context.saveGState()
  context.textMatrix = .identity
  context.textPosition = CGPoint(x: (width - lineWidth) / 2, y: baseline)
  CTLineDraw(line, context)
  context.restoreGState()
}

func drawGlow(center: CGPoint, radius: CGFloat, color: NSColor) {
  let colorSpace = CGColorSpaceCreateDeviceRGB()
  guard let gradient = CGGradient(
    colorsSpace: colorSpace,
    colors: [
      color.cgColor,
      color.withAlphaComponent(0).cgColor,
    ] as CFArray,
    locations: [0.0, 1.0]
  ) else { return }
  context.drawRadialGradient(
    gradient,
    startCenter: center,
    startRadius: 0,
    endCenter: center,
    endRadius: radius,
    options: [.drawsAfterEndLocation]
  )
}

context.beginPDFPage(nil)
NSGraphicsContext.saveGraphicsState()
NSGraphicsContext.current = NSGraphicsContext(cgContext: context, flipped: false)
context.setFillColor(NSColor(calibratedRed: 0.976, green: 0.965, blue: 0.945, alpha: 1).cgColor)
context.fill(mediaBox)

drawGlow(
  center: CGPoint(x: 500, y: yFromTop(360)),
  radius: 275,
  color: NSColor(calibratedRed: 0.96, green: 0.58, blue: 0.50, alpha: 0.035)
)
drawGlow(
  center: CGPoint(x: 355, y: yFromTop(340)),
  radius: 155,
  color: NSColor(calibratedRed: 1.00, green: 0.80, blue: 0.74, alpha: 0.040)
)
drawGlow(
  center: CGPoint(x: 655, y: yFromTop(340)),
  radius: 155,
  color: NSColor(calibratedRed: 1.00, green: 0.80, blue: 0.74, alpha: 0.040)
)

drawCentered("Install Voice", top: 48, fontName: "Georgia-Bold", size: 39, color: NSColor(calibratedWhite: 0.13, alpha: 1))
drawCentered(
  "Drag Voice into your Applications folder to install.",
  top: 102,
  fontName: ".AppleSystemUIFont",
  size: 19,
  color: NSColor(calibratedWhite: 0.44, alpha: 1)
)
drawCentered("Built by Wistfare", top: 570, fontName: ".AppleSystemUIFont", size: 15, color: NSColor(calibratedWhite: 0.69, alpha: 1))

context.setStrokeColor(NSColor(calibratedRed: 0.93, green: 0.38, blue: 0.33, alpha: 0.90).cgColor)
context.setLineWidth(6)
context.setLineCap(.square)
context.move(to: CGPoint(x: 450, y: yFromTop(332)))
context.addLine(to: CGPoint(x: 548, y: yFromTop(332)))
context.move(to: CGPoint(x: 548, y: yFromTop(332)))
context.addLine(to: CGPoint(x: 520, y: yFromTop(304)))
context.move(to: CGPoint(x: 548, y: yFromTop(332)))
context.addLine(to: CGPoint(x: 520, y: yFromTop(360)))
context.strokePath()

NSGraphicsContext.restoreGraphicsState()
context.endPDFPage()
context.closePDF()
