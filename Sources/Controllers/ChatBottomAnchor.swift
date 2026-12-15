//
//  ChatBottomAnchor.swift
//  MessageKit
//

import UIKit

/// Keeps a chat's last message in place above its input bar.
///
/// It owns the scroll view's bottom inset, measured from how far the input bar (`container`)
/// overlaps the scroll view, and remembers whether the user is at the bottom ("pinned").
/// When the inset or the visible area changes, a pinned chat keeps its distance from the
/// bottom and an unpinned one keeps its offset. Content growth is not its business: the app
/// follows new content with `followIfPinned(animated:)`.
///
/// Only the user's own scrolling changes the pin, plus `scrollToBottom(animated:)`, which pins.
/// Works with any scroll view and any container, and holds both weakly.
@MainActor
public final class ChatBottomAnchor {

    // MARK: Lifecycle

    public init(scrollView: UIScrollView, container: UIView) {
        self.scrollView = scrollView
        self.container = container
    }

    // MARK: Public

    public private(set) weak var scrollView: UIScrollView?
    public private(set) weak var container: UIView?

    /// Whether the user's finger is moving the scroll view. While it is, a layout change only
    /// updates the inset and leaves the offset to the finger. Settable so tests can say so:
    /// UIKit's `isTracking`, `isDragging` and `isDecelerating` are read-only.
    public var isUserDriving: @MainActor (UIScrollView) -> Bool = { scrollView in
        scrollView.isTracking || scrollView.isDragging || scrollView.isDecelerating
    }

    /// True while the user is at the bottom. Starts true: a chat opens at its latest message.
    public private(set) var isPinnedToBottom = true

    /// Call after every layout pass (`viewDidLayoutSubviews`). Sets the bottom inset and keeps
    /// the content in place when the inset or the scroll view's size changed.
    public func layoutDidChange() {
        guard let scrollView, let inset = bottomInset(of: scrollView) else { return }
        // Read before the inset changes: UIKit clamps the offset itself when the inset shrinks
        let offsetY = scrollView.contentOffset.y
        if scrollView.contentInset.bottom != inset {
            scrollView.contentInset.bottom = inset
        }
        if scrollView.verticalScrollIndicatorInsets.bottom != inset {
            scrollView.verticalScrollIndicatorInsets.bottom = inset
        }
        let new = Self.geometry(of: scrollView)
        defer { lastGeometry = new }
        guard
            var old = lastGeometry,
            old.adjustedBottom != new.adjustedBottom || old.boundsSize != new.boundsSize
        else { return }
        guard !isUserDriving(scrollView) else {
            // The finger owns the offset: undo UIKit's clamp
            setOffsetY(offsetY, of: scrollView)
            return
        }
        // Compare at today's content height: following new content is the app's call
        old.contentHeight = new.contentHeight
        let target = BottomAnchorMath.offsetY(from: old, to: new, offsetY: offsetY, wasPinned: isPinnedToBottom)
        setOffsetY(target, of: scrollView)
    }

    /// Call from `scrollViewDidScroll`. A user-driven scroll pins near the bottom and unpins
    /// elsewhere; any other scroll leaves the pin alone.
    public func scrollViewDidScroll() {
        guard let scrollView, isUserDriving(scrollView) else { return }
        isPinnedToBottom = BottomAnchorMath.isNearBottom(
            offsetY: scrollView.contentOffset.y,
            in: Self.geometry(of: scrollView)
        )
    }

    /// Call from `scrollViewDidScrollToTop`: a status-bar tap moves away from the bottom without a drag.
    public func scrollViewDidScrollToTop() {
        isPinnedToBottom = false
    }

    /// Pins and goes to the bottom. For send and the first load.
    ///
    /// The offset is final when this returns, animated or not. An animated call only animates
    /// the way there: UIKit's own `setContentOffset(_:animated: true)` keeps the offset in
    /// flight for the length of the animation, and a snapshot apply in that time cancels it.
    ///
    /// From farther than one screen it first jumps, unanimated, to one screen above the bottom:
    /// the model offset is final at once, so a longer slide would cross content with no cells.
    public func scrollToBottom(animated: Bool) {
        isPinnedToBottom = true
        guard let scrollView else { return }
        guard animated else {
            moveToBottom(of: scrollView)
            return
        }
        jumpToAnimationStart(of: scrollView)
        // Everything that touches the scroll view happens inside the block, in one go:
        // nothing can run between working out where the bottom is and going there
        UIView.animate(
            withDuration: Self.scrollAnimationDuration,
            delay: 0,
            options: [.beginFromCurrentState, .allowUserInteraction, .curveEaseOut]
        ) {
            self.moveToBottom(of: scrollView)
        }
    }

    /// Goes to the bottom only when pinned, and never pins. For everything a reply does.
    public func followIfPinned(animated: Bool) {
        guard isPinnedToBottom else { return }
        scrollToBottom(animated: animated)
    }

    // MARK: Private

    private static let scrollAnimationDuration: TimeInterval = 0.25

    private var lastGeometry: ScrollGeometry?

    /// Lays out, then puts the offset at the bottom. Safe inside an animation block: the
    /// layout pass is kept out of the animation, so only the offset change animates.
    private func moveToBottom(of scrollView: UIScrollView) {
        UIView.performWithoutAnimation { scrollView.layoutIfNeeded() }
        setOffsetY(BottomAnchorMath.bottomOffsetY(Self.geometry(of: scrollView)), of: scrollView)
    }

    /// Lays out, then jumps (never animated) to where the animated part may start.
    private func jumpToAnimationStart(of scrollView: UIScrollView) {
        UIView.performWithoutAnimation {
            scrollView.layoutIfNeeded()
            let start = BottomAnchorMath.animationStartOffsetY(
                from: scrollView.contentOffset.y,
                in: Self.geometry(of: scrollView)
            )
            setOffsetY(start, of: scrollView)
        }
    }

    private static func geometry(of scrollView: UIScrollView) -> ScrollGeometry {
        ScrollGeometry(
            contentHeight: scrollView.contentSize.height,
            boundsSize: scrollView.bounds.size,
            adjustedTop: scrollView.adjustedContentInset.top,
            adjustedBottom: scrollView.adjustedContentInset.bottom
        )
    }

    /// How far the container overlaps the scroll view, in the scroll view's parent, minus what
    /// UIKit already adds on its own (the bottom safe area).
    private func bottomInset(of scrollView: UIScrollView) -> CGFloat? {
        guard let container, let parent = scrollView.superview, container.superview != nil else { return nil }
        let barTop = container.convert(container.bounds, to: parent).minY
        let overlap = scrollView.frame.maxY - barTop
        let automatic = scrollView.adjustedContentInset.bottom - scrollView.contentInset.bottom
        return max(0, overlap - automatic)
    }

    /// Never UIKit-animated: see `scrollToBottom(animated:)`.
    private func setOffsetY(_ offsetY: CGFloat, of scrollView: UIScrollView) {
        guard scrollView.contentOffset.y != offsetY else { return }
        scrollView.setContentOffset(CGPoint(x: scrollView.contentOffset.x, y: offsetY), animated: false)
    }
}
