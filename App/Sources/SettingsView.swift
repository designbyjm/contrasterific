import AppKit
import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var actions: AppActions

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            group {
                Toggle("Launch at login", isOn: launchBinding)
                    .toggleStyle(.switch)
                if let note = model.launchAtLoginNote {
                    Text(note)
                        .font(.system(size: 11))
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Toggle("Menu bar shortcut", isOn: shortcutEnabledBinding)
                    .toggleStyle(.switch)
                HStack {
                    Text("Shortcut")
                    Spacer(minLength: 8)
                    shortcutButton
                }
                .font(.system(size: 13))
                if let warning = model.shortcutWarning {
                    Text(warning)
                        .font(.system(size: 11))
                        .foregroundStyle(Theme.fail)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Text("Control, Option, or Command is required. Esc cancels. Delete clears the shortcut.")
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            group {
                Text("Clipboard")
                    .font(.system(size: 12, weight: .semibold))
                Toggle("Include #", isOn: $model.copyStyle.includeHash)
                    .toggleStyle(.switch)
                Toggle("Uppercase", isOn: $model.copyStyle.uppercase)
                    .toggleStyle(.switch)
                HStack {
                    Text("Copies as")
                    Spacer(minLength: 8)
                    Text(model.foregroundCopyText())
                        .font(.system(size: 13, weight: .medium, design: .monospaced))
                }
                .font(.system(size: 13))
                Text("Copy, and Copy both colors, use this format.")
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
            }

            VStack(alignment: .leading, spacing: 8) {
                Button("Reset sample colors") {
                    model.resetSample()
                }
                .buttonStyle(.bordered)

                Button("Clear recent pairs") {
                    model.clearRecent()
                }
                .buttonStyle(.bordered)
                .disabled(model.recent.isEmpty)

                Button("Quit Contrasterific") {
                    NSApp.terminate(nil)
                }
                .buttonStyle(.bordered)
            }

            VStack(alignment: .leading, spacing: 3) {
                Text("Contrasterific 1.0.0")
                    .font(.system(size: 11, weight: .semibold))
                Text("Contrast uses the WCAG 2.x sRGB relative luminance formula.")
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(.top, 2)
        }
        .onAppear {
            model.refreshLaunchAtLogin()
        }
        .onDisappear {
            actions.endRecording()
            model.cancelRecording()
        }
    }

    private var shortcutButton: some View {
        let title = model.isRecordingShortcut ? "Press shortcut" : model.shortcut.display
        return Button {
            if model.isRecordingShortcut {
                actions.endRecording()
                model.cancelRecording()
            } else {
                model.beginRecording()
                actions.beginRecording()
            }
        } label: {
            Text(title)
                .font(.system(size: 12, weight: .semibold))
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(Color(nsColor: .textBackgroundColor), in: RoundedRectangle(cornerRadius: 6, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 6, style: .continuous)
                        .strokeBorder(model.isRecordingShortcut ? Theme.caution : Color.primary.opacity(0.16), lineWidth: 1)
                )
        }
        .buttonStyle(.plain)
        .accessibilityLabel(model.isRecordingShortcut ? "Listening for a shortcut" : "Shortcut \(model.shortcut.display)")
    }

    private var launchBinding: Binding<Bool> {
        Binding(
            get: { model.launchAtLogin },
            set: { model.setLaunchAtLogin($0) }
        )
    }

    private var shortcutEnabledBinding: Binding<Bool> {
        Binding(
            get: { model.shortcut.isEnabled },
            set: { enabled in
                var next = model.shortcut
                next.isEnabled = enabled
                model.updateShortcut(next)
            }
        )
    }

    private func group<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            content()
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.primary.opacity(0.04), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
    }
}
