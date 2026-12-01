import SwiftUI

public struct CategoriesSettingsView: View {
    @Environment(UntilStore.self) private var store
    @State private var showCreateSheet = false
    @State private var newName = ""
    @State private var newColor = CategorySwatches.colors[0]
    @State private var newSymbol = CategorySwatches.symbols[0]

    public init() {}

    public var body: some View {
        List {
            if store.categories.isEmpty {
                ContentUnavailableView(
                    "No Categories Yet",
                    systemImage: "tag",
                    description: Text("Categories are automatically created when you add countdowns, or you can create custom ones here.")
                )
            } else {
                ForEach(store.categories) { cat in
                    HStack(spacing: 12) {
                        Image(systemName: cat.sfSymbol)
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(.white)
                            .frame(width: 34, height: 34)
                            .background(Color(hex: cat.hexColor), in: RoundedRectangle(cornerRadius: 10, style: .continuous))

                        Text(cat.name)
                            .font(.system(size: 16, weight: .semibold))
                    }
                }
                .onDelete { offsets in
                    HapticEngine.shared.playRigidImpact()
                    for idx in offsets {
                        let cat = store.categories[idx]
                        store.deleteCategory(id: cat.id)
                    }
                }
            }
        }
        .navigationTitle("Categories")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button {
                    newName = ""
                    showCreateSheet = true
                } label: {
                    Image(systemName: "plus")
                }
            }
        }
        .sheet(isPresented: $showCreateSheet) {
            NavigationStack {
                Form {
                    Section("Name") {
                        TextField("Category Name", text: $newName)
                    }
                    Section("Colour") {
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 12) {
                                ForEach(CategorySwatches.colors, id: \.self) { hex in
                                    Button {
                                        newColor = hex
                                        HapticEngine.shared.playSelection()
                                    } label: {
                                        Circle()
                                            .fill(Color(hex: hex))
                                            .frame(width: 34, height: 34)
                                            .overlay(
                                                Circle().strokeBorder(.primary, lineWidth: newColor == hex ? 2.5 : 0)
                                            )
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                            .padding(.vertical, 6)
                        }
                    }
                    Section("Icon") {
                        LazyVGrid(columns: [GridItem(.adaptive(minimum: 46), spacing: 10)], spacing: 10) {
                            ForEach(CategorySwatches.symbols, id: \.self) { sym in
                                Button {
                                    newSymbol = sym
                                    HapticEngine.shared.playSelection()
                                } label: {
                                    Image(systemName: sym)
                                        .font(.system(size: 18))
                                        .foregroundStyle(newSymbol == sym ? .white : .primary)
                                        .frame(width: 44, height: 44)
                                        .background(
                                            newSymbol == sym ? Color(hex: newColor) : Color.secondary.opacity(0.15),
                                            in: RoundedRectangle(cornerRadius: 12, style: .continuous)
                                        )
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(.vertical, 6)
                    }
                }
                .navigationTitle("New Category")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Cancel") { showCreateSheet = false }
                    }
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Save") {
                            let clean = newName.trimmingCharacters(in: .whitespacesAndNewlines)
                            guard !clean.isEmpty else { return }
                            store.createCategory(name: clean, hexColor: newColor, sfSymbol: newSymbol)
                            HapticEngine.shared.playSuccess()
                            showCreateSheet = false
                        }
                        .disabled(newName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    }
                }
            }
            .presentationDetents([.medium, .large])
        }
    }
}
