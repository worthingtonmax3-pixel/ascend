import Foundation

enum Catalog {
    private static func e(_ id: String, _ name: String, _ load: Load, _ p: [Muscle], _ s: [Muscle], _ m: Double, _ f: Double) -> Exercise {
        Exercise(id: id, name: name, load: load, primary: p, secondary: s, male: m, female: f)
    }

    // The standards are this app's own scale. They are not from a federation.
    static let all: [Exercise] = [
        e("bench", "Bench press", .weight, [.chest], [.triceps, .frontDelts], 1.75, 1.10),
        e("incline-bench", "Incline bench press", .weight, [.chest, .frontDelts], [.triceps], 1.45, 0.92),
        e("db-bench", "Dumbbell bench press", .perHand, [.chest], [.triceps, .frontDelts], 0.68, 0.42),
        e("incline-db", "Incline dumbbell press", .perHand, [.chest, .frontDelts], [.triceps], 0.60, 0.37),
        e("chest-machine", "Chest press machine", .weight, [.chest], [.triceps], 1.70, 1.05),
        e("pec-deck", "Pec deck", .weight, [.chest], [], 1.30, 0.80),
        e("cable-fly", "Cable fly", .perHand, [.chest], [], 0.45, 0.28),
        e("dip", "Dip", .bodyweight, [.chest, .triceps], [.frontDelts], 1.90, 1.50),
        e("push-up", "Push-up", .reps, [.chest], [.triceps, .frontDelts], 60, 35),

        e("squat", "Back squat", .weight, [.quads, .glutes], [.hamstrings, .lowerBack], 2.40, 1.85),
        e("front-squat", "Front squat", .weight, [.quads], [.glutes, .abs], 1.95, 1.50),
        e("leg-press", "Leg press", .weight, [.quads], [.glutes], 4.60, 3.70),
        e("hack-squat", "Hack squat", .weight, [.quads], [.glutes], 2.70, 2.10),
        e("leg-extension", "Leg extension", .weight, [.quads], [], 1.60, 1.25),
        e("split-squat", "Bulgarian split squat", .perHand, [.quads, .glutes], [.hamstrings], 0.60, 0.48),
        e("lunge", "Dumbbell lunge", .perHand, [.quads, .glutes], [.hamstrings], 0.60, 0.48),
        e("rdl", "Romanian deadlift", .weight, [.hamstrings, .glutes], [.lowerBack], 2.20, 1.80),
        e("hip-thrust", "Hip thrust", .weight, [.glutes], [.hamstrings], 3.00, 2.70),
        e("lying-curl", "Lying leg curl", .weight, [.hamstrings], [], 1.15, 0.85),
        e("seated-leg-curl", "Seated leg curl", .weight, [.hamstrings], [], 1.30, 1.00),
        e("calf-raise", "Standing calf raise", .weight, [.calves], [], 2.40, 1.90),
        e("seated-calf", "Seated calf raise", .weight, [.calves], [], 1.60, 1.20),

        e("deadlift", "Deadlift", .weight, [.lowerBack, .hamstrings, .glutes], [.traps, .midBack, .forearms, .lats], 2.85, 2.20),
        e("row", "Barbell row", .weight, [.midBack, .lats], [.biceps, .rearDelts], 1.55, 1.00),
        e("db-row", "Dumbbell row", .perHand, [.lats, .midBack], [.biceps], 0.72, 0.46),
        e("pull-up", "Pull-up", .bodyweight, [.lats], [.biceps, .midBack], 1.75, 1.40),
        e("chin-up", "Chin-up", .bodyweight, [.lats, .biceps], [.midBack], 1.80, 1.42),
        e("pulldown", "Lat pulldown", .weight, [.lats], [.biceps], 1.45, 1.00),
        e("cable-row", "Seated cable row", .weight, [.midBack, .lats], [.biceps], 1.50, 1.05),
        e("tbar-row", "T-bar row", .weight, [.midBack], [.lats, .biceps], 1.50, 0.95),
        e("shrug", "Barbell shrug", .weight, [.traps], [.forearms], 2.40, 1.50),
        e("back-extension", "Back extension", .reps, [.lowerBack], [.glutes, .hamstrings], 40, 40),

        e("ohp", "Overhead press", .weight, [.frontDelts], [.sideDelts, .triceps], 1.10, 0.70),
        e("db-press", "Dumbbell shoulder press", .perHand, [.frontDelts], [.sideDelts, .triceps], 0.50, 0.30),
        e("shoulder-machine", "Shoulder press machine", .weight, [.frontDelts], [.sideDelts, .triceps], 1.30, 0.80),
        e("lateral-raise", "Lateral raise", .perHand, [.sideDelts], [], 0.24, 0.15),
        e("rear-fly", "Rear delt fly", .perHand, [.rearDelts], [.midBack], 0.24, 0.15),
        e("face-pull", "Face pull", .weight, [.rearDelts], [.traps, .midBack], 0.75, 0.50),

        e("barbell-curl", "Barbell curl", .weight, [.biceps], [.forearms], 0.85, 0.50),
        e("db-curl", "Dumbbell curl", .perHand, [.biceps], [.forearms], 0.37, 0.22),
        e("hammer-curl", "Hammer curl", .perHand, [.biceps, .forearms], [], 0.42, 0.25),
        e("preacher-curl", "Preacher curl", .weight, [.biceps], [], 0.75, 0.44),
        e("cable-curl", "Cable curl", .weight, [.biceps], [], 0.85, 0.50),
        e("pushdown", "Triceps pushdown", .weight, [.triceps], [], 0.85, 0.52),
        e("skull-crusher", "Skull crusher", .weight, [.triceps], [], 0.75, 0.44),
        e("close-bench", "Close-grip bench press", .weight, [.triceps], [.chest], 1.50, 0.95),
        e("overhead-ext", "Overhead triceps extension", .weight, [.triceps], [], 0.70, 0.43),
        e("wrist-curl", "Wrist curl", .weight, [.forearms], [], 0.70, 0.45),

        e("cable-crunch", "Cable crunch", .weight, [.abs], [], 1.20, 0.85),
        e("leg-raise", "Hanging leg raise", .reps, [.abs], [.obliques], 25, 20),
        e("ab-wheel", "Ab wheel", .reps, [.abs], [.obliques], 25, 18),
        e("sit-up", "Sit-up", .reps, [.abs], [], 60, 50),
        e("russian-twist", "Russian twist", .reps, [.obliques], [.abs], 60, 50),
        e("woodchop", "Cable woodchop", .weight, [.obliques], [.abs], 0.50, 0.34),
    ]

    private static let builtIn = Dictionary(uniqueKeysWithValues: all.map { ($0.id, $0) })

    static func lookup(custom: [Exercise]) -> [String: Exercise] {
        custom.isEmpty ? builtIn : builtIn.merging(custom.map { ($0.id, $0) }) { a, _ in a }
    }

    struct Template: Identifiable {
        var id: String { name }
        var name: String
        var icon: String
        var exercises: [String]
    }
    static let templates: [Template] = [
        Template(name: "Push", icon: "arrow.up.right", exercises: ["bench", "ohp", "incline-db", "lateral-raise", "pushdown"]),
        Template(name: "Pull", icon: "arrow.down.left", exercises: ["row", "pulldown", "face-pull", "barbell-curl", "hammer-curl"]),
        Template(name: "Legs", icon: "figure.strengthtraining.functional", exercises: ["squat", "rdl", "leg-press", "lying-curl", "calf-raise"]),
        Template(name: "Upper", icon: "figure.arms.open", exercises: ["bench", "row", "db-press", "pulldown", "db-curl", "pushdown"]),
        Template(name: "Full body", icon: "figure.stand", exercises: ["squat", "bench", "row", "ohp", "leg-raise"]),
        Template(name: "Core", icon: "circle.hexagongrid.fill", exercises: ["cable-crunch", "leg-raise", "russian-twist"]),
    ]
}

struct QuickFood: Identifiable {
    var id: String { name }
    var name: String
    var portion: String
    var kcal, protein, carbs, fat: Double
}

/// Common foods with typical values for one portion, so logging works with no internet and no key.
enum FoodLibrary {
    private static let raw: [(String, String, Double, Double, Double, Double)] = [
        ("Chicken breast, cooked", "150 g", 248, 46, 0, 5), ("Chicken thigh, cooked", "150 g", 314, 37, 0, 17),
        ("Beef mince 10% fat, cooked", "150 g", 326, 39, 0, 18), ("Steak, sirloin", "200 g", 406, 58, 0, 18),
        ("Salmon, cooked", "150 g", 309, 33, 0, 18), ("Tuna in water", "1 tin, 110 g", 128, 28, 0, 1),
        ("Prawns", "100 g", 99, 24, 0, 0.3), ("Bacon", "2 rashers", 120, 9, 0, 9),
        ("Egg, large", "1 egg", 72, 6.3, 0.4, 4.8), ("Egg whites", "100 g", 52, 11, 0.7, 0.2),
        ("Greek yogurt, 0%", "200 g", 118, 20, 7, 0.8), ("Cottage cheese", "150 g", 147, 17, 5, 6),
        ("Whey protein", "1 scoop, 30 g", 120, 24, 3, 1.5), ("Protein bar", "1 bar, 60 g", 210, 20, 21, 7),
        ("Milk, semi-skimmed", "250 ml", 125, 9, 12, 4.5), ("Cheddar cheese", "30 g", 121, 7.5, 0.4, 10),
        ("White rice, cooked", "200 g", 260, 5, 56, 0.6), ("Brown rice, cooked", "200 g", 246, 5, 51, 2),
        ("Pasta, cooked", "200 g", 316, 12, 62, 1.8), ("Oats, dry", "50 g", 190, 7, 33, 3.5),
        ("Potatoes, boiled", "250 g", 218, 5, 50, 0.3), ("Sweet potato, baked", "200 g", 180, 4, 41, 0.3),
        ("Bread, wholemeal", "1 slice", 82, 4, 14, 1.1), ("Bread, white", "1 slice", 79, 2.7, 15, 1),
        ("Bagel", "1 bagel", 245, 10, 48, 1.5), ("Tortilla wrap", "1 wrap", 190, 5, 32, 4.5),
        ("Banana", "1 medium", 105, 1.3, 27, 0.4), ("Apple", "1 medium", 95, 0.5, 25, 0.3),
        ("Orange", "1 medium", 62, 1.2, 15, 0.2), ("Blueberries", "100 g", 57, 0.7, 14, 0.3),
        ("Strawberries", "150 g", 48, 1, 12, 0.5), ("Avocado", "half", 160, 2, 9, 15),
        ("Broccoli", "100 g", 35, 2.4, 7, 0.4), ("Mixed salad", "1 bowl", 30, 2, 6, 0.3),
        ("Baked beans", "half tin, 200 g", 162, 10, 27, 0.8), ("Lentils, cooked", "200 g", 232, 18, 40, 0.8),
        ("Chickpeas", "120 g", 197, 11, 33, 3), ("Tofu, firm", "150 g", 216, 26, 4, 13),
        ("Peanut butter", "1 tbsp", 94, 3.6, 3.5, 8), ("Almonds", "30 g", 174, 6, 6.5, 15),
        ("Olive oil", "1 tbsp", 119, 0, 0, 13.5), ("Butter", "10 g", 72, 0.1, 0, 8),
        ("Burger, cheeseburger", "1 burger", 303, 15, 30, 14), ("Fries", "medium", 337, 4, 42, 17),
        ("Pizza, pepperoni", "1 slice", 298, 13, 34, 12), ("Fried chicken", "1 piece", 320, 22, 11, 21),
        ("Burrito, chicken", "1 burrito", 750, 42, 85, 25), ("Kebab, doner", "1 wrap", 700, 38, 60, 34),
        ("Sushi", "8 pieces", 340, 14, 62, 4), ("Ramen", "1 bowl", 550, 25, 66, 20),
        ("Crisps", "25 g bag", 130, 1.6, 13, 8), ("Chocolate bar", "45 g", 240, 3.4, 26, 13),
        ("Ice cream", "2 scoops", 274, 4.6, 31, 14), ("Coke", "330 ml can", 139, 0, 35, 0),
        ("Energy drink, sugar free", "500 ml can", 15, 0, 3, 0), ("Orange juice", "250 ml", 112, 1.7, 26, 0.5),
        ("Latte", "350 ml", 150, 10, 15, 6), ("Beer", "568 ml pint", 215, 2, 17, 0),
    ]
    static let all: [QuickFood] = raw.map { QuickFood(name: $0.0, portion: $0.1, kcal: $0.2, protein: $0.3, carbs: $0.4, fat: $0.5) }
}
