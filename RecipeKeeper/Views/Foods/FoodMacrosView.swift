import SwiftData
import SwiftUI

struct FoodMacrosView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \FoodItem.name) private var foods: [FoodItem]
    @State private var searchText = ""
    @State private var showingAddFood = false

    private var filteredFoods: [FoodItem] {
        let trimmedSearch = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedSearch.isEmpty else { return foods }

        return foods.filter { food in
            food.name.localizedCaseInsensitiveContains(trimmedSearch) ||
                food.category.localizedCaseInsensitiveContains(trimmedSearch)
        }
    }

    var body: some View {
        NavigationStack {
            List {
                ForEach(filteredFoods) { food in
                    NavigationLink {
                        FoodItemEditorView(food: food)
                    } label: {
                        MacroFoodRow(food: food)
                    }
                }
                .onDelete(perform: deleteFoods)
            }
            .navigationTitle("Food Macros")
            .searchable(text: $searchText, prompt: "Search foods")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showingAddFood = true
                    } label: {
                        Label("Add food", systemImage: "plus")
                    }
                }
            }
            .sheet(isPresented: $showingAddFood) {
                NavigationStack {
                    FoodItemEditorView()
                }
            }
        }
    }

    private func deleteFoods(at offsets: IndexSet) {
        offsets.map { filteredFoods[$0] }.forEach(modelContext.delete)
        try? modelContext.save()
    }
}

private struct MacroFoodRow: View {
    let food: FoodItem

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .firstTextBaseline) {
                HStack(spacing: 8) {
                    Text("🥗")
                    Text(food.name)
                        .font(.headline)
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                Text(food.macroUnit.label)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            HStack(spacing: 12) {
                macroValue("Cal", value: food.caloriesPer100, suffix: "kcal")
                macroValue("P", value: food.proteinPer100, suffix: "g")
                macroValue("C", value: food.carbsPer100, suffix: "g")
                macroValue("F", value: food.fatPer100, suffix: "g")
            }
        }
        .padding(.vertical, 4)
    }

    private func macroValue(_ title: String, value: Double, suffix: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title)
                .font(.caption2)
                .foregroundStyle(.secondary)
            Text("\(value.cleanAmount) \(suffix)")
                .font(.subheadline.monospacedDigit())
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
