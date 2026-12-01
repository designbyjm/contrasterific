import ContrastCore
import Foundation

enum CopyToken: Equatable {
    case foreground
    case background
    case pair
}

enum ColorSlot: Equatable {
    case foreground
    case background
}

final class AppActions: ObservableObject {
    @Published var maxHeight: CGFloat = 720
    /// The popover's current width. Collapsed it hugs the bar; expanded it is Theme.popoverWidth.
    var currentWidth: CGFloat = Theme.popoverWidth
    var onContentHeight: (CGFloat) -> Void = { _ in }
    var pickForeground: () -> Void = {}
    var pickBackground: () -> Void = {}
    var beginRecording: () -> Void = {}
    var endRecording: () -> Void = {}
}

final class AppModel: ObservableObject {
    @Published var foreground: ContrastColor
    @Published var background: ContrastColor
    @Published var foregroundDraft: String
    @Published var backgroundDraft: String
    @Published var foregroundInvalid = false
    @Published var backgroundInvalid = false
    @Published var recent: [ColorPair]
    @Published var previewPoints: Double {
        didSet { persistAppearance() }
    }
    @Published var previewUnit: PreviewUnit {
        didSet { persistAppearance() }
    }
    @Published var previewWeight: TextWeight {
        didSet { persistAppearance() }
    }
    @Published var previewSizeDraft: String
    @Published var previewSizeInvalid = false
    @Published var previewText: String {
        didSet { persistAppearance() }
    }
    @Published var copyStyle: HexCopyStyle {
        didSet {
            guard copyStyle != oldValue else { return }
            syncDrafts()
            persistAppearance()
        }
    }
    @Published var copied: CopyToken?
    @Published var showingSettings = false
    /// Collapsed shows only the bar. Expanded drops the details panel below it. Remembered across launches.
    @Published var showDetails: Bool {
        didSet {
            guard !isLoading, showDetails != oldValue else { return }
            defaults.set(showDetails, forKey: Key.showDetails)
        }
    }
    @Published var shortcut: GlobalShortcut
    @Published var isRecordingShortcut = false
    @Published var shortcutWarning: String?
    @Published var launchAtLogin = false
    @Published var launchAtLoginNote: String?
    @Published var samplingNote: String?

    var onShortcutChanged: (GlobalShortcut) -> Void = { _ in }

    private let defaults: UserDefaults
    private var copyTicket = 0
    private var isLoading = true

    /// Electric yellow on deep violet: loud enough to sell the painted bar, and a clean AAA pass.
    static let sampleForeground = ContrastColor(srgb8: 0xFF, green: 0xD6, blue: 0x0A)
    static let sampleBackground = ContrastColor(srgb8: 0x3A, green: 0x0C, blue: 0xA3)

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        let style = HexCopyStyle(
            includeHash: defaults.object(forKey: Key.includeHash) as? Bool ?? true,
            uppercase: defaults.object(forKey: Key.uppercase) as? Bool ?? true
        )
        let foreground = Self.color(from: defaults.string(forKey: Key.foreground), fallback: Self.sampleForeground)
        let background = Self.color(from: defaults.string(forKey: Key.background), fallback: Self.sampleBackground)
        self.copyStyle = style
        self.foreground = foreground
        self.background = background
        self.foregroundDraft = style.string(from: foreground)
        self.backgroundDraft = style.string(from: background)
        self.recent = Self.recent(from: defaults.data(forKey: Key.recent))
        let points = defaults.object(forKey: Key.previewPoints) as? Double ?? 18
        let unit = PreviewUnit(rawValue: defaults.string(forKey: Key.previewUnit) ?? "") ?? .points
        self.previewPoints = points
        self.previewUnit = unit
        self.previewWeight = Self.storedWeight(in: defaults)
        self.previewSizeDraft = PreviewSize.format(points: points, unit: unit)
        self.previewText = defaults.string(forKey: Key.previewText) ?? "The quick brown fox"
        self.showDetails = defaults.object(forKey: Key.showDetails) as? Bool ?? false
        if defaults.object(forKey: Key.shortcutKeyCode) != nil {
            let modifiers = defaults.integer(forKey: Key.shortcutModifiers)
            shortcut = GlobalShortcut(
                keyCode: UInt16(clamping: defaults.integer(forKey: Key.shortcutKeyCode)),
                modifiers: modifiers >= 0 ? UInt(modifiers) : 0,
                isEnabled: defaults.object(forKey: Key.shortcutEnabled) as? Bool ?? true
            )
        } else {
            shortcut = .default
        }
        isLoading = false
    }

    var result: ContrastResult {
        ContrastResult(foreground: foreground, background: background)
    }

    var guidance: FontGuidance {
        FontGuidance(ratio: result.ratio)
    }

    var sampleCheck: TextSampleCheck {
        TextSampleCheck(points: previewPoints, weight: previewWeight, ratio: result.ratio)
    }

    func editPreviewSize(_ draft: String) {
        previewSizeDraft = draft
        switch PreviewSize.interpret(draft, unit: previewUnit) {
        case .value(let points, let unit):
            previewSizeInvalid = false
            if previewUnit != unit {
                previewUnit = unit
            }
            if previewPoints != points {
                previewPoints = points
            }
        case .incomplete:
            previewSizeInvalid = false
        case .invalid:
            previewSizeInvalid = true
        }
    }

    func commitPreviewSize() {
        switch PreviewSize.interpret(previewSizeDraft, unit: previewUnit) {
        case .value(let points, let unit):
            previewSizeInvalid = false
            previewUnit = unit
            previewPoints = points
            previewSizeDraft = PreviewSize.format(points: points, unit: unit)
        case .incomplete, .invalid:
            previewSizeInvalid = false
            previewSizeDraft = PreviewSize.format(points: previewPoints, unit: previewUnit)
        }
    }

    func setPreviewUnit(_ unit: PreviewUnit) {
        guard unit != previewUnit else { return }
        previewUnit = unit
        previewSizeInvalid = false
        previewSizeDraft = PreviewSize.format(points: previewPoints, unit: unit)
    }

    func editForeground(_ draft: String) {
        let previous = foregroundDraft
        foregroundDraft = draft
        samplingNote = nil
        switch outcome(for: draft, replacing: previous) {
        case .color(let parsed):
            foregroundInvalid = false
            setForeground(parsed)
        case .incomplete:
            foregroundInvalid = false
        case .invalid:
            foregroundInvalid = true
        }
    }

    func editBackground(_ draft: String) {
        let previous = backgroundDraft
        backgroundDraft = draft
        samplingNote = nil
        switch outcome(for: draft, replacing: previous) {
        case .color(let parsed):
            backgroundInvalid = false
            setBackground(parsed)
        case .incomplete:
            backgroundInvalid = false
        case .invalid:
            backgroundInvalid = true
        }
    }

    func commitForegroundEditing() {
        commit(
            draft: foregroundDraft,
            current: foreground,
            writeColor: { self.foreground = $0 },
            writeDraft: { self.foregroundDraft = $0 },
            clearError: { self.foregroundInvalid = false }
        )
    }

    func commitBackgroundEditing() {
        commit(
            draft: backgroundDraft,
            current: background,
            writeColor: { self.background = $0 },
            writeDraft: { self.backgroundDraft = $0 },
            clearError: { self.backgroundInvalid = false }
        )
    }

    func swap() {
        let nextForeground = background
        let nextBackground = foreground
        foreground = nextForeground
        background = nextBackground
        samplingNote = nil
        syncDrafts()
        rememberCurrentPair()
        persistColors()
    }

    func applyPick(_ color: ContrastColor, to slot: ColorSlot, note: String?) {
        samplingNote = note
        switch slot {
        case .foreground:
            foreground = color.quantized()
        case .background:
            background = color.quantized()
        }
        syncDrafts()
        rememberCurrentPair()
        persistColors()
    }

    func applyRecent(_ pair: ColorPair) {
        foreground = pair.foreground
        background = pair.background
        samplingNote = nil
        syncDrafts()
        rememberCurrentPair()
        persistColors()
    }

    func foregroundCopyText() -> String {
        copyStyle.string(from: foreground)
    }

    func backgroundCopyText() -> String {
        copyStyle.string(from: background)
    }

    func pairCopyText() -> String {
        copyStyle.pairString(foreground: foreground, background: background)
    }

    func noteCopied(_ token: CopyToken) {
        copyTicket += 1
        let ticket = copyTicket
        copied = token
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.4) { [weak self] in
            guard let self, self.copyTicket == ticket else { return }
            self.copied = nil
        }
    }

    func resetSample() {
        foreground = Self.sampleForeground
        background = Self.sampleBackground
        samplingNote = nil
        syncDrafts()
        rememberCurrentPair()
        persistColors()
    }

    func clearRecent() {
        recent = []
        persistRecent()
    }

    func beginRecording() {
        shortcutWarning = nil
        isRecordingShortcut = true
    }

    func cancelRecording() {
        isRecordingShortcut = false
    }

    func updateShortcut(_ shortcut: GlobalShortcut) {
        self.shortcut = shortcut
        isRecordingShortcut = false
        persistShortcut()
        onShortcutChanged(shortcut)
    }

    func refreshLaunchAtLogin() {
        let status = LaunchAtLogin.status
        launchAtLogin = status.isEnabled
        launchAtLoginNote = status.note
    }

    func setLaunchAtLogin(_ enabled: Bool) {
        do {
            try LaunchAtLogin.setEnabled(enabled)
        } catch {
            launchAtLoginNote = "macOS did not update login items. \(error.localizedDescription)"
        }
        refreshLaunchAtLogin()
    }

    private func setForeground(_ color: ContrastColor) {
        let quantized = color.quantized()
        guard quantized != foreground else { return }
        foreground = quantized
        persistColors()
    }

    private func setBackground(_ color: ContrastColor) {
        let quantized = color.quantized()
        guard quantized != background else { return }
        background = quantized
        persistColors()
    }

    private func commit(
        draft: String,
        current: ContrastColor,
        writeColor: (ContrastColor) -> Void,
        writeDraft: (String) -> Void,
        clearError: () -> Void
    ) {
        clearError()
        switch ContrastColor.interpret(draft, allowShortHex: true) {
        case .color(let parsed):
            let quantized = parsed.quantized()
            let changed = quantized.hexDigits != current.hexDigits
            writeColor(quantized)
            writeDraft(copyStyle.string(from: quantized))
            if changed {
                rememberCurrentPair()
                persistColors()
            }
        case .incomplete, .invalid:
            writeDraft(copyStyle.string(from: current))
        }
    }

    private func outcome(for draft: String, replacing previous: String) -> ColorParseOutcome {
        let jumped = abs(draft.count - previous.count) > 1
        return ContrastColor.interpret(draft, allowShortHex: jumped)
    }

    private func syncDrafts() {
        foregroundDraft = copyStyle.string(from: foreground)
        backgroundDraft = copyStyle.string(from: background)
        foregroundInvalid = false
        backgroundInvalid = false
    }

    private func rememberCurrentPair() {
        let pair = ColorPair(foreground: foreground.quantized(), background: background.quantized())
        recent = RecentPairs.remembering(pair, in: recent)
        persistRecent()
    }

    private func persistColors() {
        guard !isLoading else { return }
        defaults.set(HexCopyStyle.standard.string(from: foreground), forKey: Key.foreground)
        defaults.set(HexCopyStyle.standard.string(from: background), forKey: Key.background)
    }

    private func persistRecent() {
        guard !isLoading else { return }
        if let data = try? JSONEncoder().encode(recent) {
            defaults.set(data, forKey: Key.recent)
        }
    }

    private func persistAppearance() {
        guard !isLoading else { return }
        defaults.set(copyStyle.includeHash, forKey: Key.includeHash)
        defaults.set(copyStyle.uppercase, forKey: Key.uppercase)
        defaults.set(previewPoints, forKey: Key.previewPoints)
        defaults.set(previewUnit.rawValue, forKey: Key.previewUnit)
        defaults.set(previewWeight.rawValue, forKey: Key.previewWeight)
        defaults.set(previewText, forKey: Key.previewText)
    }

    private func persistShortcut() {
        guard !isLoading else { return }
        defaults.set(Int(shortcut.keyCode), forKey: Key.shortcutKeyCode)
        defaults.set(Int(shortcut.modifiers), forKey: Key.shortcutModifiers)
        defaults.set(shortcut.isEnabled, forKey: Key.shortcutEnabled)
    }

    private static func color(from stored: String?, fallback: ContrastColor) -> ContrastColor {
        guard let stored, let parsed = ContrastColor.parse(stored) else { return fallback }
        return parsed
    }

    private static func storedWeight(in defaults: UserDefaults) -> TextWeight {
        if let stored = defaults.string(forKey: Key.previewWeight), let weight = TextWeight(rawValue: stored) {
            return weight
        }
        if defaults.object(forKey: Key.previewBold) as? Bool == true {
            return .bold
        }
        return .regular
    }

    private static func recent(from data: Data?) -> [ColorPair] {
        guard let data, let pairs = try? JSONDecoder().decode([ColorPair].self, from: data) else { return [] }
        return Array(pairs.prefix(RecentPairs.limit))
    }

    private enum Key {
        static let foreground = "foregroundHex"
        static let background = "backgroundHex"
        static let recent = "recentPairs"
        static let includeHash = "includeHash"
        static let uppercase = "uppercaseHex"
        static let previewPoints = "previewPoints"
        static let previewUnit = "previewUnit"
        static let previewWeight = "previewWeight"
        static let previewBold = "previewBold"
        static let previewText = "previewText"
        static let shortcutKeyCode = "shortcutKeyCode"
        static let shortcutModifiers = "shortcutModifiers"
        static let shortcutEnabled = "shortcutEnabled"
        static let showDetails = "showDetails"
    }
}
