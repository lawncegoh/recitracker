import Foundation
import SwiftData

@Model
final class Recipe {
    @Attribute(.unique) var id: UUID
    var title: String
    var baseServings: Int
    var tags: String
    var notes: String
    var instructions: String
    var createdAt: Date
    var updatedAt: Date

    @Relationship(deleteRule: .cascade, inverse: \IngredientLine.recipe)
    var ingredients: [IngredientLine]

    init(
        id: UUID = UUID(),
        title: String,
        baseServings: Int,
        tags: String = "",
        notes: String = "",
        instructions: String = "",
        createdAt: Date = .now,
        updatedAt: Date = .now,
        ingredients: [IngredientLine] = []
    ) {
        self.id = id
        self.title = title
        self.baseServings = max(baseServings, 1)
        self.tags = tags
        self.notes = notes
        self.instructions = instructions
        self.createdAt = createdAt
        self.updatedAt = updatedAt
        self.ingredients = ingredients
    }
}

@Model
final class IngredientLine {
    @Attribute(.unique) var id: UUID
    var amount: Double
    var unitRaw: String
    var prepNote: String
    var sortOrder: Int
    var recipe: Recipe?
    var foodItem: FoodItem?

    init(
        id: UUID = UUID(),
        amount: Double,
        unit: QuantityUnit,
        prepNote: String = "",
        sortOrder: Int = 0,
        foodItem: FoodItem? = nil
    ) {
        self.id = id
        self.amount = amount
        self.unitRaw = unit.rawValue
        self.prepNote = prepNote
        self.sortOrder = sortOrder
        self.foodItem = foodItem
    }

    var unit: QuantityUnit {
        get { QuantityUnit(rawValue: unitRaw) ?? .grams }
        set { unitRaw = newValue.rawValue }
    }
}
