import SwiftUI

struct MacroSummaryView: View {
    let totals: MacroTotals
    let servings: Int

    private var perServing: MacroTotals {
        totals.divided(by: Double(max(servings, 1)))
    }

    var body: some View {
        Grid(alignment: .leading, horizontalSpacing: 14, verticalSpacing: 8) {
            GridRow {
                Text("")
                Text("Total")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
                Text("Per serve")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
            }

            macroRow("Calories", total: totals.calories, serving: perServing.calories, suffix: "kcal")
            macroRow("Protein", total: totals.protein, serving: perServing.protein, suffix: "g")
            macroRow("Carbs", total: totals.carbs, serving: perServing.carbs, suffix: "g")
            macroRow("Fat", total: totals.fat, serving: perServing.fat, suffix: "g")
            macroRow("Fiber", total: totals.fiber, serving: perServing.fiber, suffix: "g")
            macroRow("Sodium", total: totals.sodium, serving: perServing.sodium, suffix: "mg")
        }
        .font(.subheadline.monospacedDigit())
    }

    private func macroRow(_ title: String, total: Double, serving: Double, suffix: String) -> some View {
        GridRow {
            Text(title)
                .foregroundStyle(.secondary)
            Text("\(total.cleanAmount) \(suffix)")
            Text("\(serving.cleanAmount) \(suffix)")
        }
    }
}
