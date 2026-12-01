import SwiftUI

public struct SnippetsDrawerView: View {
    @Environment(UntilStore.self) private var store
    @Environment(\.colorScheme) private var colorScheme

    public let eventId: String
    @Binding public var dragTranslationY: CGFloat
    public let drawerHeight: CGFloat
    public let onClose: () -> Void

    @State private var newTaskInputs: [String: String] = [:]
    @State private var showingCreator = false
    @State private var editingSnippet: EventSnippet?
    @State private var activeSafariLink: IdentifiableURL?

    public init(
        eventId: String,
        dragTranslationY: Binding<CGFloat>,
        drawerHeight: CGFloat,
        onClose: @escaping () -> Void
    ) {
        self.eventId = eventId
        self._dragTranslationY = dragTranslationY
        self.drawerHeight = drawerHeight
        self.onClose = onClose
    }

    public var body: some View {
        let palette = UntilPalette.resolved(for: colorScheme, mode: store.settings.themeMode)
        let items = store.snippetsForEvent(eventId)

        VStack(spacing: 0) {
            // Grab handle & Header
            VStack(spacing: 12) {
                Capsule()
                    .fill(palette.borderStrong)
                    .frame(width: 38, height: 5)
                    .padding(.top, 10)

                HStack {
                    Text("Snippets")
                        .font(.system(size: 20, weight: .bold))
                        .foregroundStyle(palette.text)

                    Spacer()

                    Button {
                        showingCreator = true
                    } label: {
                        HStack(spacing: 5) {
                            Image(systemName: "plus")
                                .font(.system(size: 13, weight: .bold))
                            Text("Add")
                                .font(.system(size: 14, weight: .bold))
                        }
                        .foregroundStyle(palette.accentText)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 8)
                        .background(palette.accent, in: Capsule())
                    }
                    .buttonStyle(TactileButtonStyle(haptic: .soft))

                    Button(action: onClose) {
                        Image(systemName: "xmark")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundStyle(palette.text)
                            .frame(width: 34, height: 34)
                            .background(palette.surfaceSubtle, in: Circle())
                    }
                    .buttonStyle(TactileButtonStyle(haptic: .light))
                }
                .padding(.horizontal, 18)
                .padding(.bottom, 10)
            }
            .contentShape(Rectangle())
            .gesture(
                DragGesture()
                    .onChanged { value in
                        let y = value.translation.height
                        if y >= 0 {
                            dragTranslationY = y
                        } else {
                            // Subtle upward rubber band
                            dragTranslationY = -((-y * 44) / (-y + 80))
                        }
                    }
                    .onEnded { value in
                        let projected = dragTranslationY + (value.velocity.height * 0.16)
                        if projected > drawerHeight * 0.36 {
                            HapticEngine.shared.playLightImpact()
                            onClose()
                        } else {
                            withAnimation(.spring(duration: 0.34, bounce: 0.18)) {
                                dragTranslationY = 0
                            }
                            HapticEngine.shared.playSoftImpact()
                        }
                    }
            )

            Divider()

            if items.isEmpty {
                VStack(spacing: 14) {
                    Spacer()
                    Image(systemName: "note.text.badge.plus")
                        .font(.system(size: 42, weight: .light))
                        .foregroundStyle(palette.textMuted)
                    Text("No Snippets Yet")
                        .font(.system(size: 18, weight: .bold))
                        .foregroundStyle(palette.text)
                    Text("Attach packing lists, flight notes, or booking links directly to this countdown.")
                        .font(.system(size: 14))
                        .foregroundStyle(palette.textSecondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 32)
                    Spacer()
                }
            } else {
                ScrollView {
                    LazyVStack(spacing: 14) {
                        ForEach(items) { snippet in
                            snippetCard(snippet)
                        }
                    }
                    .padding(16)
                }
            }
        }
        .frame(height: drawerHeight)
        .frame(maxWidth: .infinity)
        .background(palette.surface, in: UnevenRoundedRectangle(topLeadingRadius: 30, topTrailingRadius: 30, style: .continuous))
        .shadow(color: .black.opacity(0.28), radius: 24, x: 0, y: -8)
        .sheet(isPresented: $showingCreator) {
            SnippetEditorSheet(themeMode: store.settings.themeMode) { kind, title, content, url, theme in
                store.addSnippet(
                    eventId: eventId,
                    kind: kind,
                    title: title,
                    content: content,
                    urlString: url,
                    theme: theme
                )
            }
        }
        .sheet(item: $editingSnippet) { target in
            SnippetEditorSheet(themeMode: store.settings.themeMode, existingSnippet: target) { _, title, content, url, theme in
                var copy = target
                copy.title = title
                copy.content = content
                copy.urlString = url
                copy.theme = theme
                store.updateSnippet(copy)
            }
        }
        .sheet(item: $activeSafariLink) { link in
            SafariView(url: link.url)
                .ignoresSafeArea()
        }
    }

    @ViewBuilder
    private func snippetCard(_ snippet: EventSnippet) -> some View {
        let theme = snippet.theme
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                HStack(spacing: 8) {
                    Image(systemName: snippet.kind == .note ? "doc.text" : snippet.kind == .todo ? "checklist" : "link")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(theme.secondaryTextColor)

                    Text(snippet.title)
                        .font(.system(size: 17, weight: .bold))
                        .foregroundStyle(theme.primaryTextColor)
                }

                Spacer()

                if snippet.kind == .todo && !snippet.items.isEmpty {
                    let doneCount = snippet.items.filter(\.isCompleted).count
                    let progress = Double(doneCount) / Double(snippet.items.count)
                    ZStack {
                        Circle()
                            .stroke(theme.secondaryTextColor.opacity(0.25), lineWidth: 3)
                        Circle()
                            .trim(from: 0, to: progress)
                            .stroke(theme.primaryTextColor, style: StrokeStyle(lineWidth: 3, lineCap: .round))
                            .rotationEffect(.degrees(-90))
                            .animation(.snappy(duration: 0.25), value: progress)
                    }
                    .frame(width: 24, height: 24)
                }

                Menu {
                    Button("Edit", systemImage: "pencil") {
                        editingSnippet = snippet
                    }
                    Button("Delete", systemImage: "trash", role: .destructive) {
                        HapticEngine.shared.playRigidImpact()
                        store.deleteSnippet(id: snippet.id)
                    }
                } label: {
                    Image(systemName: "ellipsis.circle")
                        .font(.system(size: 18))
                        .foregroundStyle(theme.secondaryTextColor)
                        .frame(width: 32, height: 32)
                }
            }

            switch snippet.kind {
            case .note:
                if !snippet.content.isEmpty {
                    Text(snippet.content)
                        .font(.system(size: 14.5))
                        .foregroundStyle(theme.primaryTextColor.opacity(0.92))
                        .lineSpacing(3)
                }

            case .link:
                if let urlStr = snippet.urlString, let url = URL(string: urlStr) {
                    Button {
                        activeSafariLink = IdentifiableURL(url: url)
                    } label: {
                        HStack {
                            Text(urlStr)
                                .font(.system(size: 13.5, weight: .medium))
                                .lineLimit(1)
                            Spacer()
                            Image(systemName: "arrow.up.right.square")
                                .font(.system(size: 14, weight: .semibold))
                        }
                        .foregroundStyle(theme.primaryTextColor)
                        .padding(12)
                        .background(theme.cardSurfaceColor, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    }
                    .buttonStyle(TactileButtonStyle(haptic: .soft))
                }

            case .todo:
                VStack(spacing: 8) {
                    ForEach(snippet.items) { todo in
                        SwipeableTodoRow(
                            item: todo,
                            theme: theme,
                            onToggle: {
                                HapticEngine.shared.playSelection()
                                store.toggleTodoItem(snippetId: snippet.id, itemId: todo.id)
                            },
                            onDelete: {
                                store.deleteTodoItem(snippetId: snippet.id, itemId: todo.id)
                            }
                        )
                    }

                    HStack(spacing: 8) {
                        TextField(
                            "Add item...",
                            text: Binding(
                                get: { newTaskInputs[snippet.id] ?? "" },
                                set: { newTaskInputs[snippet.id] = $0 }
                            )
                        )
                        .font(.system(size: 14))
                        .foregroundStyle(theme.primaryTextColor)
                        .submitLabel(.done)
                        .onSubmit {
                            submitTodo(snippetId: snippet.id)
                        }

                        Button {
                            submitTodo(snippetId: snippet.id)
                        } label: {
                            Image(systemName: "plus.circle.fill")
                                .font(.system(size: 22))
                                .foregroundStyle(theme.primaryTextColor)
                        }
                        .buttonStyle(TactileButtonStyle(scaleTo: 0.9, haptic: .soft))
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 9)
                    .background(theme.cardSurfaceColor, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                }
            }
        }
        .padding(16)
        .background(theme.backgroundColor, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
    }

    private func submitTodo(snippetId: String) {
        let draft = (newTaskInputs[snippetId] ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        guard !draft.isEmpty else { return }
        store.addTodoItem(snippetId: snippetId, label: draft)
        newTaskInputs[snippetId] = ""
        HapticEngine.shared.playSoftImpact()
    }
}

private struct SwipeableTodoRow: View {
    let item: TodoEntry
    let theme: SnippetTheme
    let onToggle: () -> Void
    let onDelete: () -> Void

    @State private var offsetX: CGFloat = 0
    @State private var armedForDelete = false
    private let deleteThreshold: CGFloat = -76

    var body: some View {
        ZStack(alignment: .trailing) {
            if offsetX < -4 {
                HStack(spacing: 5) {
                    Image(systemName: "trash.fill")
                        .font(.system(size: 13, weight: .bold))
                    Text("Delete")
                        .font(.system(size: 13, weight: .bold))
                }
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .trailing)
                .padding(.trailing, 14)
                .background(Color.red, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            }

            HStack(spacing: 10) {
                Button(action: onToggle) {
                    Image(systemName: item.isCompleted ? "checkmark.circle.fill" : "circle")
                        .font(.system(size: 20, weight: .semibold))
                        .foregroundStyle(item.isCompleted ? theme.primaryTextColor : theme.secondaryTextColor)
                }
                .buttonStyle(TactileButtonStyle(scaleTo: 0.9, haptic: .selection))

                Text(item.label)
                    .font(.system(size: 14.5, weight: .medium))
                    .foregroundStyle(item.isCompleted ? theme.secondaryTextColor : theme.primaryTextColor)
                    .strikethrough(item.isCompleted)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .background(theme.backgroundColor)
            .background(theme.cardSurfaceColor, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            .offset(x: offsetX)
            .gesture(
                DragGesture(minimumDistance: 16)
                    .onChanged { value in
                        let tx = value.translation.width
                        let ty = value.translation.height
                        guard abs(tx) > abs(ty) * 1.4 || offsetX != 0 else { return }
                        if tx <= 0 {
                            offsetX = tx
                            let isArmed = (tx < deleteThreshold)
                            if isArmed && !armedForDelete {
                                armedForDelete = true
                                HapticEngine.shared.playRigidImpact()
                            } else if !isArmed {
                                armedForDelete = false
                            }
                        } else {
                            offsetX = (tx * 36) / (tx + 90)
                        }
                    }
                    .onEnded { value in
                        if offsetX < deleteThreshold || value.velocity.width < -650 {
                            HapticEngine.shared.playRigidImpact()
                            withAnimation(.easeOut(duration: 0.16)) {
                                offsetX = -320
                            }
                            onDelete()
                        } else {
                            withAnimation(.spring(duration: 0.28, bounce: 0.2)) {
                                offsetX = 0
                            }
                            armedForDelete = false
                        }
                    }
            )
        }
    }
}

private struct IdentifiableURL: Identifiable {
    let id = UUID()
    let url: URL
}
