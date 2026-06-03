import SwiftData
import SwiftUI

struct RootView: View {
    @Environment(\.modelContext) private var modelContext

    var body: some View {
        TabView {
            RecipeListView()
                .tabItem {
                    Label("Recipes 🍽️", systemImage: "book.closed")
                }

            FoodMacrosView()
                .tabItem {
                    Label("Foods 🥦", systemImage: "tablecells")
                }
        }
        .onAppear {
            SeedData.insertDefaultsIfNeeded(context: modelContext)
        }
    }
}

#Preview {
    RootView()
        .modelContainer(for: [FoodItem.self, IngredientLine.self, Recipe.self], inMemory: true)
}
