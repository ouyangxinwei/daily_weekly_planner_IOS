import SwiftUI

struct PlaceholderView: View {
    let title: String
    let systemImage: String

    var body: some View {
        NavigationStack {
            ContentUnavailableView(
                title,
                systemImage: systemImage,
                description: Text("This section will be added in a later phase.")
            )
            .navigationTitle(LocalizedStringKey(title))
        }
    }
}
