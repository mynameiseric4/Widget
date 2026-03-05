import SwiftUI

struct ContentView: View {
    var body: some View {
        VStack(spacing: 20) {
            Image(systemName: "calendar.circle.fill")
                .resizable()
                .frame(width: 80, height: 80)
                .foregroundStyle(.tint)

            Text("Hearth Calendar Widget")
                .font(.title2)
                .fontWeight(.semibold)

            Text("Add the Hearth Calendar widget to your Home Screen to see your next upcoming event at a glance.")
                .font(.body)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 32)
        }
        .padding()
    }
}

#Preview {
    ContentView()
}
