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
                ForEach(scaledIngredients) { ingredient in
                    VStack(alignment: .leading, spacing: 4) {
                        HStack(alignment: .firstTextBaseline) {
                            Text(ingredient.name)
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

            Section("Macros") {
                if macroTotals.hasValues {
                    MacroSummaryView(totals: macroTotals, servings: targetServings)
                } else {
                    Text("Add matching macro data for the ingredients to calculate totals.")
                        .foregroundStyle(.secondary)
                }
            }

            if !recipe.instructions.isEmpty {
                Section("Instructions") {
                    Text(recipe.instructions)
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
