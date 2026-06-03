import SwiftData
import SwiftUI

struct RecipeListView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Recipe.title) private var recipes: [Recipe]
    @State private var searchText = ""
    @State private var showingAddRecipe = false

    private var filteredRecipes: [Recipe] {
        let trimmedSearch = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedSearch.isEmpty else { return recipes }

        return recipes.filter { recipe in
            recipe.title.localizedCaseInsensitiveContains(trimmedSearch) ||
                recipe.tags.localizedCaseInsensitiveContains(trimmedSearch)
        }
    }

    var body: some View {
        NavigationStack {
            List {
                ForEach(filteredRecipes) { recipe in
                    NavigationLink {
                        RecipeDetailView(recipe: recipe)
                    } label: {
                        HStack(alignment: .top, spacing: 10) {
                            Text("🍽️")
                                .font(.title3)

                            VStack(alignment: .leading, spacing: 4) {
                                Text(recipe.title)
                                    .font(.headline)

                                HStack(spacing: 8) {
                                    Label("\(recipe.baseServings)", systemImage: "person.2")
                                    if !recipe.tags.isEmpty {
                                        Text(recipe.tags)
                                    }
                                }
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            }
                        }
                        .padding(.vertical, 4)
                    }
                }
                .onDelete(perform: deleteRecipes)
            }
            .navigationTitle("Recipes")
            .searchable(text: $searchText, prompt: "Search recipes or tags")
            .overlay {
                if recipes.isEmpty {
                    ContentUnavailableView(
                        "No recipes yet 🍳",
                        systemImage: "book.closed",
                        description: Text("Add recipes with exact grams and ml.")
                    )
                }
            }
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showingAddRecipe = true
                    } label: {
                        Label("Add recipe", systemImage: "plus")
                    }
                }
            }
            .sheet(isPresented: $showingAddRecipe) {
                RecipeEditorView()
            }
        }
    }

    private func deleteRecipes(at offsets: IndexSet) {
        offsets.map { filteredRecipes[$0] }.forEach(modelContext.delete)
        try? modelContext.save()
    }
}
