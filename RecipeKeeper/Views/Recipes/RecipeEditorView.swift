import PhotosUI
import SwiftData
import SwiftUI
import UIKit
import Vision

private struct IngredientDraft: Identifiable {
    let id = UUID()
    var foodID: UUID?
    var amount: Double = 100
    var unit: QuantityUnit = .grams
    var prepNote: String = ""

    init() {}

    init(foodID: UUID?, amount: Double, unit: QuantityUnit, prepNote: String) {
        self.foodID = foodID
        self.amount = amount
        self.unit = unit
        self.prepNote = prepNote
    }

    init(line: IngredientLine) {
        foodID = line.foodItem?.id
        amount = line.amount
        unit = line.unit
        prepNote = line.prepNote
    }
}

struct RecipeEditorView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \FoodItem.name) private var foods: [FoodItem]

    private let recipe: Recipe?

    @State private var title = ""
    @State private var baseServings = 4
    @State private var tags = ""
    @State private var notes = ""
    @State private var instructions = ""
    @State private var ingredientDrafts: [IngredientDraft] = [IngredientDraft()]
    @State private var selectedRecipeImage: PhotosPickerItem?
    @State private var isReadingRecipe = false
    @State private var recipeImportError: String?
    @State private var foodIDsMissingMacros: [UUID] = []
    @State private var expandedPrepNoteDraftIDs: Set<UUID> = []

    init(recipe: Recipe? = nil) {
        self.recipe = recipe
        _title = State(initialValue: recipe?.title ?? "")
        _baseServings = State(initialValue: recipe?.baseServings ?? 4)
        _tags = State(initialValue: recipe?.tags ?? "")
        _notes = State(initialValue: recipe?.notes ?? "")
        _instructions = State(initialValue: recipe?.instructions ?? "")

        let drafts = recipe?.ingredients
            .sorted { $0.sortOrder < $1.sortOrder }
            .map(IngredientDraft.init(line:))
        let missingMacroFoodIDs = recipe?.ingredients
            .compactMap(\.foodItem)
            .filter(\.needsMacroData)
            .map(\.id)

        _ingredientDrafts = State(initialValue: drafts?.isEmpty == false ? drafts ?? [] : [IngredientDraft()])
        _foodIDsMissingMacros = State(initialValue: Array(Set(missingMacroFoodIDs ?? [])))
    }

    private var canSave: Bool {
        !title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
            ingredientDrafts.contains { $0.foodID != nil && $0.amount > 0 }
    }

    private var foodsMissingMacros: [FoodItem] {
        foods
            .filter { foodIDsMissingMacros.contains($0.id) }
            .sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Recipe") {
                    TextField("Name", text: $title)
                    Stepper(value: $baseServings, in: 1...100) {
                        LabeledContent("Base servings", value: "\(baseServings)")
                    }
                    TextField("Tags", text: $tags)
                    TextField("Notes", text: $notes, axis: .vertical)

                    PhotosPicker(selection: $selectedRecipeImage, matching: .images) {
                        Label("Import recipe from photo", systemImage: "photo.on.rectangle")
                    }
                    .disabled(isReadingRecipe)

                    if isReadingRecipe {
                        ProgressView("Reading recipe")
                    }

                    if let recipeImportError {
                        Text(recipeImportError)
                            .font(.caption)
                            .foregroundStyle(.red)
                    }
                }

                Section("Ingredients") {
                    ForEach(ingredientDrafts.indices, id: \.self) { index in
                        let draft = $ingredientDrafts[index]

                        VStack(alignment: .leading, spacing: 8) {
                            HStack(alignment: .top, spacing: 10) {
                                Menu {
                                    Button("Choose food") {
                                        draft.foodID.wrappedValue = nil
                                    }

                                    ForEach(foods) { food in
                                        Button(food.name) {
                                            draft.foodID.wrappedValue = food.id
                                        }
                                    }
                                } label: {
                                    HStack(alignment: .top, spacing: 8) {
                                        Image(systemName: "fork.knife")
                                            .foregroundStyle(.secondary)

                                        Text(selectedFoodName(for: ingredientDrafts[index].foodID))
                                            .lineLimit(2)
                                            .multilineTextAlignment(.leading)
                                            .frame(maxWidth: .infinity, alignment: .leading)
                                    }
                                }
                                .frame(maxWidth: .infinity, alignment: .leading)

                                Button {
                                    togglePrepNote(for: ingredientDrafts[index].id)
                                } label: {
                                    Image(systemName: ingredientDrafts[index].prepNote.isEmpty ? "plus.circle" : "note.text")
                                }
                                .buttonStyle(.borderless)
                                .accessibilityLabel("Add prep note")
                            }

                            HStack(spacing: 10) {
                                TextField("Amount", value: draft.amount, format: .number)
                                    .keyboardType(.decimalPad)
                                    .multilineTextAlignment(.trailing)
                                    .frame(width: 92)

                                Picker("Unit", selection: draft.unit) {
                                    ForEach(QuantityUnit.allCases) { unit in
                                        Text(unit.label).tag(unit)
                                    }
                                }
                                .pickerStyle(.segmented)
                                .frame(width: 150)
                            }

                            if expandedPrepNoteDraftIDs.contains(ingredientDrafts[index].id) || !ingredientDrafts[index].prepNote.isEmpty {
                                TextField("Add prep note", text: draft.prepNote)
                                    .font(.caption)
                            }
                        }
                        .padding(.vertical, 4)
                        .swipeActions {
                            Button(role: .destructive) {
                                removeIngredientDraft(at: index)
                            } label: {
                                Label("Delete", systemImage: "trash")
                            }
                        }
                    }
                    .onDelete(perform: deleteIngredientDrafts)

                    Button {
                        ingredientDrafts.append(IngredientDraft())
                    } label: {
                        Label("Add ingredient", systemImage: "plus")
                    }
                }

                Section("Instructions") {
                    TextField("Add cooking steps, timing, and prep order", text: $instructions, axis: .vertical)
                        .lineLimit(5...10)
                }

                if !foodsMissingMacros.isEmpty {
                    Section("Macro Data Needed") {
                        Label("Tap a food to add its per-100 macro data.", systemImage: "exclamationmark.triangle")
                            .foregroundStyle(.orange)

                        ForEach(foodsMissingMacros) { food in
                            NavigationLink {
                                FoodItemEditorView(food: food)
                            } label: {
                                HStack {
                                    Text(food.name)
                                    Spacer()
                                    Text(food.macroUnit.label)
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                            }
                        }
                    }
                }
            }
            .navigationTitle(recipe == nil ? "New Recipe" : "Edit Recipe")
            .navigationBarTitleDisplayMode(.inline)
            .onChange(of: selectedRecipeImage) { _, item in
                importRecipe(from: item)
            }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                    }
                }

                ToolbarItem(placement: .confirmationAction) {
                    Button("Save", action: saveRecipe)
                        .disabled(!canSave)
                }
            }
        }
    }

    private func deleteIngredientDrafts(at offsets: IndexSet) {
        offsets.sorted(by: >).forEach(removeIngredientDraft)
    }

    private func removeIngredientDraft(at index: Int) {
        guard ingredientDrafts.indices.contains(index) else { return }

        expandedPrepNoteDraftIDs.remove(ingredientDrafts[index].id)
        ingredientDrafts.remove(at: index)
        if ingredientDrafts.isEmpty {
            ingredientDrafts.append(IngredientDraft())
        }
    }

    private func togglePrepNote(for draftID: UUID) {
        if expandedPrepNoteDraftIDs.contains(draftID) {
            expandedPrepNoteDraftIDs.remove(draftID)
        } else {
            expandedPrepNoteDraftIDs.insert(draftID)
        }
    }

    private func selectedFoodName(for foodID: UUID?) -> String {
        guard let foodID, let food = foods.first(where: { $0.id == foodID }) else {
            return "Choose food"
        }

        return food.name
    }

    private func saveRecipe() {
        let newIngredients: [IngredientLine] = ingredientDrafts.enumerated().compactMap { index, draft -> IngredientLine? in
            guard draft.amount > 0, let foodID = draft.foodID, let food = foods.first(where: { $0.id == foodID }) else {
                return nil
            }

            return IngredientLine(
                amount: draft.amount,
                unit: draft.unit,
                prepNote: draft.prepNote.trimmingCharacters(in: .whitespacesAndNewlines),
                sortOrder: index,
                foodItem: food
            )
        }
        newIngredients.forEach { ingredient in
            modelContext.insert(ingredient)
        }

        if let recipe {
            let oldIngredients = recipe.ingredients
            recipe.title = title.trimmingCharacters(in: .whitespacesAndNewlines)
            recipe.baseServings = baseServings
            recipe.tags = tags.trimmingCharacters(in: .whitespacesAndNewlines)
            recipe.notes = notes.trimmingCharacters(in: .whitespacesAndNewlines)
            recipe.instructions = instructions.trimmingCharacters(in: .whitespacesAndNewlines)
            recipe.updatedAt = .now
            recipe.ingredients = newIngredients
            oldIngredients.forEach(modelContext.delete)
        } else {
            let recipe = Recipe(
                title: title.trimmingCharacters(in: .whitespacesAndNewlines),
                baseServings: baseServings,
                tags: tags.trimmingCharacters(in: .whitespacesAndNewlines),
                notes: notes.trimmingCharacters(in: .whitespacesAndNewlines),
                instructions: instructions.trimmingCharacters(in: .whitespacesAndNewlines),
                ingredients: newIngredients
            )
            modelContext.insert(recipe)
        }

        try? modelContext.save()
        dismiss()
    }

    private func importRecipe(from item: PhotosPickerItem?) {
        guard let item else { return }

        isReadingRecipe = true
        recipeImportError = nil

        Task {
            do {
                guard let data = try await item.loadTransferable(type: Data.self),
                      let image = UIImage(data: data),
                      let cgImage = image.cgImage else {
                    throw InstructionImportError.unreadableImage
                }

                let recognizedText = try recognizeText(in: cgImage)
                let importedRecipe = Self.parseRecipe(from: recognizedText)

                if importedRecipe.title.isEmpty && importedRecipe.ingredients.isEmpty && importedRecipe.instructions.isEmpty {
                    recipeImportError = "No readable recipe text found in that image."
                } else {
                    applyImportedRecipe(importedRecipe)
                }
            } catch {
                recipeImportError = "Could not read recipe from that image."
            }

            isReadingRecipe = false
            selectedRecipeImage = nil
        }
    }

    private func applyImportedRecipe(_ importedRecipe: ImportedRecipe) {
        foodIDsMissingMacros = []

        if !importedRecipe.title.isEmpty {
            title = importedRecipe.title
        }

        if let servings = importedRecipe.servings {
            baseServings = servings
        }

        if !importedRecipe.instructions.isEmpty {
            instructions = Self.numberedInstructions(from: importedRecipe.instructions.joined(separator: "\n"))
        }

        if !importedRecipe.notes.isEmpty {
            notes = [notes, importedRecipe.notes.joined(separator: "\n")]
                .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
                .filter { !$0.isEmpty }
                .joined(separator: "\n")
        }

        let drafts = importedRecipe.ingredients.map { ingredient in
            let food = foodForImportedIngredient(ingredient)
            if food.needsMacroData {
                foodIDsMissingMacros.append(food.id)
            }

            return IngredientDraft(
                foodID: food.id,
                amount: ingredient.amount,
                unit: ingredient.unit,
                prepNote: ingredient.prepNote
            )
        }

        if !drafts.isEmpty {
            ingredientDrafts = drafts
        }

        foodIDsMissingMacros = Array(Set(foodIDsMissingMacros))
    }

    private func foodForImportedIngredient(_ ingredient: ImportedIngredient) -> FoodItem {
        if let existingFood = foods.first(where: { $0.name.localizedCaseInsensitiveCompare(ingredient.name) == .orderedSame }) {
            return existingFood
        }

        let food = FoodItem(
            name: ingredient.name,
            category: "Imported",
            macroUnit: ingredient.unit == .milliliters ? .milliliters : .grams,
            defaultQuantityUnit: ingredient.unit,
            caloriesPer100: 0,
            proteinPer100: 0,
            carbsPer100: 0,
            fatPer100: 0
        )
        modelContext.insert(food)

        return food
    }

    private func recognizeText(in image: CGImage) throws -> String {
        let request = VNRecognizeTextRequest()
        request.recognitionLevel = .accurate
        request.usesLanguageCorrection = true

        let handler = VNImageRequestHandler(cgImage: image)
        try handler.perform([request])

        return request.results?
            .compactMap { $0.topCandidates(1).first?.string }
            .joined(separator: "\n") ?? ""
    }

    private static func numberedInstructions(from text: String) -> String {
        text.components(separatedBy: .newlines)
            .map { line in
                line
                    .trimmingCharacters(in: .whitespacesAndNewlines)
                    .replacingOccurrences(
                        of: #"^(\d+[\.)]|[-*•])\s*"#,
                        with: "",
                        options: .regularExpression
                    )
            }
            .filter { !$0.isEmpty }
            .enumerated()
            .map { index, step in "\(index + 1). \(step)" }
            .joined(separator: "\n")
    }

    private static func parseRecipe(from text: String) -> ImportedRecipe {
        let lines = text.components(separatedBy: .newlines)
            .map(cleanOCRLine)
            .filter { !$0.isEmpty }

        let ingredientsIndex = lines.firstIndex { $0.localizedCaseInsensitiveContains("ingredients") }
        let methodIndex = lines.firstIndex { line in
            line.localizedCaseInsensitiveContains("method") ||
                line.localizedCaseInsensitiveContains("instructions") ||
                line.localizedCaseInsensitiveContains("directions")
        }

        let titleLine = lines.first { line in
            !line.localizedCaseInsensitiveContains("ingredients") &&
                !line.localizedCaseInsensitiveContains("method")
        } ?? ""

        let title = titleLine
            .replacingOccurrences(of: #"\(\s*\d+\s*servings?\s*\)"#, with: "", options: [.regularExpression, .caseInsensitive])
            .trimmingCharacters(in: .whitespacesAndNewlines)

        let servings = firstInteger(in: titleLine.matching(#"\(\s*(\d+)\s*servings?\s*\)"#)?[safe: 1])

        let ingredientLines: [String]
        if let ingredientsIndex {
            let detectedEndIndex = firstLikelyMethodLineIndex(in: lines, after: ingredientsIndex)
            let endIndex = methodIndex ?? detectedEndIndex ?? lines.endIndex
            ingredientLines = Array(lines[(ingredientsIndex + 1)..<endIndex])
        } else {
            ingredientLines = []
        }

        let fallbackMethodIndex = methodIndex ?? firstLikelyMethodLineIndex(in: lines, after: ingredientsIndex ?? 0)

        let methodLines: [String]
        if let methodIndex {
            methodLines = Array(lines[(methodIndex + 1)..<lines.endIndex])
        } else if let fallbackMethodIndex {
            methodLines = Array(lines[fallbackMethodIndex..<lines.endIndex])
        } else {
            methodLines = []
        }

        let optionalLines = methodLines.filter { $0.localizedCaseInsensitiveContains("optional") }
        let instructionLines = methodLines.filter { !$0.localizedCaseInsensitiveContains("optional") }

        return ImportedRecipe(
            title: title,
            servings: servings,
            ingredients: ingredientLines.compactMap(parseIngredientLine),
            instructions: instructionLines.map(stripLeadingListMarker).filter { !$0.isEmpty },
            notes: optionalLines
        )
    }

    private static func parseIngredientLine(_ line: String) -> ImportedIngredient? {
        let cleanedLine = stripLeadingListMarker(line)
        guard !cleanedLine.isEmpty, !isNonIngredientLine(cleanedLine) else { return nil }

        if let parsed = parseIngredientWithUnit(cleanedLine) {
            return parsed
        }

        if let parsed = parseCountIngredient(cleanedLine) {
            return parsed
        }

        guard isLikelyStandaloneIngredient(cleanedLine) else { return nil }

        return ImportedIngredient(amount: 1, unit: .count, name: normalizedFoodName(cleanedLine), prepNote: "")
    }

    private static func parseIngredientWithUnit(_ line: String) -> ImportedIngredient? {
        let pattern = #"^([0-9]+(?:[./][0-9]+)?|[½¼¾⅓⅔⅛⅜⅝⅞]+)(?:\s*[–-]\s*([0-9]+(?:[./][0-9]+)?))?\s*(g|gram|grams|ml|milliliter|milliliters|tsp|teaspoon|teaspoons|tbsp|tablespoon|tablespoons)\s+(.+)$"#
        guard let match = line.matching(pattern),
              let amountText = match[safe: 1],
              let unitText = match[safe: 3],
              let nameText = match[safe: 4],
              let amount = amountValue(from: amountText) else {
            return nil
        }

        let lowerUnit = unitText.lowercased()
        let unit: QuantityUnit
        let convertedAmount: Double

        if lowerUnit.hasPrefix("g") || lowerUnit.hasPrefix("gram") {
            unit = .grams
            convertedAmount = amount
        } else if lowerUnit.hasPrefix("ml") || lowerUnit.hasPrefix("milliliter") {
            unit = .milliliters
            convertedAmount = amount
        } else if lowerUnit.hasPrefix("tbsp") || lowerUnit.hasPrefix("tablespoon") {
            unit = .milliliters
            convertedAmount = amount * 15
        } else {
            unit = .milliliters
            convertedAmount = amount * 5
        }

        let parts = splitIngredientNameAndPrep(nameText, unit: unit)
        return ImportedIngredient(amount: convertedAmount, unit: unit, name: parts.name, prepNote: parts.prepNote)
    }

    private static func parseCountIngredient(_ line: String) -> ImportedIngredient? {
        let pattern = #"^([0-9]+(?:[./][0-9]+)?|[½¼¾⅓⅔⅛⅜⅝⅞]+)\s+(.+)$"#
        guard let match = line.matching(pattern),
              let amountText = match[safe: 1],
              let nameText = match[safe: 2],
              let amount = amountValue(from: amountText) else {
            return nil
        }

        let parts = splitIngredientNameAndPrep(nameText, unit: .count)
        return ImportedIngredient(amount: amount, unit: .count, name: parts.name, prepNote: parts.prepNote)
    }

    private static func splitIngredientNameAndPrep(_ text: String, unit: QuantityUnit) -> (name: String, prepNote: String) {
        let pieces = text.split(separator: ",", maxSplits: 1).map(String.init)
        let rawName = pieces[0]
            .replacingOccurrences(of: #"\s*\((optional)\)\s*"#, with: "", options: [.regularExpression, .caseInsensitive])
            .trimmingCharacters(in: .whitespacesAndNewlines)
        let normalizedName = normalizedFoodName(rawName)
        let descriptor = leadingDescriptor(in: rawName, normalizedName: normalizedName)
        let commaPrepNote = pieces.count > 1 ? pieces[1].trimmingCharacters(in: .whitespacesAndNewlines) : ""
        let prepNote = [descriptor, commaPrepNote]
            .filter { !$0.isEmpty }
            .joined(separator: ", ")

        return (unit == .count ? normalizedName : rawName, prepNote)
    }

    private static func firstLikelyMethodLineIndex(in lines: [String], after ingredientsIndex: Int) -> Int? {
        lines[(ingredientsIndex + 1)..<lines.endIndex].firstIndex { line in
            isMethodHeading(line) ||
                line.localizedCaseInsensitiveContains("optional") ||
                looksLikeNumberedInstructionLine(line) ||
                looksLikeInstructionLine(line)
        }
    }

    private static func isMethodHeading(_ line: String) -> Bool {
        let lowercasedLine = line.lowercased()
        return lowercasedLine == "method" ||
            lowercasedLine == "instructions" ||
            lowercasedLine == "directions"
    }

    private static func isNonIngredientLine(_ line: String) -> Bool {
        let lowercasedLine = line.lowercased()
        return isMethodHeading(line) ||
            lowercasedLine.localizedCaseInsensitiveContains("optional") ||
            looksLikeInstructionLine(line)
    }

    private static func looksLikeInstructionLine(_ line: String) -> Bool {
        let cleanedLine = stripLeadingListMarker(line).lowercased()
        let cookingVerbs = [
            "add", "cook", "saute", "sauté", "stir", "toss", "reserve", "simmer",
            "finish", "mix", "combine", "boil", "bake", "fry", "grill", "season",
            "whisk", "fold", "knead", "roast", "steam", "blend", "drain", "rinse",
            "chop", "slice", "dice", "mince", "preheat"
        ]

        return cookingVerbs.contains { verb in
            cleanedLine == verb || cleanedLine.hasPrefix("\(verb) ")
        }
    }

    private static func looksLikeNumberedInstructionLine(_ line: String) -> Bool {
        guard line.range(of: #"^\d+[\.)]\s+"#, options: .regularExpression) != nil else {
            return false
        }

        return looksLikeInstructionLine(line)
    }

    private static func isLikelyStandaloneIngredient(_ line: String) -> Bool {
        let lowercasedLine = line.lowercased()
        let foodWords = [
            "flakes", "salt", "pepper", "oregano", "butter", "oil", "zest", "juice",
            "garlic", "onion", "tomato", "prawn", "prawns", "fusilli", "pasta"
        ]

        return foodWords.contains { lowercasedLine.localizedCaseInsensitiveContains($0) }
    }

    private static func normalizedFoodName(_ name: String) -> String {
        let lowercasedName = name.lowercased()
            .replacingOccurrences(of: #"\s*\((optional)\)\s*"#, with: "", options: [.regularExpression, .caseInsensitive])
            .trimmingCharacters(in: .whitespacesAndNewlines)

        let descriptorPattern = #"^(small|medium|large|fresh|dried|diced|minced|chopped|sliced|zested|juiced)\s+"#
        let withoutLeadingDescriptor = lowercasedName.replacingOccurrences(
            of: descriptorPattern,
            with: "",
            options: [.regularExpression, .caseInsensitive]
        )

        let unitWords = [
            "cloves": "clove",
            "tomatoes": "tomato",
            "onions": "onion",
            "prawns": "prawn"
        ]

        for (plural, singular) in unitWords where withoutLeadingDescriptor.hasSuffix(plural) {
            return withoutLeadingDescriptor.replacingOccurrences(
                of: #"\b\#(plural)$"#,
                with: singular,
                options: .regularExpression
            )
        }

        return withoutLeadingDescriptor
    }

    private static func leadingDescriptor(in rawName: String, normalizedName: String) -> String {
        let lowercasedRawName = rawName.lowercased().trimmingCharacters(in: .whitespacesAndNewlines)
        guard lowercasedRawName != normalizedName,
              lowercasedRawName.hasSuffix(normalizedName) else {
            return ""
        }

        return lowercasedRawName
            .replacingOccurrences(of: normalizedName, with: "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private static func stripLeadingListMarker(_ line: String) -> String {
        line.replacingOccurrences(
            of: #"^(\d+[\.)]|[-*•])\s*"#,
            with: "",
            options: .regularExpression
        )
        .trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private static func cleanOCRLine(_ line: String) -> String {
        line.replacingOccurrences(of: "—", with: "-")
            .replacingOccurrences(of: "–", with: "-")
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private static func amountValue(from text: String) -> Double? {
        switch text {
        case "½": return 0.5
        case "¼": return 0.25
        case "¾": return 0.75
        case "⅓": return 1.0 / 3.0
        case "⅔": return 2.0 / 3.0
        case "⅛": return 0.125
        case "⅜": return 0.375
        case "⅝": return 0.625
        case "⅞": return 0.875
        default:
            if text.contains("/") {
                let parts = text.split(separator: "/").compactMap { Double($0) }
                guard parts.count == 2, parts[1] != 0 else { return nil }
                return parts[0] / parts[1]
            }

            return Double(text)
        }
    }

    private static func firstInteger(in text: String?) -> Int? {
        guard let text else { return nil }
        return Int(text.filter(\.isNumber))
    }
}

private enum InstructionImportError: Error {
    case unreadableImage
}

private struct ImportedRecipe {
    var title: String
    var servings: Int?
    var ingredients: [ImportedIngredient]
    var instructions: [String]
    var notes: [String]
}

private struct ImportedIngredient {
    var amount: Double
    var unit: QuantityUnit
    var name: String
    var prepNote: String
}

private extension String {
    func matching(_ pattern: String) -> [String]? {
        guard let regex = try? NSRegularExpression(pattern: pattern, options: [.caseInsensitive]) else {
            return nil
        }

        let range = NSRange(startIndex..., in: self)
        guard let match = regex.firstMatch(in: self, range: range) else {
            return nil
        }

        return (0..<match.numberOfRanges).map { index in
            guard let range = Range(match.range(at: index), in: self) else {
                return ""
            }

            return String(self[range])
        }
    }
}

private extension Array {
    subscript(safe index: Index) -> Element? {
        indices.contains(index) ? self[index] : nil
    }
}
