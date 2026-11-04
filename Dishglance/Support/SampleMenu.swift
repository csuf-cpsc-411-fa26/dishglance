//
//  SampleMenu.swift
//  Dishglance
//
//  A made-up menu used for demos and testing when a restaurant has no menu
//  text handy. Formatted like a real printed menu on purpose.
//

import Foundation

enum SampleMenu {
    static let restaurantName = "Harbor & Vine Kitchen"

    static let text = """
    HARBOR & VINE KITCHEN
    Open daily 11am to 10pm

    STARTERS
    Crispy Brussels Sprouts  $12
    flash-fried, honey chili glaze, toasted sesame
    Burrata & Heirloom Tomato  $16
    basil oil, sea salt, grilled sourdough
    Ahi Tuna Crispy Rice  $18
    spicy tuna, avocado, jalapeño, eel sauce

    MAINS
    Harbor Burger  $19
    8 oz chuck patty, aged cheddar, caramelized onion, brioche bun, fries
    Pan-Seared Salmon  $28
    lemon beurre blanc, jasmine rice, charred broccolini
    Wild Mushroom Pappardelle  $24
    fresh pasta, parmesan cream, truffle oil
    Chicken Shawarma Bowl  $21
    saffron rice, hummus, cucumber tomato salad, garlic sauce

    DESSERT
    Warm Chocolate Lava Cake  $11
    vanilla bean ice cream
    Basque Cheesecake  $10
    burnt top, seasonal berries

    DRINKS
    Fresh Mint Lemonade  $6
    Iced Oat Milk Latte  $7
    """

    /// Offline sample so screens and previews work without an API key.
    static let previewItems: [MenuItem] = [
        MenuItem(name: "Crispy Brussels Sprouts", itemDescription: "Flash-fried sprouts in a sweet and spicy honey chili glaze.",
                 section: "Starters", price: "$12", calorieLow: 380, calorieHigh: 480,
                 proteinGrams: 9, carbsGrams: 42, fatGrams: 20,
                 ingredients: ["Brussels sprouts", "Honey", "Chili", "Sesame"], allergenNames: ["sesame"]),
        MenuItem(name: "Harbor Burger", itemDescription: "A thick cheddar burger with sweet caramelized onions and fries.",
                 section: "Mains", price: "$19", calorieLow: 1100, calorieHigh: 1400,
                 proteinGrams: 48, carbsGrams: 95, fatGrams: 68,
                 ingredients: ["Beef", "Cheddar", "Onion", "Brioche", "Fries"], allergenNames: ["gluten", "dairy", "egg"]),
        MenuItem(name: "Pan-Seared Salmon", itemDescription: "Crisp-skinned salmon with lemon butter sauce and rice.",
                 section: "Mains", price: "$28", calorieLow: 720, calorieHigh: 900,
                 proteinGrams: 42, carbsGrams: 55, fatGrams: 38,
                 ingredients: ["Salmon", "Butter", "Lemon", "Rice", "Broccolini"], allergenNames: ["fish", "dairy"]),
        MenuItem(name: "Fresh Mint Lemonade", itemDescription: "House lemonade shaken with fresh mint.",
                 section: "Drinks", price: "$6", calorieLow: 140, calorieHigh: 190,
                 proteinGrams: 0, carbsGrams: 40, fatGrams: 0,
                 ingredients: ["Lemon", "Mint", "Cane sugar"], allergenNames: [])
    ]
}
