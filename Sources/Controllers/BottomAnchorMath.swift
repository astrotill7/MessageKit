//
//  BottomAnchorMath.swift
//  MessageKit
//

import CoreGraphics

/// What `BottomAnchorMath` needs to know about a scroll view, as plain values.
public struct ScrollGeometry: Equatable, Sendable {
    public var contentHeight: CGFloat
    public var boundsSize: CGSize
    /// The scroll view's `adjustedContentInset.top`.
    public var adjustedTop: CGFloat
    /// The scroll view's `adjustedContentInset.bottom`.
    public var adjustedBottom: CGFloat

    public init(contentHeight: CGFloat, boundsSize: CGSize, adjustedTop: CGFloat, adjustedBottom: CGFloat) {
        self.contentHeight = contentHeight
        self.boundsSize = boundsSize
        self.adjustedTop = adjustedTop
        self.adjustedBottom = adjustedBottom
    }
}

/// The geometry behind `ChatBottomAnchor`: where the content offset goes when the bottom
/// inset (input bar + keyboard) or the visible area changes. Pure: no UIKit objects, no state.
public enum BottomAnchorMath {
    /// How close to the bottom still counts as "at the bottom".
    public static let defaultThreshold: CGFloat = 60

    /// The offset that shows the top of the content.
    public static func topOffsetY(_ geometry: ScrollGeometry) -> CGFloat {
        -geometry.adjustedTop
    }

    /// The offset that shows the content's bottom edge right above the bottom inset.
    /// Content shorter than the visible area stays at the top.
    public static func bottomOffsetY(_ geometry: ScrollGeometry) -> CGFloat {
        max(topOffsetY(geometry), geometry.contentHeight + geometry.adjustedBottom - geometry.boundsSize.height)
    }

    public static func clampedOffsetY(_ offsetY: CGFloat, in geometry: ScrollGeometry) -> CGFloat {
        min(max(offsetY, topOffsetY(geometry)), bottomOffsetY(geometry))
    }

    public static func isNearBottom(
        offsetY: CGFloat,
        in geometry: ScrollGeometry,
        threshold: CGFloat = defaultThreshold
    ) -> Bool {
        bottomOffsetY(geometry) - offsetY <= threshold
    }

    /// Height of the area between the top and bottom insets.
    public static func visibleHeight(_ geometry: ScrollGeometry) -> CGFloat {
        geometry.boundsSize.height - geometry.adjustedTop - geometry.adjustedBottom
    }

    /// Where an animated scroll to the bottom starts: never more than one visible height above
    /// the bottom (and never above the top). An offset that is already closer, or past the
    /// bottom, is left alone.
    ///
    /// Farther away, `UIView.animate` would slide across content with no cells laid out
    /// (the model offset is final at once), so the caller jumps here first, unanimated.
    public static func animationStartOffsetY(from offsetY: CGFloat, in geometry: ScrollGeometry) -> CGFloat {
        let oneScreenAbove = max(topOffsetY(geometry), bottomOffsetY(geometry) - visibleHeight(geometry))
        return max(offsetY, oneScreenAbove)
    }

    /// The offset after the geometry changed from `old` to `new`.
    /// - Pinned: keeps its distance from the bottom. A width change reflows the content, so a
    ///   kept distance means nothing: it goes to the bottom. Pinned but farther than the
    ///   threshold means an animated scroll to the bottom is still under way: it goes to the bottom.
    /// - Not pinned: keeps its offset, clamped to the new range.
    public static func offsetY(
        from old: ScrollGeometry,
        to new: ScrollGeometry,
        offsetY: CGFloat,
        wasPinned: Bool
    ) -> CGFloat {
        guard wasPinned else { return clampedOffsetY(offsetY, in: new) }
        guard
            old.boundsSize.width == new.boundsSize.width,
            isNearBottom(offsetY: offsetY, in: old)
        else { return bottomOffsetY(new) }
        let distanceFromBottom = bottomOffsetY(old) - offsetY
        return clampedOffsetY(bottomOffsetY(new) - distanceFromBottom, in: new)
    }
}
