import SwiftUI

public struct SnippetEditorSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var colorScheme

    public let themeMode: ThemeMode
    public let existingSnippet: EventSnippet?
    public let onSave: (_ kind: SnippetKind, _ title: String, _ content: String, _ urlString: String?, _ theme: SnippetTheme) -> Void

    @State private var kind: SnippetKind
    @State private var title: String
    @State private var content: String
    @State private var urlString: String
    @State private var theme: SnippetTheme

    public init(
        themeMode: ThemeMode,
        existingSnippet: EventSnippet? = nil,
        onSave: @escaping (_ kind: SnippetKind, _ title: String, _ content: String, _ urlString: String?, _ theme: SnippetTheme) -> Void
    ) {
        self.themeMode = themeMode
        self.existingSnippet = existingSnippet
        self.onSave = onSave
        self._kind = State(initialValue: existingSnippet?.kind ?? .note)
        self._title = State(initialValue: existingSnippet?.title ?? "")
        self._content = State(initialValue: existingSnippet?.content ?? "")
        self._urlString = State(initialValue: existingSnippet?.urlString ?? "")
        self._theme = State(initialValue: existingSnippet?.theme ?? .obsidian)
    }

    private var canSave: Bool {
        let cleanTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        if cleanTitle.isEmpty { return false }
        if kind == .link {
            let cleanURL = urlString.trimmingCharacters(in: .whitespacesAndNewlines)
            return !cleanURL.isEmpty
        }
        return true
    }

    public var body: some View {
        let palette = UntilPalette.resolved(for: colorScheme, mode: themeMode)

        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    if existingSnippet == nil {
                        Picker("Type", selection: $kind) {
                            ForEach(SnippetKind.allCases, id: \.self) { k in
                                Text(k.label).tag(k)
                            }
                        }
                        .pickerStyle(.segmented)
                        .onChange(of: kind) { _, _ in
                            HapticEngine.shared.playSelection()
                        }
                    }

                    VStack(alignment: .leading, spacing: 12) {
                        TextField(
                            kind == .todo ? "List Title (e.g. Packing)" : kind == .link ? "Link Title (e.g. Boarding Pass)" : "Note Title",
                            text: $title
                        )
                        .font(.system(size: 18, weight: .bold))
                        .foregroundStyle(theme.primaryTextColor)

                        if kind == .note {
                            TextEditor(text: $content)
                                .scrollContentBackground(.hidden)
                                .frame(minHeight: 130)
                                .font(.system(size: 15.5))
                                .foregroundStyle(theme.primaryTextColor)
                        } else if kind == .link {
                            TextField("https://example.com", text: $urlString)
                                .keyboardType(.URL)
                                .textInputAutocapitalization(.never)
                                .autocorrectionDisabled()
                                .font(.system(size: 15))
                                .foregroundStyle(theme.primaryTextColor)
                                .padding(12)
                                .background(theme.cardSurfaceColor, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                        } else {
                            Text("You can check off and swipe-to-delete checklist items directly inside the Snippets drawer.")
                                .font(.system(size: 14))
                                .foregroundStyle(theme.secondaryTextColor)
                        }
                    }
                    .padding(18)
                    .background(theme.backgroundColor, in: RoundedRectangle(cornerRadius: 24, style: .continuous))

                    VStack(alignment: .leading, spacing: 10) {
                        Text("CARD THEME")
                            .font(.system(size: 11, weight: .bold))
                            .tracking(1.0)
                            .foregroundStyle(palette.textSecondary)

                        HStack(spacing: 12) {
                            ForEach(SnippetTheme.allCases, id: \.self) { option in
                                let selected = (theme == option)
                                Button {
                                    withAnimation(.snappy(duration: 0.2)) {
                                        theme = option
                                    }
                                    HapticEngine.shared.playSelection()
                                } label: {
                                    Circle()
                                        .fill(option.backgroundColor)
                                        .frame(width: 38, height: 38)
                                        .overlay(
                                            Circle()
                                                .strokeBorder(
                                                    selected ? palette.accent : palette.borderStrong,
                                                    lineWidth: selected ? 3 : 1
                                                )
                                        )
                                }
                                .buttonStyle(TactileButtonStyle(scaleTo: 0.92, haptic: .selection))
                            }
                        }
                    }
                }
                .padding(18)
            }
            .background(palette.background.ignoresSafeArea())
            .navigationTitle(existingSnippet == nil ? "New Snippet" : "Edit Snippet")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        let cleanTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
                        let cleanContent = content.trimmingCharacters(in: .whitespacesAndNewlines)
                        var normalizedURL = urlString.trimmingCharacters(in: .whitespacesAndNewlines)
                        if kind == .link && !normalizedURL.isEmpty && !normalizedURL.contains("://") {
                            normalizedURL = "https://\(normalizedURL)"
                        }
                        HapticEngine.shared.playSuccess()
                        onSave(kind, cleanTitle, cleanContent, kind == .link ? normalizedURL : nil, theme)
                        dismiss()
                    }
                    .disabled(!canSave)
                }
            }
        }
    }
}
