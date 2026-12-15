import UIKit
import XCTest
@testable import MessageKit

/// `ChatBottomAnchor` with a plain scroll view and a plain container whose frame the tests
/// move, the way the keyboard and the growing input bar move the real one.
///
/// Geometry: scroll view 390 x 844 at the top of the host, no automatic insets, content 2000
/// tall. Bar at rest: container 60 tall at y 784, so the inset is 60 and the bottom offset is
/// 2000 + 60 - 844 = 1216. Keyboard up: container at y 484, inset 360, bottom offset 1516.
@MainActor
final class ChatBottomAnchorTests: XCTestCase {

    // MARK: - Fixture

    @MainActor
    private struct Fixture {
        let window: UIWindow
        let scrollView: UIScrollView
        let container: UIView
        let anchor: ChatBottomAnchor
        let driving: DrivingSwitch

        /// Content bottom edge in the host's coordinates.
        var contentBottomInHost: CGFloat {
            scrollView.frame.minY + scrollView.contentSize.height - scrollView.contentOffset.y
        }

        /// Gap between the content's bottom edge and the top of the bar.
        var gapAboveBar: CGFloat {
            container.frame.minY - contentBottomInHost
        }

        func moveBar(toY y: CGFloat, height: CGFloat = 60) {
            container.frame = CGRect(x: 0, y: y, width: 390, height: height)
            anchor.layoutDidChange()
        }

        /// A finger drag to `offsetY`, ending there.
        func userScroll(to offsetY: CGFloat) {
            driving.isOn = true
            scrollView.setContentOffset(CGPoint(x: 0, y: offsetY), animated: false)
            anchor.scrollViewDidScroll()
            driving.isOn = false
        }
    }

    /// Lets a test say "the user's finger is on the scroll view" without touching UIKit's
    /// read-only `isTracking` / `isDragging` / `isDecelerating`.
    @MainActor
    private final class DrivingSwitch {
        var isOn = false
    }

    /// Records every offset the scroll view reports, in order.
    @MainActor
    private final class OffsetSpy: NSObject, UIScrollViewDelegate {
        private(set) var offsets: [CGFloat] = []

        func scrollViewDidScroll(_ scrollView: UIScrollView) {
            offsets.append(scrollView.contentOffset.y)
        }
    }

    private var windows: [UIWindow] = []

    override func tearDown() async throws {
        windows.forEach { $0.isHidden = true }
        windows.removeAll()
        try await super.tearDown()
    }

    private func makeFixture(contentHeight: CGFloat = 2000) -> Fixture {
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 390, height: 844))
        let host = UIViewController()
        window.rootViewController = host
        window.makeKeyAndVisible()
        windows.append(window)

        let scrollView = UIScrollView(frame: CGRect(x: 0, y: 0, width: 390, height: 844))
        scrollView.contentInsetAdjustmentBehavior = .never
        scrollView.contentSize = CGSize(width: 390, height: contentHeight)
        let container = UIView(frame: CGRect(x: 0, y: 784, width: 390, height: 60))
        host.view.addSubview(scrollView)
        host.view.addSubview(container)

        let driving = DrivingSwitch()
        let anchor = ChatBottomAnchor(scrollView: scrollView, container: container)
        anchor.isUserDriving = { _ in driving.isOn }
        anchor.layoutDidChange()
        anchor.scrollToBottom(animated: false)
        return Fixture(window: window, scrollView: scrollView, container: container, anchor: anchor, driving: driving)
    }

    // MARK: - Inset

    func testInsetIsTheBarsOverlapWithTheScrollView() {
        let fixture = makeFixture()
        XCTAssertEqual(fixture.scrollView.contentInset.bottom, 60)
        XCTAssertEqual(fixture.scrollView.verticalScrollIndicatorInsets.bottom, 60)

        fixture.moveBar(toY: 484)
        XCTAssertEqual(fixture.scrollView.contentInset.bottom, 360)
        XCTAssertEqual(fixture.scrollView.verticalScrollIndicatorInsets.bottom, 360)
    }

    func testStartsPinnedAtTheBottomAfterScrollToBottom() {
        let fixture = makeFixture()
        XCTAssertTrue(fixture.anchor.isPinnedToBottom)
        XCTAssertEqual(fixture.scrollView.contentOffset.y, 1216)
        XCTAssertEqual(fixture.gapAboveBar, 0)
    }

    // MARK: - Pinned

    func testPinnedKeepsTheGapAboveTheBarWhenTheKeyboardOpensAndCloses() {
        let fixture = makeFixture()
        let gap = fixture.gapAboveBar

        fixture.moveBar(toY: 484)
        XCTAssertEqual(fixture.gapAboveBar, gap)
        XCTAssertEqual(fixture.scrollView.contentOffset.y, 1516)

        fixture.moveBar(toY: 784)
        XCTAssertEqual(fixture.gapAboveBar, gap)
        XCTAssertEqual(fixture.scrollView.contentOffset.y, 1216)
        XCTAssertTrue(fixture.anchor.isPinnedToBottom)
    }

    func testPinnedKeepsTheGapAboveTheBarWhenTheBarGrows() {
        let fixture = makeFixture()
        let gap = fixture.gapAboveBar
        // Five lines of text: the bar grows upward by 80
        fixture.moveBar(toY: 704, height: 140)
        XCTAssertEqual(fixture.gapAboveBar, gap)
        XCTAssertTrue(fixture.anchor.isPinnedToBottom)
    }

    /// Rotation, an iPad window resize, a sheet detent: pinned stays at the bottom.
    func testPinnedStaysAtTheBottomWhenTheScrollViewIsResized() {
        let fixture = makeFixture()
        fixture.scrollView.frame = CGRect(x: 0, y: 0, width: 390, height: 600)
        fixture.moveBar(toY: 540)
        XCTAssertEqual(fixture.scrollView.contentInset.bottom, 60)
        XCTAssertEqual(fixture.scrollView.contentOffset.y, 2000 + 60 - 600)
        XCTAssertTrue(fixture.anchor.isPinnedToBottom)
    }

    // MARK: - Not pinned

    func testScrollingUpUnpins() {
        let fixture = makeFixture()
        XCTAssertTrue(fixture.anchor.isPinnedToBottom, "precondition")
        fixture.userScroll(to: 500)
        XCTAssertFalse(fixture.anchor.isPinnedToBottom)
    }

    func testScrollingBackNearTheBottomPinsAgain() {
        let fixture = makeFixture()
        fixture.userScroll(to: 500)
        fixture.userScroll(to: 1216 - 30)
        XCTAssertTrue(fixture.anchor.isPinnedToBottom)
    }

    func testNotPinnedKeepsItsOffsetWhenTheKeyboardOpens() {
        let fixture = makeFixture()
        fixture.userScroll(to: 500)

        fixture.moveBar(toY: 484)
        XCTAssertEqual(fixture.scrollView.contentInset.bottom, 360)
        XCTAssertEqual(fixture.scrollView.contentOffset.y, 500)
        XCTAssertFalse(fixture.anchor.isPinnedToBottom)
    }

    func testNotPinnedKeepsItsOffsetWhenTheBarGrows() {
        let fixture = makeFixture()
        fixture.userScroll(to: 500)
        fixture.moveBar(toY: 704, height: 140)
        XCTAssertEqual(fixture.scrollView.contentInset.bottom, 140)
        XCTAssertEqual(fixture.scrollView.contentOffset.y, 500)
    }

    /// Only the user moves the pin: a scroll that is not driven by a finger leaves it alone.
    func testAProgrammaticScrollDoesNotChangeThePin() {
        let fixture = makeFixture()
        fixture.scrollView.setContentOffset(CGPoint(x: 0, y: 500), animated: false)
        fixture.anchor.scrollViewDidScroll()
        XCTAssertTrue(fixture.anchor.isPinnedToBottom)
    }

    /// A status-bar tap scrolls to the top without a drag; it must still unpin.
    func testScrollToTopUnpins() {
        let fixture = makeFixture()
        XCTAssertTrue(fixture.anchor.isPinnedToBottom, "precondition")
        fixture.scrollView.setContentOffset(.zero, animated: false)
        fixture.anchor.scrollViewDidScroll()
        fixture.anchor.scrollViewDidScrollToTop()
        XCTAssertFalse(fixture.anchor.isPinnedToBottom)
    }

    // MARK: - The finger wins

    /// During an interactive dismiss the bar moves under the finger: the inset follows, the
    /// offset is left to the finger.
    func testWhileTheUserIsDrivingOnlyTheInsetChanges() {
        let fixture = makeFixture()
        fixture.moveBar(toY: 484)
        XCTAssertEqual(fixture.scrollView.contentOffset.y, 1516)

        fixture.driving.isOn = true
        fixture.moveBar(toY: 634)
        XCTAssertEqual(fixture.scrollView.contentInset.bottom, 210)
        XCTAssertEqual(fixture.scrollView.contentOffset.y, 1516)
    }

    func testTheDefaultDrivingCheckIsOffForAnIdleScrollView() {
        let scrollView = UIScrollView()
        let anchor = ChatBottomAnchor(scrollView: scrollView, container: UIView())
        XCTAssertFalse(anchor.isUserDriving(scrollView))
    }

    // MARK: - Verbs

    func testFollowIfPinnedFollowsGrowingContent() {
        let fixture = makeFixture()
        fixture.scrollView.contentSize.height = 2500
        fixture.anchor.followIfPinned(animated: false)
        XCTAssertEqual(fixture.scrollView.contentOffset.y, 2500 + 60 - 844)
        XCTAssertTrue(fixture.anchor.isPinnedToBottom)
    }

    func testFollowIfPinnedDoesNothingWhenNotPinnedAndDoesNotPin() {
        let fixture = makeFixture()
        XCTAssertTrue(fixture.anchor.isPinnedToBottom, "precondition")
        fixture.userScroll(to: 500)
        fixture.scrollView.contentSize.height = 2500

        fixture.anchor.followIfPinned(animated: false)
        XCTAssertEqual(fixture.scrollView.contentOffset.y, 500)
        XCTAssertFalse(fixture.anchor.isPinnedToBottom)
    }

    func testScrollToBottomPinsAndGoesToTheBottom() {
        let fixture = makeFixture()
        fixture.userScroll(to: 500)
        fixture.scrollView.contentSize.height = 2500

        fixture.anchor.scrollToBottom(animated: false)
        XCTAssertTrue(fixture.anchor.isPinnedToBottom)
        XCTAssertEqual(fixture.scrollView.contentOffset.y, 2500 + 60 - 844)
    }

    func testScrollToBottomWithShortContentStaysAtTheTop() {
        let fixture = makeFixture(contentHeight: 300)
        fixture.anchor.scrollToBottom(animated: false)
        XCTAssertEqual(fixture.scrollView.contentOffset.y, 0)
        XCTAssertTrue(fixture.anchor.isPinnedToBottom)
    }

    // MARK: - Animated verbs

    /// The offset is final when the call returns: an animated scroll must not leave the offset
    /// "in flight", where a snapshot apply or a layout pass can cancel it.
    func testAnimatedScrollToBottomLandsAtOnceAndPins() {
        let fixture = makeFixture()
        fixture.userScroll(to: 500)
        XCTAssertFalse(fixture.anchor.isPinnedToBottom, "precondition")
        fixture.scrollView.contentSize.height = 2500

        fixture.anchor.scrollToBottom(animated: true)
        XCTAssertEqual(fixture.scrollView.contentOffset.y, 2500 + 60 - 844)
        XCTAssertTrue(fixture.anchor.isPinnedToBottom)
    }

    func testAnimatedFollowIfPinnedLandsAtOnce() {
        let fixture = makeFixture()
        fixture.scrollView.contentSize.height = 2500

        fixture.anchor.followIfPinned(animated: true)
        XCTAssertEqual(fixture.scrollView.contentOffset.y, 2500 + 60 - 844)
        XCTAssertTrue(fixture.anchor.isPinnedToBottom)
    }

    /// A long animated jump only animates the last screen: UIKit sets the model offset at once,
    /// so a far start leaves no cells on screen while the animation crosses the distance (L1).
    /// Content 2500: bottom 1716, visible height 844 - 60 = 784, one screen above = 932.
    func testAnimatedScrollToBottomFromFarAwayJumpsToOneScreenAboveFirst() {
        let fixture = makeFixture()
        fixture.userScroll(to: 500)
        fixture.scrollView.contentSize.height = 2500
        let spy = OffsetSpy()
        fixture.scrollView.delegate = spy

        fixture.anchor.scrollToBottom(animated: true)
        XCTAssertEqual(spy.offsets, [932, 1716])
        XCTAssertTrue(fixture.anchor.isPinnedToBottom)
    }

    func testAnimatedScrollToBottomFromWithinOneScreenAnimatesStraightThere() {
        let fixture = makeFixture()
        fixture.userScroll(to: 1000)
        fixture.scrollView.contentSize.height = 2500
        let spy = OffsetSpy()
        fixture.scrollView.delegate = spy

        fixture.anchor.scrollToBottom(animated: true)
        XCTAssertEqual(spy.offsets, [1716])
    }

    func testAnimatedFollowIfPinnedDoesNothingWhenNotPinned() {
        let fixture = makeFixture()
        fixture.userScroll(to: 500)
        fixture.scrollView.contentSize.height = 2500

        fixture.anchor.followIfPinned(animated: true)
        XCTAssertEqual(fixture.scrollView.contentOffset.y, 500)
        XCTAssertFalse(fixture.anchor.isPinnedToBottom)
    }

    // MARK: - Ownership

    func testHoldsItsViewsWeakly() {
        weak var releasedScrollView: UIScrollView?
        weak var releasedContainer: UIView?
        var anchor: ChatBottomAnchor?
        autoreleasepool {
            let scrollView = UIScrollView()
            let container = UIView()
            anchor = ChatBottomAnchor(scrollView: scrollView, container: container)
            releasedScrollView = scrollView
            releasedContainer = container
        }
        XCTAssertNotNil(anchor)
        XCTAssertNil(releasedScrollView)
        XCTAssertNil(releasedContainer)
        XCTAssertNil(anchor?.scrollView)
        // With its views gone every call is a no-op
        anchor?.layoutDidChange()
        anchor?.scrollToBottom(animated: false)
    }
}
