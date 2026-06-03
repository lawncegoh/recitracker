import SwiftUI

struct RecipeDetailView: View {
    let recipe: Recipe
    @State private var targetServings: Int
    @State private var showingEditRecipe = false

    init(recipe: Recipe) {
        self.recipe = recipe
        _targetServings = State(initialValue: recipe.baseServings)
    }

    private var scaledIngredients: [ScaledIngredient] {
        NutritionCalculator.scaledIngredients(for: recipe, targetServings: targetServings)
    }

    private var macroTotals: MacroTotals {
        NutritionCalculator.macros(for: recipe, targetServings: targetServings)
    }

    private var foodsMissingMacros: [FoodItem] {
        let foods = recipe.ingredients.compactMap(\.foodItem)
        var seenFoodIDs: Set<UUID> = []

        return foods
            .filter { food in
                guard food.needsMacroData, !seenFoodIDs.contains(food.id) else {
                    return false
                }

                seenFoodIDs.insert(food.id)
                return true
            }
            .sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
    }

    private var instructionSteps: [String] {
        recipe.instructions
            .components(separatedBy: .newlines)
            .map { line in
                line
                    .trimmingCharacters(in: .whitespacesAndNewlines)
                    .replacingOccurrences(
                        of: #"^(\d+[\.)]|[-*•])\s*"#,
                        with: "",
                        options: .regularExpression
                    )
            }
            .filter { !$0.isEmpty }
    }

    var body: some View {
        Form {
            Section("Scale") {
                Stepper(value: $targetServings, in: 1...100) {
                    HStack {
                        Text("Target servings")
                        Spacer()
                        Text("\(targetServings)")
                            .font(.body.monospacedDigit())
                            .foregroundStyle(.secondary)
                    }
                }

                HStack {
                    scaleButton("Original", servings: recipe.baseServings)
                    scaleButton("Meal prep", servings: max(recipe.baseServings, 5))
                    scaleButton("Group", servings: max(recipe.baseServings * 2, 8))
                }
            }

            Section("Ingredients") {
                ForEach(Array(scaledIngredients.enumerated()), id: \.element.id) { index, ingredient in
                    VStack(alignment: .leading, spacing: 4) {
                        HStack(alignment: .firstTextBaseline) {
                            Text("\(index + 1). \(ingredient.name.capitalizedFirstLetter)")
                            Spacer()
                            Text(ingredient.displayAmount)
                                .font(.body.monospacedDigit())
                                .foregroundStyle(.secondary)
                        }

                        if !ingredient.prepNote.isEmpty {
                            Text(ingredient.prepNote)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .padding(.vertical, 3)
                }
            }

            Section("Instructions") {
                if instructionSteps.isEmpty {
                    ContentUnavailableView(
                        "No instructions yet",
                        systemImage: "list.number",
                        description: Text("Edit this recipe to add cooking steps.")
                    )

                    Button {
                        showingEditRecipe = true
                    } label: {
                        Label("Add instructions", systemImage: "pencil")
                    }
                } else {
                    ForEach(Array(instructionSteps.enumerated()), id: \.offset) { index, step in
                        InstructionStepCard(number: index + 1, text: step)
                            .listRowInsets(EdgeInsets(top: 6, leading: 16, bottom: 6, trailing: 16))
                            .listRowBackground(Color.clear)
                    }
                }
            }

            Section("Macros") {
                if macroTotals.hasValues {
                    MacroSummaryView(totals: macroTotals, servings: targetServings)
                } else {
                    Text("Add matching macro data for the ingredients to calculate totals.")
                        .foregroundStyle(.secondary)
                }
            }

            if !foodsMissingMacros.isEmpty {
                Section("Macro Data Needed") {
                    Label("Tap a food to add its per-100 macro data.", systemImage: "exclamationmark.triangle")
                        .foregroundStyle(.orange)

                    ForEach(foodsMissingMacros) { food in
                        NavigationLink {
                            FoodItemEditorView(food: food)
                        } label: {
                            HStack {
                                Text(food.name)
                                Spacer()
                                Text(food.macroUnit.label)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                }
            }

            if !recipe.notes.isEmpty || !recipe.tags.isEmpty {
                Section("Notes") {
                    if !recipe.tags.isEmpty {
                        LabeledContent("Tags", value: recipe.tags)
                    }

                    if !recipe.notes.isEmpty {
                        Text(recipe.notes)
                    }
                }
            }
        }
        .navigationTitle(recipe.title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    showingEditRecipe = true
                } label: {
                    Label("Edit recipe", systemImage: "pencil")
                }
            }
        }
        .sheet(isPresented: $showingEditRecipe) {
            RecipeEditorView(recipe: recipe)
        }
    }

    private func scaleButton(_ title: String, servings: Int) -> some View {
        Button {
            targetServings = servings
        } label: {
            Text(title)
                .frame(maxWidth: .infinity)
        }
        .buttonStyle(.bordered)
    }
}

private struct InstructionStepCard: View {
    let number: Int
    let text: String

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Text("\(number)")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.white)
                .frame(width: 28, height: 28)
                .background(Circle().fill(.blue))

            Text(text)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 8)
                .fill(Color.secondary.opacity(0.08))
        )
    }
}

private extension String {
    var capitalizedFirstLetter: String {
        guard let first else { return self }
        return first.uppercased() + dropFirst()
    }
}
