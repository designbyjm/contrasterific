import ContrastCore
import SwiftUI

/// The panel under the bar: Results, Preview and Recent side by side.
struct DetailsPanel: View {
    @EnvironmentObject private var model: AppModel

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top, spacing: 24) {
                ResultsColumn()
                    .frame(width: 260, alignment: .topLeading)
                PreviewSection()
                    .frame(width: 330, alignment: .topLeading)
                RecentColumn()
                    .frame(maxWidth: .infinity, alignment: .topLeading)
            }
            Divider()
            HStack {
                Text("WCAG 2.x in sRGB. Ratios are truncated, never rounded up.")
                Spacer(minLength: 8)
                Text(model.shortcut.isEnabled ? model.shortcut.display : "Shortcut off")
            }
            .font(.system(size: 11))
            .foregroundStyle(.secondary)
            .accessibilityElement(children: .combine)
        }
        .padding(16)
    }
}

struct ResultsColumn: View {
    @EnvironmentObject private var model: AppModel

    var body: some View {
        let guidance = model.guidance
        VStack(alignment: .leading, spacing: 8) {
            SectionLabel(title: "Results")
            Text(guidance.headline)
                .font(.system(size: 13, weight: .semibold))
                .fixedSize(horizontal: false, vertical: true)
                .padding(.bottom, 2)
            VStack(spacing: 0) {
                ForEach(guidance.rows) { row in
                    ComplianceRow(row: row)
                }
            }
            if model.foregroundInvalid || model.backgroundInvalid {
                Text("Use #RGB, #RRGGBB, or rgb().")
                    .font(.system(size: 11))
                    .foregroundStyle(Theme.fail)
            }
            if let note = model.samplingNote ?? model.result.compositeNote {
                Text(note)
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}

private struct ComplianceRow: View {
    let row: WCAGRow

    var body: some View {
        HStack(spacing: 8) {
            VStack(alignment: .leading, spacing: 1) {
                Text(row.title)
                    .font(.system(size: 13))
                Text(row.note)
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 8)
            Text(row.threshold)
                .font(.system(size: 12))
                .monospacedDigit()
                .foregroundStyle(.secondary)
            StatusPill(status: row.status)
        }
        .padding(.vertical, 7)
        .overlay(alignment: .top) { Divider() }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(row.title), \(row.threshold.replacingOccurrences(of: ":", with: " to ")), \(row.status.label), \(row.note)")
    }
}

struct StatusPill: View {
    let status: RowStatus

    var body: some View {
        let color: Color
        let icon: String
        switch status {
        case .pass:
            color = Theme.pass
            icon = "checkmark"
        case .largeOnly:
            color = Theme.caution
            icon = "minus"
        case .fail:
            color = Theme.fail
            icon = "xmark"
        }
        return HStack(spacing: 3) {
            Image(systemName: icon)
                .font(.system(size: 8, weight: .bold))
            Text(status.label)
                .font(.system(size: 11, weight: .semibold))
                .lineLimit(1)
        }
        .foregroundStyle(color)
        .padding(.vertical, 3)
        .frame(width: 84, alignment: .center)
        .background(color.opacity(0.12), in: Capsule())
    }
}

struct PreviewSection: View {
    @EnvironmentObject private var model: AppModel

    var body: some View {
        let check = model.sampleCheck
        VStack(alignment: .leading, spacing: 8) {
            SectionLabel(title: "Preview")
            PreviewSample()
            PreviewSizeControls()
            Text(check.caption)
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(.primary)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityLabel(check.caption)
        }
    }
}

/// The sample is the text field. SwiftUI font sizes are CSS pixels, so a WCAG point size is drawn at points * 96/72.
private struct PreviewSample: View {
    @EnvironmentObject private var model: AppModel

    var body: some View {
        let check = model.sampleCheck
        let foreground = Color(rgb: model.result.flattenedForeground)
        let background = Color(rgb: model.result.flattenedBackground)
        let drawn = CGFloat(min(check.pixels, 64))
        TextField("The quick brown fox", text: $model.previewText, axis: .vertical)
            .textFieldStyle(.plain)
            .font(.system(size: drawn, weight: fontWeight(model.previewWeight)))
            .foregroundStyle(foreground)
            .lineLimit(1...3)
            .frame(maxWidth: .infinity, minHeight: max(48, drawn + 8), alignment: .topLeading)
            .padding(14)
            .background(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(background)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .strokeBorder(Color.primary.opacity(0.12), lineWidth: 1)
            )
    }

    private func fontWeight(_ weight: TextWeight) -> Font.Weight {
        switch weight {
        case .regular:
            return .regular
        case .semibold:
            return .semibold
        case .bold:
            return .bold
        }
    }
}

private struct PreviewSizeControls: View {
    @EnvironmentObject private var model: AppModel
    @FocusState private var sizeFocused: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                TextField("18", text: Binding(get: { model.previewSizeDraft }, set: model.editPreviewSize))
                    .textFieldStyle(.roundedBorder)
                    .font(.system(size: 13, weight: .medium, design: .monospaced))
                    .frame(width: 72)
                    .focused($sizeFocused)
                    .onSubmit(model.commitPreviewSize)
                    .accessibilityLabel("Preview size")
                Picker("Unit", selection: unitBinding) {
                    Text("pt").tag(PreviewUnit.points)
                    Text("px").tag(PreviewUnit.pixels)
                }
                .pickerStyle(.segmented)
                .frame(width: 88)
                .labelsHidden()
                .accessibilityLabel("Size unit")
                Spacer(minLength: 8)
            }
            if model.previewSizeInvalid {
                Text("Use a size like 14px or 10.5pt.")
                    .font(.system(size: 11))
                    .foregroundStyle(Theme.fail)
            }
            Picker("Weight", selection: $model.previewWeight) {
                Text("Regular").tag(TextWeight.regular)
                Text("Semibold").tag(TextWeight.semibold)
                Text("Bold").tag(TextWeight.bold)
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            .accessibilityLabel("Preview weight")
        }
        .onChangeCompat(of: sizeFocused) { isFocused in
            if !isFocused {
                model.commitPreviewSize()
            }
        }
    }

    private var unitBinding: Binding<PreviewUnit> {
        Binding(get: { model.previewUnit }, set: model.setPreviewUnit)
    }
}

struct RecentColumn: View {
    @EnvironmentObject private var model: AppModel

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            SectionLabel(title: "Recent")
            if model.recent.isEmpty {
                Text("Pairs you check show up\u{00A0}here.")
                    .font(.system(size: 12))
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            } else {
                VStack(alignment: .leading, spacing: 2) {
                    ForEach(model.recent, id: \.identity) { pair in
                        Button {
                            model.applyRecent(pair)
                        } label: {
                            RecentRow(pair: pair, style: model.copyStyle)
                        }
                        .buttonStyle(.plain)
                        .help(help(for: pair))
                        .accessibilityLabel(help(for: pair))
                    }
                }
            }
            copyPairButton
                .padding(.top, 4)
        }
    }

    private var copyPairButton: some View {
        let copied = model.copied == .pair
        return Button {
            guard Clipboard.copy(model.pairCopyText()) else { return }
            model.noteCopied(.pair)
        } label: {
            HStack(spacing: 6) {
                Image(systemName: copied ? "checkmark" : "doc.on.doc")
                    .font(.system(size: 11, weight: .semibold))
                Text(copied ? "Copied both" : "Copy both colors")
                    .font(.system(size: 12, weight: .semibold))
            }
            .foregroundStyle(copied ? Theme.pass : Color.primary)
            .frame(maxWidth: .infinity)
            .frame(height: 30)
            .background(Color.primary.opacity(0.05), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .help("Copy foreground and background")
        .accessibilityLabel(copied ? "Copied both colors" : "Copy both colors")
    }

    private func help(for pair: ColorPair) -> String {
        let foreground = model.copyStyle.string(from: pair.foreground)
        let background = model.copyStyle.string(from: pair.background)
        return "Use foreground \(foreground) on background \(background)"
    }
}

private struct RecentRow: View {
    let pair: ColorPair
    let style: HexCopyStyle

    var body: some View {
        HStack(spacing: 8) {
            Text("Aa")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(Color(rgb: pair.foreground))
                .frame(width: 34, height: 26)
                .background(Color(rgb: pair.background), in: RoundedRectangle(cornerRadius: 6, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 6, style: .continuous)
                        .strokeBorder(Color.primary.opacity(0.16), lineWidth: 1)
                )
            VStack(alignment: .leading, spacing: 0) {
                Text(style.string(from: pair.foreground))
                Text(style.string(from: pair.background))
                    .foregroundStyle(.secondary)
            }
            .font(.system(size: 11, design: .monospaced))
            Spacer(minLength: 0)
        }
        .padding(4)
        .contentShape(Rectangle())
    }
}
