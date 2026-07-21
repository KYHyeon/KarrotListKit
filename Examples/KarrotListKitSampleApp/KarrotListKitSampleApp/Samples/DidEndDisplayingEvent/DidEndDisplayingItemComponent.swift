//
//  Copyright © 2026 Danggeun Market Inc. All rights reserved.
//

import UIKit

import KarrotListKit

struct DidEndDisplayingItemComponent: Component {

  struct ViewModel: Equatable {
    let id: String
  }

  let viewModel: ViewModel

  func renderContent(coordinator: ()) -> DidEndDisplayingItemView {
    DidEndDisplayingItemView()
  }

  func render(in content: DidEndDisplayingItemView, coordinator: ()) {
    content.configure(id: viewModel.id)
  }

  var layoutMode: ContentLayoutMode {
    .flexibleHeight(estimatedHeight: 54.0)
  }
}

final class DidEndDisplayingItemView: UIView {

  private let label: UILabel = {
    let label = UILabel()
    label.font = .systemFont(ofSize: 22.0, weight: .bold)
    label.textColor = .white
    label.textAlignment = .center
    return label
  }()

  override init(frame: CGRect) {
    super.init(frame: frame)

    layer.cornerRadius = 8.0
    label.translatesAutoresizingMaskIntoConstraints = false
    addSubview(label)
    NSLayoutConstraint.activate([
      label.centerXAnchor.constraint(equalTo: centerXAnchor),
      label.centerYAnchor.constraint(equalTo: centerYAnchor),
    ])
  }

  @available(*, unavailable)
  required init?(coder: NSCoder) {
    fatalError("init(coder:) has not been implemented")
  }

  func configure(id: String) {
    label.text = id
    let colors: [UIColor] = [
      .systemOrange, .systemBlue, .systemGreen, .systemPurple, .systemTeal,
    ]
    let index = abs(id.hashValue) % colors.count
    backgroundColor = colors[index]
  }

  override func sizeThatFits(_ size: CGSize) -> CGSize {
    CGSize(width: size.width, height: 54.0)
  }
}
