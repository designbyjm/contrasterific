import AppKit
import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var actions: AppActions

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                Text("Settings")
                    .font(.system(size: 13, weight: .semibold))
                Spacer(minLength: 8)
                Button("Done") {
                    model.showingSettings = false
                }
                .controlSize(.small)
            }

            HStack(alignment: .top, spacing: 24) {
                generalColumn
                    .frame(width: 290, alignment: .topLeading)
                clipboardColumn
                    .frame(width: 300, alignment: .topLeading)
                dataColumn
                    .frame(maxWidth: .infinity, alignment: .topLeading)
            }

            Divider()
            HStack {
                Text("Contrasterific 1.0.0. WCAG 2.x relative luminance in\u{00A0}sRGB.")
                Spacer(minLength: 8)
                Button("Quit Contrasterific") {
                    NSApp.terminate(nil)
                }
                .buttonStyle(.link)
            }
            .font(.system(size: 11))
            .foregroundStyle(.secondary)
        }
        .padding(16)
        .onAppear {
            model.refreshLaunchAtLogin()
        }
        .onDisappear {
            actions.endRecording()
            model.cancelRecording()
        }
    }

    private var generalColumn: some View {
        VStack(alignment: .leading, spacing: 0) {
            SectionLabel(title: "General")
                .padding(.bottom, 4)
            SettingRow(title: "Launch at login") {
                Toggle("Launch at login", isOn: launchBinding)
            }
            if let note = model.launchAtLoginNote {
                Note(text: note)
            }
            SettingRow(title: "Menu bar shortcut") {
                Toggle("Menu bar shortcut", isOn: shortcutEnabledBinding)
            }
            SettingRow(title: "Shortcut") {
                shortcutButton
            }
            if let warning = model.shortcutWarning {
                Note(text: warning, color: Theme.fail)
            }
            Note(text: "Click the shortcut, then press a new one. Esc\u{00A0}cancels.")
        }
    }

    private var clipboardColumn: some View {
        VStack(alignment: .leading, spacing: 0) {
            SectionLabel(title: "Clipboard")
                .padding(.bottom, 4)
            SettingRow(title: "Include #") {
                Toggle("Include #", isOn: $model.copyStyle.includeHash)
            }
            SettingRow(title: "Uppercase") {
                Toggle("Uppercase", isOn: $model.copyStyle.uppercase)
            }
            SettingRow(title: "Copies as") {
                Text(model.foregroundCopyText())
                    .font(.system(size: 12, weight: .medium, design: .monospaced))
                    .foregroundStyle(.secondary)
            }
        }
    }

    private var dataColumn: some View {
        VStack(alignment: .leading, spacing: 8) {
            SectionLabel(title: "Colors")
            Button("Reset sample colors") {
                model.resetSample()
            }
            .controlSize(.small)
            Button("Clear recent pairs") {
                model.clearRecent()
            }
            .controlSize(.small)
            .disabled(model.recent.isEmpty)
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
}

/// One settings line: label on the left, control on the right, a hairline between rows.
private struct SettingRow<Control: View>: View {
    let title: String
    @ViewBuilder var control: () -> Control

    var body: some View {
        HStack(spacing: 8) {
            Text(title)
                .font(.system(size: 13))
            Spacer(minLength: 8)
            control()
                .toggleStyle(.switch)
                .controlSize(.small)
                .labelsHidden()
        }
        .frame(minHeight: 32)
        .overlay(alignment: .bottom) { Divider() }
    }
}

private struct Note: View {
    let text: String
    var color: Color = .secondary

    var body: some View {
        Text(text)
            .font(.system(size: 11))
            .foregroundStyle(color)
            .fixedSize(horizontal: false, vertical: true)
            .padding(.top, 6)
    }
}
