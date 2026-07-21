//
//  Copyright (c) 2025 Danggeun Market Inc.
//

import Foundation

/// Define the feature flags
public enum FeatureFlagType: Equatable {

  /// Improve scrolling performance using calculated view size.
  /// You can find more information at https://developer.apple.com/documentation/uikit/building-high-performance-lists-and-collection-views
  case usesCachedViewSize

  /// Fire `didEndDisplaying` events from the event stored on the cell at
  /// configuration time, instead of resolving the item by index path.
  ///
  /// UIKit passes the pre-removal index path to `didEndDisplaying`, and the
  /// adapter's list has already been replaced by the time the callback fires,
  /// so index-path resolution fires the wrong item's handler (index shift)
  /// or none at all (removed item).
  case usesStoredDidEndDisplayingEvent
}
