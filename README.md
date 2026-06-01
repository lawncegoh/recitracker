# RecipeKeeper

RecipeKeeper is a SwiftUI iOS app scaffold for storing recipes with exact metric quantities, scaling them for meal prep or groups, and tracking editable food macros.

## Current MVP

- Recipe library backed by SwiftData, with create, edit, and delete flows.
- Ingredient amounts stored as grams, milliliters, or count.
- Scaling by target servings with sensible rounding.
- Editable food macro table using `per 100 g` or `per 100 ml`.
- Macro totals and per-serving macros calculated from recipe ingredients.
- Seed data for common foods and a meal prep recipe.

## Open in Xcode

Open `RecipeKeeper.xcodeproj` in Xcode 15 or later, select an iOS 17+ simulator, then run the `RecipeKeeper` scheme.

This workspace was generated on Windows, so the iOS build has not been compiled locally here.

## Data Assumptions

- Solids should use grams.
- Liquids should use milliliters.
- Count is available only when useful, such as eggs.
- Count-based ingredients need `gramsPerCount` to contribute to macro totals.
- Cross-unit g/ml conversion needs `densityGramPerMilliliter`.
