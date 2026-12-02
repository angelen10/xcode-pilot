// Copyright (c) 2026 Evgeniy Ivon. All rights reserved.

import AppKit

/// Draws the ordered project indicators and their fixed-width titles.
enum StatusIconRenderer {

    // MARK: - Internal methods
    static func image(for indicators: [StatusBarViewModel.Indicator], phase: Double) -> NSImage {
        let itemWidth = Constants.size.width + Constants.itemSpacing + Constants.titleWidth
        let size = NSSize(width: itemWidth * CGFloat(indicators.count), height: Constants.size.height)
        return NSImage(size: size, flipped: false) { _ in
            for (index, indicator) in indicators.enumerated() {
                let title = makeTitle(for: indicator)
                let titleWidth = min(ceil(title.size().width), Constants.titleWidth - Constants.titleSpacing)
                let titleSpacing = titleWidth > .zero ? Constants.titleSpacing : .zero
                let groupWidth = Constants.size.width + titleSpacing + titleWidth
                let x = CGFloat(index) * itemWidth + (itemWidth - groupWidth) / 2
                draw(indicator.icon, phase: phase, in: NSRect(origin: NSPoint(x: x, y: .zero), size: Constants.size))
                if let emoji = indicator.emoji {
                    let font = NSFont.systemFont(ofSize: Constants.emojiSize)
                    let badge = NSAttributedString(string: emoji, attributes: [.font: font])
                    badge.draw(at: NSPoint(x: x - Constants.emojiInset, y: Constants.size.height - badge.size().height))
                }
                if titleWidth > .zero {
                    let height = ceil(title.size().height)
                    let origin = NSPoint(x: x + Constants.size.width + titleSpacing, y: (Constants.size.height - height) / 2)
                    title.draw(in: NSRect(origin: origin, size: NSSize(width: titleWidth, height: height)))
                }
            }
            return true
        }
    }

    // MARK: - Private methods
    private static func makeTitle(for indicator: StatusBarViewModel.Indicator) -> NSAttributedString {
        let paragraph = NSMutableParagraphStyle()
        paragraph.lineBreakMode = .byTruncatingTail
        let attributes: [NSAttributedString.Key: Any] = [
            .font: NSFont.monospacedDigitSystemFont(ofSize: Constants.titleFontSize, weight: .medium),
            .foregroundColor: indicator.isTitleAlert ? Colors.failure.nsColor : NSColor.labelColor,
            .paragraphStyle: paragraph
        ]
        return NSAttributedString(string: indicator.title, attributes: attributes)
    }

    private static func draw(_ state: StatusIconState, phase: Double, in rect: NSRect) {
        switch state {
        case .idle:
            drawSymbol(Constants.idleSymbol, pointSize: Constants.largeSymbolSize, color: .labelColor, in: rect)
        case .working(let work, let progress):
            drawSymbol(work.symbolName, pointSize: Constants.smallSymbolSize, color: .labelColor, in: rect)
            drawRing(progress: progress, phase: phase, in: rect)
        case .running:
            drawSymbol(Constants.runningSymbol, pointSize: Constants.smallSymbolSize, color: .labelColor, in: rect)
            drawPulse(phase: phase, in: rect)
        case .succeeded:
            drawSymbol(Constants.idleSymbol, pointSize: Constants.largeSymbolSize, color: .labelColor, in: rect)
            drawBadge(symbol: Constants.successBadgeSymbol, color: Colors.success.nsColor, in: rect)
        case .failed:
            drawSymbol(Constants.idleSymbol, pointSize: Constants.largeSymbolSize, color: .labelColor, in: rect)
            drawBadge(symbol: Constants.failureBadgeSymbol, color: Colors.failure.nsColor, in: rect)
        }
    }

    private static func drawSymbol(_ name: String, pointSize: CGFloat, color: NSColor, in rect: NSRect) {
        let configuration = NSImage.SymbolConfiguration(pointSize: pointSize, weight: .semibold)
            .applying(NSImage.SymbolConfiguration(paletteColors: [color]))
        guard let symbol = NSImage(systemSymbolName: name, accessibilityDescription: nil)?.withSymbolConfiguration(configuration) else {
            return
        }
        let origin = NSPoint(x: rect.midX - symbol.size.width / 2, y: rect.midY - symbol.size.height / 2)
        symbol.draw(in: NSRect(origin: origin, size: symbol.size))
    }

    private static func drawRing(progress: Double?, phase: Double, in rect: NSRect) {
        let center = NSPoint(x: rect.midX, y: rect.midY)
        let radius = rect.width / 2 - Constants.ringWidth

        let track = NSBezierPath()
        track.appendArc(withCenter: center, radius: radius, startAngle: .zero, endAngle: Constants.fullCircle)
        track.lineWidth = Constants.ringWidth
        NSColor.labelColor.withAlphaComponent(Constants.trackAlpha).setStroke()
        track.stroke()

        let arc = NSBezierPath()
        if let progress {
            // Clockwise from the top
            let end = Constants.topAngle - Constants.fullCircle * CGFloat(max(progress, Constants.minimalVisibleProgress))
            arc.appendArc(withCenter: center, radius: radius, startAngle: Constants.topAngle, endAngle: end, clockwise: true)
        } else {
            let start = Constants.topAngle - Constants.fullCircle * CGFloat(phase)
            arc.appendArc(withCenter: center, radius: radius, startAngle: start, endAngle: start - Constants.spinnerArc, clockwise: true)
        }
        arc.lineWidth = Constants.ringWidth
        arc.lineCapStyle = .round
        NSColor.labelColor.setStroke()
        arc.stroke()
    }

    private static func drawPulse(phase: Double, in rect: NSRect) {
        let center = NSPoint(x: rect.midX, y: rect.midY)
        let radius = rect.width / 2 - Constants.ringWidth
        let ring = NSBezierPath()
        ring.appendArc(withCenter: center, radius: radius, startAngle: .zero, endAngle: Constants.fullCircle)
        ring.lineWidth = Constants.ringWidth
        // Breathes between half and full opacity
        let alpha = Constants.pulseMinimalAlpha + (1 - Constants.pulseMinimalAlpha) * (0.5 + 0.5 * sin(phase * 2 * .pi))
        NSColor.labelColor.withAlphaComponent(alpha).setStroke()
        ring.stroke()
    }

    private static func drawBadge(symbol: String, color: NSColor, in rect: NSRect) {
        let diameter = Constants.badgeDiameter
        let badgeRect = NSRect(x: rect.maxX - diameter, y: rect.minY, width: diameter, height: diameter)

        // A gap around the badge keeps it apart from the glyph under it
        if let context = NSGraphicsContext.current {
            context.saveGraphicsState()
            context.compositingOperation = .destinationOut
            NSBezierPath(ovalIn: badgeRect.insetBy(dx: -Constants.badgeGap, dy: -Constants.badgeGap)).fill()
            context.restoreGraphicsState()
        }

        color.setFill()
        NSBezierPath(ovalIn: badgeRect).fill()
        drawSymbol(symbol, pointSize: Constants.badgeSymbolSize, color: .white, in: badgeRect)
    }

}

private enum Constants {
    static let itemSpacing: CGFloat = 5
    static let titleWidth: CGFloat = 58
    static let emojiSize: CGFloat = 9
    static let emojiInset: CGFloat = 2
    static let titleSpacing: CGFloat = 3
    static let titleFontSize: CGFloat = 11
    static let size = NSSize(width: 18, height: 18)
    static let idleSymbol = "hammer.fill"
    static let runningSymbol = "play.fill"
    static let successBadgeSymbol = "checkmark"
    static let failureBadgeSymbol = "xmark"
    static let largeSymbolSize: CGFloat = 13
    static let smallSymbolSize: CGFloat = 8
    static let badgeSymbolSize: CGFloat = 5
    static let ringWidth: CGFloat = 1.6
    static let trackAlpha: CGFloat = 0.25
    static let fullCircle: CGFloat = 360
    static let topAngle: CGFloat = 90
    static let spinnerArc: CGFloat = 110
    static let minimalVisibleProgress = 0.03
    static let pulseMinimalAlpha: CGFloat = 0.35
    static let badgeDiameter: CGFloat = 9
    static let badgeGap: CGFloat = 1.2
}
