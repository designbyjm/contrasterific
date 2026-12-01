import AppKit
import ContrastCore
import SwiftUI

struct PopoverView: View {
    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var actions: AppActions

    var body: some View {
        FittedScroll {
            VStack(spacing: 0) {
                SimpleBar()
                if model.showingSettings {
                    settingsPanel
                } else if model.showDetails {
                    DetailsPanel()
                }
            }
            .frame(width: Theme.popoverWidth, alignment: .top)
        }
        .background(Color(nsColor: .windowBackgroundColor))
    }

    private var settingsPanel: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Settings")
                    .font(.system(size: 13, weight: .semibold))
                Spacer(minLength: 8)
                Button("Done") {
                    model.showingSettings = false
                }
            }
            SettingsView()
        }
        .padding(16)
        .frame(width: 440, alignment: .topLeading)
        .frame(maxWidth: .infinity, alignment: .topLeading)
    }
}

private struct FittedScroll<Content: View>: View {
    @EnvironmentObject private var actions: AppActions
    @ViewBuilder var content: () -> Content
    @State private var contentHeight: CGFloat = 640

    var body: some View {
        ScrollView(.vertical, showsIndicators: contentHeight > actions.maxHeight) {
            content()
                .background(
                    GeometryReader { proxy in
                        Color.clear.preference(key: HeightKey.self, value: proxy.size.height)
                    }
                )
        }
        .frame(width: Theme.popoverWidth)
        .frame(height: min(contentHeight, actions.maxHeight))
        .onPreferenceChange(HeightKey.self) { newValue in
            guard newValue > 1, abs(newValue - contentHeight) > 0.5 else { return }
            contentHeight = newValue
            actions.onContentHeight(min(newValue, actions.maxHeight))
        }
    }
}

struct SectionLabel: View {
    let title: String

    var body: some View {
        Text(title)
            .font(.system(size: 12, weight: .semibold))
            .foregroundStyle(.secondary)
            .accessibilityAddTraits(.isHeader)
    }
}

#if DEBUG
private struct PopoverPreviewHost: View {
    @StateObject private var model: AppModel
    @StateObject private var actions = AppActions()

    init() {
        let defaults = UserDefaults(suiteName: "com.jacobmcdaniel.contrasterific.preview") ?? .standard
        _model = StateObject(wrappedValue: AppModel(defaults: defaults))
    }

    var body: some View {
        PopoverView()
            .environmentObject(model)
            .environmentObject(actions)
    }
}

@available(macOS 14, *)
#Preview("Popover") {
    PopoverPreviewHost()
}
#endif
