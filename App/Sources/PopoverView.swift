import AppKit
import ContrastCore
import SwiftUI

struct PopoverView: View {
    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var actions: AppActions

    @State private var barWidth: CGFloat = Theme.popoverWidth

    private var expanded: Bool {
        model.showDetails || model.showingSettings
    }

    /// Collapsed, the popover hugs the bar. Expanded, the panel needs the full width.
    private var width: CGFloat {
        expanded ? Theme.popoverWidth : min(barWidth, Theme.popoverWidth)
    }

    var body: some View {
        FittedScroll(width: width) {
            VStack(spacing: 0) {
                SimpleBar()
                    .fixedSize(horizontal: !expanded, vertical: false)
                    .background(
                        GeometryReader { proxy in
                            Color.clear.preference(key: BarWidthKey.self, value: proxy.size.width)
                        }
                    )
                if model.showingSettings {
                    SettingsView()
                } else if model.showDetails {
                    DetailsPanel()
                }
            }
            .frame(width: width, alignment: .top)
        }
        .background(Color(nsColor: .windowBackgroundColor))
        .onPreferenceChange(BarWidthKey.self) { newValue in
            guard !expanded, newValue > 1, abs(newValue - barWidth) > 0.5 else { return }
            barWidth = newValue
        }
    }
}

private struct BarWidthKey: PreferenceKey {
    static var defaultValue: CGFloat = 0
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) {
        value = max(value, nextValue())
    }
}

private struct FittedScroll<Content: View>: View {
    @EnvironmentObject private var actions: AppActions
    let width: CGFloat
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
        .frame(width: width)
        .frame(height: min(contentHeight, actions.maxHeight))
        .onPreferenceChange(HeightKey.self) { newValue in
            guard newValue > 1, abs(newValue - contentHeight) > 0.5 else { return }
            contentHeight = newValue
            actions.onContentHeight(min(newValue, actions.maxHeight))
        }
        .onAppear {
            actions.currentWidth = width
        }
        .onChangeCompat(of: width) { newWidth in
            actions.currentWidth = newWidth
            actions.onContentHeight(min(contentHeight, actions.maxHeight))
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
