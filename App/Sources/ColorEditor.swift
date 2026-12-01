import AppKit
import ContrastCore
import SwiftUI

/// The bar along the top of the popover, and the whole app when details are collapsed.
/// It is painted with the pair being checked: the bar is the background color and the
/// ratio is drawn in the foreground color. Fields and buttons sit on solid wells so they
/// stay readable even when the pair fails.
struct SimpleBar: View {
    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var actions: AppActions

    var body: some View {
        let result = model.result
        HStack(spacing: 8) {
            VerdictBadge(level: result.level)
            BarColorField(
                title: "Foreground",
                color: model.foreground,
                draft: model.foregroundDraft,
                invalid: model.foregroundInvalid,
                copied: model.copied == .foreground,
                copyText: model.foregroundCopyText(),
                onEdit: { model.editForeground($0) },
                onCommit: { model.commitForegroundEditing() },
                onCopy: { copy(model.foregroundCopyText(), token: .foreground) },
                onPick: { actions.pickForeground() },
                pickShortcut: PopoverPick.foreground.display
            )
            WellButton(systemName: "arrow.left.arrow.right", help: "Swap foreground and background", action: model.swap)
            BarColorField(
                title: "Background",
                color: model.background,
                draft: model.backgroundDraft,
                invalid: model.backgroundInvalid,
                copied: model.copied == .background,
                copyText: model.backgroundCopyText(),
                onEdit: { model.editBackground($0) },
                onCommit: { model.commitBackgroundEditing() },
                onCopy: { copy(model.backgroundCopyText(), token: .background) },
                onPick: { actions.pickBackground() },
                pickShortcut: PopoverPick.background.display
            )
            BarRatio(text: result.ratioText, color: Color(rgb: result.flattenedForeground))
                .padding(.leading, 8)
            Spacer(minLength: 8)
            WellButton(
                systemName: model.showDetails ? "chevron.up" : "chevron.down",
                help: model.showDetails ? "Hide details" : "Show details",
                action: toggleDetails
            )
            WellButton(
                systemName: "gearshape",
                help: model.showingSettings ? "Close settings" : "Settings",
                action: { model.showingSettings.toggle() }
            )
        }
        .padding(.horizontal, 12)
        .frame(maxWidth: .infinity)
        .frame(height: Theme.barHeight)
        .background(Color(rgb: result.flattenedBackground))
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Contrast \(result.ratioText) to 1, \(result.level.rawValue). \(model.guidance.headline)")
    }

    private func toggleDetails() {
        model.showingSettings = false
        model.showDetails.toggle()
    }

    private func copy(_ text: String, token: CopyToken) {
        guard Clipboard.copy(text) else { return }
        model.noteCopied(token)
    }
}

/// The verdict sits on a well with its own tint, so it stays legible on any pair.
struct VerdictBadge: View {
    let level: ContrastLevel

    var body: some View {
        let tint = Theme.tint(for: level)
        Text(level.rawValue)
            .font(.system(size: 12, weight: .semibold))
            .foregroundStyle(tint)
            .lineLimit(1)
            .padding(.horizontal, 10)
            .frame(minWidth: 64, minHeight: 28)
            .background(Theme.well, in: Capsule())
            .overlay(Capsule().fill(tint.opacity(0.10)))
            .accessibilityLabel("Verdict \(level.rawValue)")
    }
}

/// The ratio is drawn in the foreground color on the painted bar. It is the live preview.
/// Proportional figures, with the period pulled in so the number reads as one word.
struct BarRatio: View {
    let text: String
    let color: Color

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 1) {
            digits
            Text(":1")
                .font(.system(size: 14, weight: .medium, design: .rounded))
                .opacity(0.8)
        }
        .foregroundStyle(color)
        .accessibilityHidden(true)
    }

    @ViewBuilder
    private var digits: some View {
        let font = Font.system(size: 24, weight: .semibold, design: .rounded)
        if let dot = text.firstIndex(of: ".") {
            HStack(alignment: .firstTextBaseline, spacing: -1) {
                Text(String(text[..<dot]))
                Text(".")
                Text(String(text[text.index(after: dot)...]))
            }
            .font(font)
        } else {
            Text(text).font(font)
        }
    }
}

struct WellButton: View {
    let systemName: String
    let help: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(Color.primary)
                .frame(width: 30, height: 30)
                .background(Theme.well, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .help(help)
        .accessibilityLabel(help)
    }
}

private struct BarColorField: View {
    let title: String
    let color: ContrastColor
    let draft: String
    let invalid: Bool
    let copied: Bool
    let copyText: String
    let onEdit: (String) -> Void
    let onCommit: () -> Void
    let onCopy: () -> Void
    let onPick: () -> Void
    let pickShortcut: String

    @FocusState private var focused: Bool

    var body: some View {
        HStack(spacing: 0) {
            swatch
                .padding(.leading, 8)
                .padding(.trailing, 6)
            Text(title)
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .fixedSize()
                .padding(.trailing, 6)
                .accessibilityHidden(true)
            TextField("#RRGGBB", text: Binding(get: { draft }, set: onEdit))
                .textFieldStyle(.plain)
                .font(.system(size: 13, weight: .medium, design: .monospaced))
                .frame(width: 76)
                .focused($focused)
                .onSubmit(onCommit)
                .accessibilityLabel("\(title) color")
                .accessibilityHint(invalid ? "Not recognized. Use #RGB, #RRGGBB, or rgb()." : "")
            copyButton
            pickButton
        }
        .frame(height: 34)
        .fixedSize(horizontal: true, vertical: false)
        .background(Theme.well, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .strokeBorder(borderColor, lineWidth: invalid ? 1.5 : 1)
        )
        .help(invalid ? "Use #RGB, #RRGGBB, or rgb()." : "")
        .onChangeCompat(of: focused) { isFocused in
            if !isFocused {
                onCommit()
            }
        }
        .onDisappear(perform: onCommit)
    }

    private var borderColor: Color {
        if invalid { return Theme.fail }
        if focused { return Color.primary.opacity(0.38) }
        return Color.primary.opacity(0.10)
    }

    private var swatch: some View {
        ZStack {
            Checkerboard()
            RoundedRectangle(cornerRadius: 4, style: .continuous)
                .fill(Color(rgb: color))
        }
        .frame(width: 16, height: 16)
        .clipShape(RoundedRectangle(cornerRadius: 4, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 4, style: .continuous)
                .strokeBorder(Color.primary.opacity(0.18), lineWidth: 1)
        )
        .accessibilityHidden(true)
    }

    private var copyButton: some View {
        Button(action: onCopy) {
            Image(systemName: copied ? "checkmark" : "doc.on.doc")
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(copied ? Theme.pass : Color.primary)
                .frame(width: 26, height: 30)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .help(copied ? "Copied" : "Copy \(copyText)")
        .accessibilityLabel(copied ? "Copied \(title.lowercased()) hex" : "Copy \(title.lowercased()) hex")
        .accessibilityValue(copyText)
    }

    private var pickButton: some View {
        Button(action: onPick) {
            Image(systemName: "eyedropper")
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(Color.primary)
                .frame(width: 28, height: 30)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .padding(.trailing, 2)
        .help("Pick \(title.lowercased()) from the screen, \(pickShortcut)")
        .accessibilityLabel("Pick \(title.lowercased()) from the screen")
        .accessibilityHint(pickShortcut)
    }
}
