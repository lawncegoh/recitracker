import Foundation
import SwiftData

enum SeedData {
    static func insertDefaultsIfNeeded(context: ModelContext) {
        do {
            let descriptor = FetchDescriptor<FoodItem>()
            guard try context.fetch(descriptor).isEmpty else { return }

            let chicken = FoodItem(
                name: "Chicken breast",
                category: "Protein",
                caloriesPer100: 165,
                proteinPer100: 31,
                carbsPer100: 0,
                fatPer100: 3.6,
                sodiumPer100: 74
            )

            let cookedRice = FoodItem(
                name: "Cooked white rice",
                category: "Carb",
                caloriesPer100: 130,
                proteinPer100: 2.7,
                carbsPer100: 28.2,
                fatPer100: 0.3,
                fiberPer100: 0.4,
                sodiumPer100: 1
            )

            let broccoli = FoodItem(
                name: "Broccoli",
                category: "Vegetable",
                caloriesPer100: 35,
                proteinPer100: 2.4,
                carbsPer100: 7.2,
                fatPer100: 0.4,
                fiberPer100: 3.3,
                sodiumPer100: 41
            )

            let oliveOil = FoodItem(
                name: "Olive oil",
                category: "Fat",
                macroUnit: .milliliters,
                defaultQuantityUnit: .milliliters,
                caloriesPer100: 824,
                proteinPer100: 0,
                carbsPer100: 0,
                fatPer100: 91.6,
                densityGramPerMilliliter: 0.91
            )

            let soySauce = FoodItem(
                name: "Soy sauce",
                category: "Sauce",
                macroUnit: .milliliters,
                defaultQuantityUnit: .milliliters,
                caloriesPer100: 53,
                proteinPer100: 8.1,
                carbsPer100: 4.9,
                fatPer100: 0.6,
                sodiumPer100: 5493
            )

            let egg = FoodItem(
                name: "Egg",
                category: "Protein",
                defaultQuantityUnit: .count,
                caloriesPer100: 143,
                proteinPer100: 12.6,
                carbsPer100: 0.7,
                fatPer100: 9.5,
                sodiumPer100: 142,
                gramsPerCount: 50
            )

            let foods = [chicken, cookedRice, broccoli, oliveOil, soySauce, egg]
            foods.forEach(context.insert)

            let recipe = Recipe(
                title: "Chicken Rice Meal Prep",
                baseServings: 4,
                tags: "meal prep, high protein",
                notes: "Base recipe stores solids in grams and liquids in ml.",
                instructions: """
                Season chicken, then cook until done.
                Steam broccoli until tender.
                Portion cooked rice, chicken, broccoli, olive oil, and soy sauce into containers.
                """
            )

            recipe.ingredients = [
                IngredientLine(amount: 600, unit: .grams, prepNote: "cooked and sliced", sortOrder: 0, foodItem: chicken),
                IngredientLine(amount: 800, unit: .grams, sortOrder: 1, foodItem: cookedRice),
                IngredientLine(amount: 400, unit: .grams, sortOrder: 2, foodItem: broccoli),
                IngredientLine(amount: 30, unit: .milliliters, sortOrder: 3, foodItem: oliveOil),
                IngredientLine(amount: 45, unit: .milliliters, prepNote: "adjust to taste", sortOrder: 4, foodItem: soySauce)
            ]

            context.insert(recipe)
            try context.save()
        } catch {
            assertionFailure("Failed to seed default recipe data: \(error)")
        }
    }
}
