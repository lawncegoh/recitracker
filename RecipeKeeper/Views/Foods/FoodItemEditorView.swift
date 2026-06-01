import SwiftData
import SwiftUI

struct FoodItemEditorView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    private let food: FoodItem?

    @State private var name: String
    @State private var category: String
    @State private var macroUnit: MacroBasisUnit
    @State private var defaultQuantityUnit: QuantityUnit
    @State private var caloriesPer100: Double
    @State private var proteinPer100: Double
    @State private var carbsPer100: Double
    @State private var fatPer100: Double
    @State private var fiberPer100: Double
    @State private var sodiumPer100: Double
    @State private var densityText: String
    @State private var gramsPerCountText: String

    init(food: FoodItem? = nil) {
        self.food = food
        _name = State(initialValue: food?.name ?? "")
        _category = State(initialValue: food?.category ?? "")
        _macroUnit = State(initialValue: food?.macroUnit ?? .grams)
        _defaultQuantityUnit = State(initialValue: food?.defaultQuantityUnit ?? .grams)
        _caloriesPer100 = State(initialValue: food?.caloriesPer100 ?? 0)
        _proteinPer100 = State(initialValue: food?.proteinPer100 ?? 0)
        _carbsPer100 = State(initialValue: food?.carbsPer100 ?? 0)
        _fatPer100 = State(initialValue: food?.fatPer100 ?? 0)
        _fiberPer100 = State(initialValue: food?.fiberPer100 ?? 0)
        _sodiumPer100 = State(initialValue: food?.sodiumPer100 ?? 0)
        _densityText = State(initialValue: food?.densityGramPerMilliliter.map { String($0) } ?? "")
        _gramsPerCountText = State(initialValue: food?.gramsPerCount.map { String($0) } ?? "")
    }

    private var canSave: Bool {
        !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var body: some View {
        Form {
            Section("Food") {
                TextField("Name", text: $name)
                TextField("Category", text: $category)

                Picker("Macro basis", selection: $macroUnit) {
                    ForEach(MacroBasisUnit.allCases) { unit in
                        Text(unit.label).tag(unit)
                    }
                }
                .pickerStyle(.segmented)

                Picker("Default recipe unit", selection: $defaultQuantityUnit) {
                    ForEach(QuantityUnit.allCases) { unit in
                        Text(unit.label).tag(unit)
                    }
                }
                .pickerStyle(.segmented)
            }

            Section("Macros per 100") {
                numberField("Calories", value: $caloriesPer100, suffix: "kcal")
                numberField("Protein", value: $proteinPer100, suffix: "g")
                numberField("Carbs", value: $carbsPer100, suffix: "g")
                numberField("Fat", value: $fatPer100, suffix: "g")
                numberField("Fiber", value: $fiberPer100, suffix: "g")
                numberField("Sodium", value: $sodiumPer100, suffix: "mg")
            }

            Section("Conversions") {
                TextField("Density g/ml", text: $densityText)
                    .keyboardType(.decimalPad)
                TextField("Grams per count", text: $gramsPerCountText)
                    .keyboardType(.decimalPad)
            }
        }
        .navigationTitle(food == nil ? "New Food" : "Edit Food")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("Cancel") {
                    dismiss()
                }
            }

            ToolbarItem(placement: .confirmationAction) {
                Button("Save", action: saveFood)
                    .disabled(!canSave)
            }
        }
    }

    private func numberField(_ title: String, value: Binding<Double>, suffix: String) -> some View {
        HStack {
            Text(title)
            Spacer()
            TextField(title, value: value, format: .number)
                .keyboardType(.decimalPad)
                .multilineTextAlignment(.trailing)
                .frame(width: 100)
            Text(suffix)
                .foregroundStyle(.secondary)
                .frame(width: 36, alignment: .leading)
        }
    }

    private func saveFood() {
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedCategory = category.trimmingCharacters(in: .whitespacesAndNewlines)
        let density = Double(densityText.trimmingCharacters(in: .whitespacesAndNewlines))
        let gramsPerCount = Double(gramsPerCountText.trimmingCharacters(in: .whitespacesAndNewlines))

        if let food {
            food.name = trimmedName
            food.category = trimmedCategory.isEmpty ? "General" : trimmedCategory
            food.macroUnit = macroUnit
            food.defaultQuantityUnit = defaultQuantityUnit
            food.caloriesPer100 = caloriesPer100
            food.proteinPer100 = proteinPer100
            food.carbsPer100 = carbsPer100
            food.fatPer100 = fatPer100
            food.fiberPer100 = fiberPer100
            food.sodiumPer100 = sodiumPer100
            food.densityGramPerMilliliter = density
            food.gramsPerCount = gramsPerCount
            food.updatedAt = .now
        } else {
            let food = FoodItem(
                name: trimmedName,
                category: trimmedCategory.isEmpty ? "General" : trimmedCategory,
                macroUnit: macroUnit,
                defaultQuantityUnit: defaultQuantityUnit,
                caloriesPer100: caloriesPer100,
                proteinPer100: proteinPer100,
                carbsPer100: carbsPer100,
                fatPer100: fatPer100,
                fiberPer100: fiberPer100,
                sodiumPer100: sodiumPer100,
                densityGramPerMilliliter: density,
                gramsPerCount: gramsPerCount
            )
            modelContext.insert(food)
        }

        try? modelContext.save()
        dismiss()
    }
}
