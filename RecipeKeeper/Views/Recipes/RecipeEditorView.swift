import SwiftData
import SwiftUI

private struct IngredientDraft: Identifiable {
    let id = UUID()
    var foodID: UUID?
    var amount: Double = 100
    var unit: QuantityUnit = .grams
    var prepNote: String = ""

    init() {}

    init(line: IngredientLine) {
        foodID = line.foodItem?.id
        amount = line.amount
        unit = line.unit
        prepNote = line.prepNote
    }
}

struct RecipeEditorView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \FoodItem.name) private var foods: [FoodItem]

    private let recipe: Recipe?

    @State private var title = ""
    @State private var baseServings = 4
    @State private var tags = ""
    @State private var notes = ""
    @State private var instructions = ""
    @State private var ingredientDrafts: [IngredientDraft] = [IngredientDraft()]

    init(recipe: Recipe? = nil) {
        self.recipe = recipe
        _title = State(initialValue: recipe?.title ?? "")
        _baseServings = State(initialValue: recipe?.baseServings ?? 4)
        _tags = State(initialValue: recipe?.tags ?? "")
        _notes = State(initialValue: recipe?.notes ?? "")
        _instructions = State(initialValue: recipe?.instructions ?? "")

        let drafts = recipe?.ingredients
            .sorted { $0.sortOrder < $1.sortOrder }
            .map(IngredientDraft.init(line:))

        _ingredientDrafts = State(initialValue: drafts?.isEmpty == false ? drafts ?? [] : [IngredientDraft()])
    }

    private var canSave: Bool {
        !title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
            ingredientDrafts.contains { $0.foodID != nil && $0.amount > 0 }
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Recipe") {
                    TextField("Name", text: $title)
                    Stepper(value: $baseServings, in: 1...100) {
                        LabeledContent("Base servings", value: "\(baseServings)")
                    }
                    TextField("Tags", text: $tags)
                    TextField("Notes", text: $notes, axis: .vertical)
                    TextField("Instructions", text: $instructions, axis: .vertical)
                        .lineLimit(4...8)
                }

                Section("Ingredients") {
                    ForEach($ingredientDrafts) { $draft in
                        VStack(alignment: .leading, spacing: 10) {
                            Picker("Food", selection: $draft.foodID) {
                                Text("Choose food").tag(Optional<UUID>.none)
                                ForEach(foods) { food in
                                    Text(food.name).tag(Optional(food.id))
                                }
                            }

                            HStack {
                                TextField("Amount", value: $draft.amount, format: .number)
                                    .keyboardType(.decimalPad)

                                Picker("Unit", selection: $draft.unit) {
                                    ForEach(QuantityUnit.allCases) { unit in
                                        Text(unit.label).tag(unit)
                                    }
                                }
                                .pickerStyle(.segmented)
                                .frame(width: 190)
                            }

                            TextField("Prep note", text: $draft.prepNote)

                            Button(role: .destructive) {
                                ingredientDrafts.removeAll { $0.id == draft.id }
                                if ingredientDrafts.isEmpty {
                                    ingredientDrafts.append(IngredientDraft())
                                }
                            } label: {
                                Label("Remove ingredient", systemImage: "trash")
                            }
                            .buttonStyle(.borderless)
                        }
                        .padding(.vertical, 4)
                    }

                    Button {
                        ingredientDrafts.append(IngredientDraft())
                    } label: {
                        Label("Add ingredient", systemImage: "plus")
                    }
                }
            }
            .navigationTitle(recipe == nil ? "New Recipe" : "Edit Recipe")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                    }
                }

                ToolbarItem(placement: .confirmationAction) {
                    Button("Save", action: saveRecipe)
                        .disabled(!canSave)
                }
            }
        }
    }

    private func saveRecipe() {
        let newIngredients = ingredientDrafts.enumerated().compactMap { index, draft in
            guard draft.amount > 0, let foodID = draft.foodID, let food = foods.first(where: { $0.id == foodID }) else {
                return nil
            }

            return IngredientLine(
                amount: draft.amount,
                unit: draft.unit,
                prepNote: draft.prepNote.trimmingCharacters(in: .whitespacesAndNewlines),
                sortOrder: index,
                foodItem: food
            )
        }
        newIngredients.forEach(modelContext.insert)

        if let recipe {
            let oldIngredients = recipe.ingredients
            recipe.title = title.trimmingCharacters(in: .whitespacesAndNewlines)
            recipe.baseServings = baseServings
            recipe.tags = tags.trimmingCharacters(in: .whitespacesAndNewlines)
            recipe.notes = notes.trimmingCharacters(in: .whitespacesAndNewlines)
            recipe.instructions = instructions.trimmingCharacters(in: .whitespacesAndNewlines)
            recipe.updatedAt = .now
            recipe.ingredients = newIngredients
            oldIngredients.forEach(modelContext.delete)
        } else {
            let recipe = Recipe(
                title: title.trimmingCharacters(in: .whitespacesAndNewlines),
                baseServings: baseServings,
                tags: tags.trimmingCharacters(in: .whitespacesAndNewlines),
                notes: notes.trimmingCharacters(in: .whitespacesAndNewlines),
                instructions: instructions.trimmingCharacters(in: .whitespacesAndNewlines),
                ingredients: newIngredients
            )
            modelContext.insert(recipe)
        }

        try? modelContext.save()
        dismiss()
    }
}
