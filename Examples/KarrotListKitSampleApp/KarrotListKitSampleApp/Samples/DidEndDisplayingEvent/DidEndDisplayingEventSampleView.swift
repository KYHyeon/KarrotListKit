//
//  Copyright © 2026 Danggeun Market Inc. All rights reserved.
//

import UIKit

import KarrotListKit

/// Demonstrates how `didEndDisplaying` events are dispatched when a list update
/// removes items.
///
/// Remove an item and watch the log: with the fix disabled, the removed item's
/// event never fires (its index path no longer resolves in the already-updated
/// list) and a neighbor's handler can fire instead. Enable the
/// `usesStoredDidEndDisplayingEvent` flag with the switch and repeat to compare.
final class DidEndDisplayingEventSampleView: UIView {

  // MARK: Feature Flag

  private final class ToggleableFlagProvider: FeatureFlagProviding {
    var isFixEnabled = false

    func featureFlags() -> [FeatureFlagItem] {
      [FeatureFlagItem(type: .usesStoredDidEndDisplayingEvent, isEnabled: isFixEnabled)]
    }
  }

  private let flagProvider = ToggleableFlagProvider()

  // MARK: UICollectionView

  private let layoutAdapter = CollectionViewLayoutAdapter()

  private lazy var collectionView = UICollectionView(layoutAdapter: layoutAdapter)

  private lazy var collectionViewAdapter = CollectionViewAdapter(
    configuration: CollectionViewAdapterConfiguration(),
    collectionView: collectionView,
    layoutAdapter: layoutAdapter
  )

  // MARK: Controls

  private lazy var fixButton: UIButton = {
    var configuration = UIButton.Configuration.bordered()
    configuration.title = "Fix OFF"
    return UIButton(
      configuration: configuration,
      primaryAction: UIAction { [weak self] _ in
        self?.toggleFix()
      }
    )
  }()

  private let logTextView: UITextView = {
    let textView = UITextView()
    textView.isEditable = false
    textView.font = .monospacedSystemFont(ofSize: 13.0, weight: .regular)
    textView.backgroundColor = .secondarySystemBackground
    return textView
  }()

  // MARK: State

  private var itemIDs = DidEndDisplayingEventSampleView.initialItemIDs

  private static let initialItemIDs = ["A", "B", "C", "D", "E"]

  /// Item IDs whose events fired since the last removal, for the pending summary.
  private var firedOwnerIDs: [String] = []

  private var pendingSummaryWorkItem: DispatchWorkItem?

  // MARK: Init

  override init(frame: CGRect) {
    super.init(frame: frame)

    backgroundColor = .systemBackground
    KarrotListKitFeatureFlag.provider = flagProvider
    defineLayout()
    applyItems(animated: false)
  }

  @available(*, unavailable)
  required init?(coder: NSCoder) {
    fatalError("init(coder:) has not been implemented")
  }

  // MARK: Layout

  private func defineLayout() {
    let removeFirstButton = makeButton(title: "Remove First") { [weak self] in
      self?.removeItem(at: 0)
    }
    let removeLastButton = makeButton(title: "Remove Last") { [weak self] in
      guard let self else { return }
      self.removeItem(at: self.itemIDs.count - 1)
    }
    let resetButton = makeButton(title: "Reset") { [weak self] in
      self?.reset()
    }
    let buttonsRow = UIStackView(
      arrangedSubviews: [removeFirstButton, removeLastButton, resetButton]
    )
    buttonsRow.axis = .horizontal
    buttonsRow.spacing = 8.0
    buttonsRow.distribution = .fillEqually

    let fixLabel = UILabel()
    fixLabel.text = "Fix: stored event dispatch"
    fixLabel.font = .systemFont(ofSize: 15.0, weight: .medium)
    let fixRow = UIStackView(arrangedSubviews: [fixLabel, fixButton])
    fixRow.axis = .horizontal

    let container = UIStackView(
      arrangedSubviews: [buttonsRow, fixRow, collectionView, logTextView]
    )
    container.axis = .vertical
    container.spacing = 12.0
    container.translatesAutoresizingMaskIntoConstraints = false
    addSubview(container)

    NSLayoutConstraint.activate([
      container.topAnchor.constraint(equalTo: safeAreaLayoutGuide.topAnchor, constant: 12.0),
      container.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 16.0),
      container.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -16.0),
      container.bottomAnchor.constraint(equalTo: safeAreaLayoutGuide.bottomAnchor),
      collectionView.heightAnchor.constraint(equalToConstant: 290.0),
    ])
  }

  private func toggleFix() {
    flagProvider.isFixEnabled.toggle()
    var configuration = fixButton.configuration
    configuration?.title = flagProvider.isFixEnabled ? "Fix ON" : "Fix OFF"
    fixButton.configuration = configuration
    appendLog(flagProvider.isFixEnabled ? "🔧 fix ENABLED (stored event dispatch)" : "🐛 fix DISABLED (legacy index-path lookup)")
  }

  private func makeButton(title: String, action: @escaping () -> Void) -> UIButton {
    var configuration = UIButton.Configuration.bordered()
    configuration.title = title
    return UIButton(
      configuration: configuration,
      primaryAction: UIAction { _ in action() }
    )
  }

  // MARK: List

  private func applyItems(animated: Bool) {
    let list = List {
      Section(
        id: "section",
        cells: itemIDs.map { id in
          Cell(
            id: id,
            component: DidEndDisplayingItemComponent(
              viewModel: .init(id: id)
            )
          )
          .didEndDisplay { [weak self] _ in
            self?.recordFiredEvent(ownerID: id)
          }
        }
      )
      .withSectionLayout(.vertical(spacing: 4.0))
    }
    collectionViewAdapter.apply(
      list,
      updateStrategy: animated ? .animatedBatchUpdates : .reloadData
    )
  }

  private func removeItem(at index: Int) {
    guard itemIDs.indices.contains(index) else { return }
    let removedID = itemIDs.remove(at: index)
    appendLog("🗑 removed \"\(removedID)\" — expecting its didEndDisplay event")
    beginSummary(expecting: removedID)
    applyItems(animated: true)
  }

  private func reset() {
    pendingSummaryWorkItem?.cancel()
    itemIDs = Self.initialItemIDs
    logTextView.text = ""
    applyItems(animated: true)
  }

  // MARK: Event Log

  private func recordFiredEvent(ownerID: String) {
    firedOwnerIDs.append(ownerID)
    appendLog("→ didEndDisplay handler fired for \"\(ownerID)\"")
  }

  private func beginSummary(expecting removedID: String) {
    pendingSummaryWorkItem?.cancel()
    firedOwnerIDs = []
    let workItem = DispatchWorkItem { [weak self] in
      guard let self else { return }
      if self.firedOwnerIDs.contains(removedID) {
        self.appendLog("✅ removed \"\(removedID)\"'s handler fired\n")
      } else {
        self.appendLog("❌ removed \"\(removedID)\"'s handler was NOT fired\n")
      }
    }
    pendingSummaryWorkItem = workItem
    DispatchQueue.main.asyncAfter(deadline: .now() + 0.7, execute: workItem)
  }

  private func appendLog(_ line: String) {
    logTextView.text += line + "\n"
    let range = NSRange(location: max(0, logTextView.text.count - 1), length: 1)
    logTextView.scrollRangeToVisible(range)
  }
}
