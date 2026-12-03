// Copyright (c) 2026 Evgeniy Ivon. All rights reserved.

import SwiftUI

struct CompactApplicationIconView: View {
    let icon: ApplicationIcon
    let size: CGFloat

    var body: some View {
        Group {
            if let asset = icon.compactAsset {
                asset.image.resizable()
            } else {
                Image(nsImage: icon.previewImage)
                    .resizable()
                    .interpolation(.high)
            }
        }
        .scaledToFit()
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}
