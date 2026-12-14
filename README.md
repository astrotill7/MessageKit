# MessageKit (AlanBot chat fork)

A private, stripped-down fork of [MessageKit](https://github.com/MessageKit/MessageKit) used by AlanBotUI in WeatherFall. It is maintained as our own framework: upstream is not merged, and upstream fixes are hand-picked if ever needed.

- **Home:** branch `alanbot-chat` of `astrotill7/MessageKit`.
- **Baseline:** upstream commit `fca2b98` (2025-03-25). The first commit on this branch is the local copy as found on 2026-12-12 (diffable data source support, Swift 6 language mode, iOS 16).
- **Consumer:** AlanBotUI only, through the ComicSystem package (`External/MessageKit`).
- **Depends on:** `InputBarAccessoryView`, referenced by relative path (`../InputBarAccessoryView`), so this package only builds inside that folder layout.

## Removed from upstream

- Example app, README images (`Assets`), `Documentation`, CI and tooling files (`.github`, `Dangerfile`, `Gemfile`, `Makefile`, `Scripts`, `.spi.yml`), `CHANGELOG.md`, `CONTRIBUTING.md`, `CODE_OF_CONDUCT.md`.
- Message kinds: link preview, audio, location, contact, photo and video, with their cells, size calculators, item protocols, assets and delegate hooks. `MessageKind` is now `text`, `attributedText`, `emoji` and `custom`.
- Deprecation shims (`MessageKit+Availability.swift`).
- Section headers and footers (`MessageReusableView`, the header and footer hooks on the display and layout delegates, and their register and dequeue helpers).
- The index-based data source path: `MessagesViewController` is no longer the collection view's `UICollectionViewDataSource`, `MessagesDataSource` no longer has `numberOfSections`, `numberOfItems` or a `messageForItem` requirement, and the separate `MessagesDiffableDataSource` protocol is gone.
- The `UIMenuController` copy menu (`MessagesViewController+Menu.swift`, `selectedIndexPathForMenu` and the three menu callbacks deprecated since iOS 13). A long press on a text message now shows a context menu with Copy (`collectionView(_:contextMenuConfigurationForItemsAt:point:)`), lifting only the bubble.
- Keyboard handling through InputBarAccessoryView's `KeyboardManager` and MessageKit's Combine observers (begin editing, text change, input mode, container position), with the knobs `keyboardManager`, `additionalBottomInset`, `inputBarAdditionalBottomSpace()`, `maintainPositionOnInputBarHeightChanged` (and its deprecated alias) and `scrollsToLastItemOnKeyboardBeginsEditing`. `scrollViewDidScroll(_:)` and `scrollViewDidScrollToTop(_:)` are no longer `open`. Minimum iOS is now 17 (`keyboardDismissPadding`).

Later removals are added to this list as they land. Everything removed is in this branch's history.

Plan and audit (Dom's workspace, not in this repo): `dom_workspace/session_logs/12-12-2026/plans/plan-messagekit-strip-down.md` and `dom_workspace/session_logs/12-12-2026/audit-messagekit-diffable.md`.

## How messages get on screen

Each `MessagesCollectionView` has a `snapshotController` (`MessagesSnapshotController`). It owns the diffable data source and is the only way to change what is shown:

- `setSections`, `appendSection`, `updateMessages(in:to:refresh:)` and `refreshSection` change the messages. A section and an item are identified by id only (`MessageSection`, `MessageItem`), so changed content is not a new item: say so with `updateMessages`.
- `setTypingIndicatorVisible` shows or hides the typing indicator, which is always the last section. `MessagesViewController.setTypingIndicatorViewHidden` calls it. Asking for the state it is already in does nothing.
- A `MessagesDataSource` supplies the current sender, label text and cells. It does not count sections or hand out messages.

## Keyboard and the bottom edge

The input container is pinned full width to `view.keyboardLayoutGuide.top`, so UIKit moves the bar with the keyboard, interactive dismiss included. The dismiss starts when the finger reaches the bar's top (`keyboardDismissPadding` = the bar's height).

`MessagesViewController.chatBottomAnchor` (a `ChatBottomAnchor`, created in `viewDidLoad`) owns the collection view's bottom inset and the "pinned to bottom" state:

- After every layout it measures how far the bar overlaps the collection view and sets the inset (UIKit's own safe-area part is not added twice). A pinned chat keeps its last message the same distance above the bar; an unpinned one stays where it is.
- Only the user's own scrolling changes the pin; a status-bar tap unpins.
- `scrollToBottom(animated:)` pins and goes to the bottom (send, first load). `followIfPinned(animated:)` follows new content only when pinned and never pins.

The math lives in `BottomAnchorMath` (pure values, tested on its own).

## Build and test

```
xcodebuild test -scheme MessageKit -destination 'platform=iOS Simulator,name=<simulator>'
```

`MessageKind` is `@unchecked Sendable` because `attributedText` carries an `NSAttributedString`; the `custom` payload must be `Sendable`.

## Licence

MIT, see [LICENSE.md](LICENSE.md). Copyright (c) 2017-2022 MessageKit.
