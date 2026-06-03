import Foundation
import SwiftData

@Model
final class FoodItem {
    @Attribute(.unique) var id: UUID
    var name: String
    var category: String
    var macroUnitRaw: String
    var defaultQuantityUnitRaw: String
    var caloriesPer100: Double
    var proteinPer100: Double
    var carbsPer100: Double
    var fatPer100: Double
    var fiberPer100: Double
    var sodiumPer100: Double
    var densityGramPerMilliliter: Double?
    var gramsPerCount: Double?
    var updatedAt: Date

    init(
        id: UUID = UUID(),
        name: String,
        category: String = "General",
        macroUnit: MacroBasisUnit = .grams,
        defaultQuantityUnit: QuantityUnit = .grams,
        caloriesPer100: Double,
        proteinPer100: Double,
        carbsPer100: Double,
        fatPer100: Double,
        fiberPer100: Double = 0,
        sodiumPer100: Double = 0,
        densityGramPerMilliliter: Double? = nil,
        gramsPerCount: Double? = nil,
        updatedAt: Date = .now
    ) {
        self.id = id
        self.name = name
        self.category = category
        self.macroUnitRaw = macroUnit.rawValue
        self.defaultQuantityUnitRaw = defaultQuantityUnit.rawValue
        self.caloriesPer100 = caloriesPer100
        self.proteinPer100 = proteinPer100
        self.carbsPer100 = carbsPer100
        self.fatPer100 = fatPer100
        self.fiberPer100 = fiberPer100
        self.sodiumPer100 = sodiumPer100
        self.densityGramPerMilliliter = densityGramPerMilliliter
        self.gramsPerCount = gramsPerCount
        self.updatedAt = updatedAt
    }

    var macroUnit: MacroBasisUnit {
        get { MacroBasisUnit(rawValue: macroUnitRaw) ?? .grams }
        set { macroUnitRaw = newValue.rawValue }
    }

    var defaultQuantityUnit: QuantityUnit {
        get { QuantityUnit(rawValue: defaultQuantityUnitRaw) ?? .grams }
        set { defaultQuantityUnitRaw = newValue.rawValue }
    }

    var needsMacroData: Bool {
        caloriesPer100 == 0 &&
            proteinPer100 == 0 &&
            carbsPer100 == 0 &&
            fatPer100 == 0 &&
            fiberPer100 == 0 &&
            sodiumPer100 == 0
    }
}
