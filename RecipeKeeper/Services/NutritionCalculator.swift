import Foundation

struct MacroTotals {
    var calories: Double = 0
    var protein: Double = 0
    var carbs: Double = 0
    var fat: Double = 0
    var fiber: Double = 0
    var sodium: Double = 0

    static let zero = MacroTotals()

    var hasValues: Bool {
        calories > 0 || protein > 0 || carbs > 0 || fat > 0 || fiber > 0 || sodium > 0
    }

    func divided(by divisor: Double) -> MacroTotals {
        guard divisor > 0 else { return .zero }

        return MacroTotals(
            calories: calories / divisor,
            protein: protein / divisor,
            carbs: carbs / divisor,
            fat: fat / divisor,
            fiber: fiber / divisor,
            sodium: sodium / divisor
        )
    }
}

struct ScaledIngredient: Identifiable {
    let id: UUID
    let name: String
    let amount: Double
    let unit: QuantityUnit
    let prepNote: String

    var displayAmount: String {
        "\(amount.cleanAmount) \(unit.label)"
    }
}

enum NutritionCalculator {
    static func scaleFactor(for recipe: Recipe, targetServings: Int) -> Double {
        Double(max(targetServings, 1)) / Double(max(recipe.baseServings, 1))
    }

    static func scaledIngredients(for recipe: Recipe, targetServings: Int) -> [ScaledIngredient] {
        let factor = scaleFactor(for: recipe, targetServings: targetServings)

        return recipe.ingredients
            .sorted { $0.sortOrder < $1.sortOrder }
            .map { line in
                ScaledIngredient(
                    id: line.id,
                    name: line.foodItem?.name ?? "Ingredient",
                    amount: roundedAmount(line.amount * factor, unit: line.unit),
                    unit: line.unit,
                    prepNote: line.prepNote
                )
            }
    }

    static func macros(for recipe: Recipe, targetServings: Int) -> MacroTotals {
        let factor = scaleFactor(for: recipe, targetServings: targetServings)

        return recipe.ingredients.reduce(.zero) { totals, line in
            guard let food = line.foodItem else { return totals }
            let lineMacros = macros(for: food, amount: line.amount * factor, unit: line.unit)

            return MacroTotals(
                calories: totals.calories + lineMacros.calories,
                protein: totals.protein + lineMacros.protein,
                carbs: totals.carbs + lineMacros.carbs,
                fat: totals.fat + lineMacros.fat,
                fiber: totals.fiber + lineMacros.fiber,
                sodium: totals.sodium + lineMacros.sodium
            )
        }
    }

    static func macros(for food: FoodItem, amount: Double, unit: QuantityUnit) -> MacroTotals {
        guard let basisAmount = macroBasisAmount(for: food, amount: amount, unit: unit) else {
            return .zero
        }

        let multiplier = basisAmount / 100

        return MacroTotals(
            calories: food.caloriesPer100 * multiplier,
            protein: food.proteinPer100 * multiplier,
            carbs: food.carbsPer100 * multiplier,
            fat: food.fatPer100 * multiplier,
            fiber: food.fiberPer100 * multiplier,
            sodium: food.sodiumPer100 * multiplier
        )
    }

    static func roundedAmount(_ amount: Double, unit: QuantityUnit) -> Double {
        switch unit {
        case .grams, .milliliters:
            if amount < 10 {
                return (amount * 10).rounded() / 10
            }

            return amount.rounded()
        case .count:
            return (amount * 10).rounded() / 10
        }
    }

    private static func macroBasisAmount(for food: FoodItem, amount: Double, unit: QuantityUnit) -> Double? {
        switch (food.macroUnit, unit) {
        case (.grams, .grams), (.milliliters, .milliliters):
            return amount
        case (.grams, .milliliters):
            guard let density = food.densityGramPerMilliliter else { return nil }
            return amount * density
        case (.milliliters, .grams):
            guard let density = food.densityGramPerMilliliter, density > 0 else { return nil }
            return amount / density
        case (.grams, .count):
            guard let gramsPerCount = food.gramsPerCount else { return nil }
            return amount * gramsPerCount
        case (.milliliters, .count):
            return nil
        }
    }
}
