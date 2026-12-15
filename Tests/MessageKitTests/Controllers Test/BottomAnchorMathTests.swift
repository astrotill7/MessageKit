import CoreGraphics
import XCTest
@testable import MessageKit

/// The pure geometry behind `ChatBottomAnchor`: where the content offset goes when the
/// bottom inset (input bar + keyboard) or the visible area changes.
///
/// Reference geometry: content 2000 tall, a 390 x 700 viewport, 100 on top (navigation
/// bar), 80 at the bottom (the bar). Top offset -100, bottom offset 2000 + 80 - 700 = 1380.
final class BottomAnchorMathTests: XCTestCase {

    private static let base = ScrollGeometry(
        contentHeight: 2000,
        boundsSize: CGSize(width: 390, height: 700),
        adjustedTop: 100,
        adjustedBottom: 80
    )

    private static func with(
        contentHeight: CGFloat? = nil,
        boundsSize: CGSize? = nil,
        adjustedBottom: CGFloat? = nil
    ) -> ScrollGeometry {
        var geometry = base
        if let contentHeight { geometry.contentHeight = contentHeight }
        if let boundsSize { geometry.boundsSize = boundsSize }
        if let adjustedBottom { geometry.adjustedBottom = adjustedBottom }
        return geometry
    }

    // MARK: - Range

    func testTopOffsetIsMinusTheTopInset() {
        XCTAssertEqual(BottomAnchorMath.topOffsetY(Self.base), -100)
    }

    func testBottomOffsetShowsTheContentsBottomEdgeAboveTheBottomInset() {
        XCTAssertEqual(BottomAnchorMath.bottomOffsetY(Self.base), 1380)
    }

    func testBottomOffsetOfShortContentIsTheTopOffset() {
        let short = Self.with(contentHeight: 150)
        XCTAssertEqual(BottomAnchorMath.bottomOffsetY(short), -100)
    }

    func testClampKeepsTheOffsetInRange() {
        XCTAssertEqual(BottomAnchorMath.clampedOffsetY(-150, in: Self.base), -100)
        XCTAssertEqual(BottomAnchorMath.clampedOffsetY(500, in: Self.base), 500)
        XCTAssertEqual(BottomAnchorMath.clampedOffsetY(1500, in: Self.base), 1380)
    }

    // MARK: - Near bottom

    func testNearBottomUsesTheThreshold() {
        XCTAssertEqual(BottomAnchorMath.defaultThreshold, 60)
        XCTAssertTrue(BottomAnchorMath.isNearBottom(offsetY: 1380, in: Self.base))
        XCTAssertTrue(BottomAnchorMath.isNearBottom(offsetY: 1330, in: Self.base))
        XCTAssertFalse(BottomAnchorMath.isNearBottom(offsetY: 1310, in: Self.base))
        XCTAssertTrue(BottomAnchorMath.isNearBottom(offsetY: 1310, in: Self.base, threshold: 80))
    }

    func testShortContentIsAlwaysNearBottom() {
        let short = Self.with(contentHeight: 150)
        XCTAssertTrue(BottomAnchorMath.isNearBottom(offsetY: -100, in: short))
    }

    // MARK: - Bottom inset changes (keyboard, bar growing)

    func testPinnedAtTheBottomFollowsAGrowingInset() {
        let keyboardUp = Self.with(adjustedBottom: 380)
        let offset = BottomAnchorMath.offsetY(from: Self.base, to: keyboardUp, offsetY: 1380, wasPinned: true)
        XCTAssertEqual(offset, 1680)
    }

    func testPinnedAtTheBottomFollowsAShrinkingInset() {
        let keyboardUp = Self.with(adjustedBottom: 380)
        let offset = BottomAnchorMath.offsetY(from: keyboardUp, to: Self.base, offsetY: 1680, wasPinned: true)
        XCTAssertEqual(offset, 1380)
    }

    /// Pinned but 20 above the bottom (inside the threshold): the gap is kept.
    func testPinnedNearTheBottomKeepsItsDistanceFromTheBottom() {
        let taller = Self.with(adjustedBottom: 130)
        let offset = BottomAnchorMath.offsetY(from: Self.base, to: taller, offsetY: 1360, wasPinned: true)
        XCTAssertEqual(offset, 1410)
    }

    /// Pinned but far from the bottom: an animated scroll to the bottom is still under way
    /// (send). A layout change mid-flight must not freeze it there: go to the bottom.
    func testPinnedFarFromTheBottomGoesToTheBottom() {
        let smaller = Self.with(adjustedBottom: 60)
        let offset = BottomAnchorMath.offsetY(from: Self.base, to: smaller, offsetY: 238, wasPinned: true)
        XCTAssertEqual(offset, 1360)
    }

    func testNotPinnedKeepsItsOffsetWhenTheInsetGrows() {
        let keyboardUp = Self.with(adjustedBottom: 380)
        let offset = BottomAnchorMath.offsetY(from: Self.base, to: keyboardUp, offsetY: 500, wasPinned: false)
        XCTAssertEqual(offset, 500)
    }

    /// Unpinned at the bottom of the old range: when the range shrinks the offset is clamped.
    func testNotPinnedIsClampedWhenTheInsetShrinks() {
        let keyboardUp = Self.with(adjustedBottom: 380)
        let offset = BottomAnchorMath.offsetY(from: keyboardUp, to: Self.base, offsetY: 1680, wasPinned: false)
        XCTAssertEqual(offset, 1380)
    }

    func testNotPinnedAboveTheTopIsClampedToTheTop() {
        let offset = BottomAnchorMath.offsetY(from: Self.base, to: Self.base, offsetY: -150, wasPinned: false)
        XCTAssertEqual(offset, -100)
    }

    func testShortContentStaysAtTheTopWhetherPinnedOrNot() {
        let short = Self.with(contentHeight: 150)
        let shortKeyboardUp = ScrollGeometry(
            contentHeight: 150,
            boundsSize: short.boundsSize,
            adjustedTop: 100,
            adjustedBottom: 380
        )
        XCTAssertEqual(BottomAnchorMath.offsetY(from: short, to: shortKeyboardUp, offsetY: -100, wasPinned: true), -100)
        XCTAssertEqual(BottomAnchorMath.offsetY(from: short, to: shortKeyboardUp, offsetY: -100, wasPinned: false), -100)
    }

    // MARK: - Bounds size changes (sheet detent, iPad window, rotation)

    func testPinnedStaysAtTheBottomWhenTheBoundsGetTaller() {
        let taller = Self.with(boundsSize: CGSize(width: 390, height: 800))
        let offset = BottomAnchorMath.offsetY(from: Self.base, to: taller, offsetY: 1380, wasPinned: true)
        XCTAssertEqual(offset, 1280)
    }

    func testNotPinnedKeepsItsOffsetWhenTheBoundsGetTaller() {
        let taller = Self.with(boundsSize: CGSize(width: 390, height: 800))
        let offset = BottomAnchorMath.offsetY(from: Self.base, to: taller, offsetY: 500, wasPinned: false)
        XCTAssertEqual(offset, 500)
    }

    func testNotPinnedIsClampedWhenTheBoundsGetTaller() {
        let taller = Self.with(boundsSize: CGSize(width: 390, height: 800))
        let offset = BottomAnchorMath.offsetY(from: Self.base, to: taller, offsetY: 1380, wasPinned: false)
        XCTAssertEqual(offset, 1280)
    }

    /// A width change reflows the content, so a kept distance means nothing: pinned goes to the bottom.
    func testPinnedGoesToTheBottomWhenTheWidthChanges() {
        let rotated = ScrollGeometry(
            contentHeight: 1200,
            boundsSize: CGSize(width: 844, height: 350),
            adjustedTop: 100,
            adjustedBottom: 80
        )
        let offset = BottomAnchorMath.offsetY(from: Self.base, to: rotated, offsetY: 1360, wasPinned: true)
        XCTAssertEqual(offset, 930)
    }

    func testNotPinnedKeepsItsOffsetWhenTheWidthChanges() {
        let rotated = ScrollGeometry(
            contentHeight: 1200,
            boundsSize: CGSize(width: 844, height: 350),
            adjustedTop: 100,
            adjustedBottom: 80
        )
        let offset = BottomAnchorMath.offsetY(from: Self.base, to: rotated, offsetY: 500, wasPinned: false)
        XCTAssertEqual(offset, 500)
    }

    // MARK: - Start of an animated scroll to the bottom
    // Visible height = 700 - 100 - 80 = 520, so one screen above the bottom is 1380 - 520 = 860.

    func testAnimationStartsWhereItIsWhenWithinOneScreenOfTheBottom() {
        XCTAssertEqual(BottomAnchorMath.animationStartOffsetY(from: 1000, in: Self.base), 1000)
        XCTAssertEqual(BottomAnchorMath.animationStartOffsetY(from: 860, in: Self.base), 860)
    }

    /// Farther than one screen: jump to one screen above the bottom, animate only the last screen.
    func testAnimationStartsOneScreenAboveTheBottomWhenFarAway() {
        XCTAssertEqual(BottomAnchorMath.animationStartOffsetY(from: 200, in: Self.base), 860)
        XCTAssertEqual(BottomAnchorMath.animationStartOffsetY(from: -100, in: Self.base), 860)
    }

    func testAnimationStartAtOrBelowTheBottomIsLeftAlone() {
        XCTAssertEqual(BottomAnchorMath.animationStartOffsetY(from: 1380, in: Self.base), 1380)
        XCTAssertEqual(BottomAnchorMath.animationStartOffsetY(from: 1500, in: Self.base), 1500)
    }

    /// One screen above the bottom is above the top: the top is the limit.
    func testAnimationStartNeverGoesAboveTheTop() {
        let short = Self.with(contentHeight: 150)
        XCTAssertEqual(BottomAnchorMath.animationStartOffsetY(from: -100, in: short), -100)
        let littleMoreThanAScreen = Self.with(contentHeight: 800)
        XCTAssertEqual(BottomAnchorMath.animationStartOffsetY(from: -100, in: littleMoreThanAScreen), -100)
        XCTAssertEqual(BottomAnchorMath.animationStartOffsetY(from: -150, in: Self.base), 860)
    }

    // MARK: - Nothing changed

    func testNoChangeKeepsTheOffset() {
        XCTAssertEqual(BottomAnchorMath.offsetY(from: Self.base, to: Self.base, offsetY: 1380, wasPinned: true), 1380)
        XCTAssertEqual(BottomAnchorMath.offsetY(from: Self.base, to: Self.base, offsetY: 500, wasPinned: false), 500)
    }
}
