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
                Section {
                    ForEach(filteredFoods) { food in
                        NavigationLink {
                            FoodItemEditorView(food: food)
                        } label: {
                            MacroFoodRow(food: food)
                        }
                    }
                    .onDelete(perform: deleteFoods)
                } header: {
                    HStack {
                        Text("Food")
                            .frame(maxWidth: .infinity, alignment: .leading)
                        Text("Cal")
                            .frame(width: 48, alignment: .trailing)
                        Text("P")
                            .frame(width: 42, alignment: .trailing)
                        Text("C")
                            .frame(width: 42, alignment: .trailing)
                        Text("F")
                            .frame(width: 42, alignment: .trailing)
                    }
                    .font(.caption.monospacedDigit())
                }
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
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            VStack(alignment: .leading, spacing: 2) {
                Text(food.name)
                    .font(.body)
                Text("\(food.category) - \(food.macroUnit.label)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            Text(food.caloriesPer100.cleanAmount)
                .frame(width: 48, alignment: .trailing)
            Text(food.proteinPer100.cleanAmount)
                .frame(width: 42, alignment: .trailing)
            Text(food.carbsPer100.cleanAmount)
                .frame(width: 42, alignment: .trailing)
            Text(food.fatPer100.cleanAmount)
                .frame(width: 42, alignment: .trailing)
        }
        .font(.subheadline.monospacedDigit())
    }
}
