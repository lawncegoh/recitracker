import SwiftData
import SwiftUI

@main
struct RecipeKeeperApp: App {
    var body: some Scene {
        WindowGroup {
            RootView()
        }
        .modelContainer(for: [
            FoodItem.self,
            IngredientLine.self,
            Recipe.self
        ])
    }
}
