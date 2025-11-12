// This file defines a custom SwiftUI layout for arranging tags (or chips) that wrap onto new lines when they run out of horizontal space.

import SwiftUI
struct TagFlowLayout: Layout {
    // spacing defines the horizontal and vertical spacing between tags
    var spacing: CGFloat = 8

    // Calculates the overall layout size based on subview sizes and wrapping logic
    func sizeThatFits(proposal: ProposedViewSize,
                      subviews: Subviews,
                      cache: inout ()) -> CGSize {
        // available width for layout; default to screen width minus padding if not specified
        let available = proposal.width ?? UIScreen.main.bounds.width - 32
        // x and y track current layout position; rowH tracks the current row height
        var x: CGFloat = 0, y: CGFloat = 0, rowH: CGFloat = 0
        for s in subviews {
            let sz = s.sizeThatFits(.unspecified)
            // If adding this subview exceeds available width, wrap to next line
            if x + sz.width > available { x = 0; y += rowH + spacing; rowH = 0 }
            // Update row height to max height of current row
            rowH = max(rowH, sz.height)
            // Advance x position by subview width plus spacing
            x += sz.width + spacing
        }
        // Return total size needed to fit all subviews with wrapping
        return .init(width: available, height: y + rowH)
    }

    // Positions each tag within the given bounds, moving to a new line when space runs out
    func placeSubviews(in bounds: CGRect,
                       proposal: ProposedViewSize,
                       subviews: Subviews,
                       cache: inout ()) {
        // x and y track current position within bounds; rowH tracks height of current row
        var x = bounds.minX, y = bounds.minY, rowH: CGFloat = 0
        for s in subviews {
            let sz = s.sizeThatFits(.unspecified)
            // If placing subview exceeds bounds, move to next line
            if x + sz.width > bounds.maxX { x = bounds.minX; y += rowH + spacing; rowH = 0 }
            // Place subview at current position with its size
            s.place(at: .init(x: x, y: y),
                    proposal: .init(width: sz.width, height: sz.height))
            // Advance x position by subview width plus spacing
            x += sz.width + spacing
            // Update row height to max height of current row
            rowH = max(rowH, sz.height)
        }
    }
}
