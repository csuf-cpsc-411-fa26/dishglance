# Dishglance

See the dish before you order. Dishglance turns a plain-text restaurant menu into a visual menu with calorie estimates, and (soon) logs what you eat to Apple Health in one tap.

CPSC 411 (Mobile Device Application Programming for iOS), CSUF, Fall 2026.

## Team

- Armin Nikpour (solo)

## Features

### Working now (Checkpoint 2)

- **Restaurant search** with Apple Maps (MapKit)
- **Menu import**: paste a menu (or use the sample menu) and Gemini turns it into structured dishes: section, description, price, calorie range, protein, carbs, fat, ingredients and allergens
- **Visual menu** grid with a section filter and an animated transition
- **Dish detail** with the calorie estimate, macros, allergens, ingredients and a **USDA FoodData Central** comparison
- **Saved menus** that stay on the device after relaunch (SwiftData)
- **Settings** for a daily calorie goal and macro display (UserDefaults via `@AppStorage`)
- **API Console** (Settings › Developer) showing each request's method, endpoint, status, timing and JSON response, with keys masked

### Planned

- AI-generated dish images, using diner photos taken in the app as reference images
- Camera menu scanning (VisionKit) and website menu import
- "I'm having this" one-tap meal logging to Apple Health (HealthKit)
- Today view with daily totals and a weekly calorie chart (Swift Charts)

## APIs

| API | Method | Purpose |
|---|---|---|
| [Google Gemini API](https://ai.google.dev/gemini-api/docs) `models/{model}:generateContent` | POST | Converts raw menu text into structured JSON using a response schema |
| [USDA FoodData Central](https://fdc.nal.usda.gov/api-guide) `/fdc/v1/foods/search` | GET | Verified nutrition data used to compare against the AI estimates |

Apple Maps search (MapKit) is an Apple framework, not an external web API, so it needs no key.

## Persistence

- **SwiftData**: `SavedMenu` stores every menu the user builds (restaurant, date, dishes as JSON)
- **UserDefaults** (`@AppStorage`): daily calorie goal and the macro display preference

## Architecture

SwiftUI with an MVVM-style structure:

```
Dishglance/
├── DishglanceApp.swift      App entry, SwiftData container
├── ContentView.swift        TabView: Discover, Today, Settings
├── Config/                  Non-secret settings (model name, base URLs)
├── Models/                  MenuItem, Restaurant, SavedMenu (SwiftData), API types
├── Services/                APIClient, GeminiService, USDAService, RestaurantSearchService, APILog
├── ViewModels/              @Observable view models
├── Views/                   Discover, Menu, Today, Settings screens
└── Support/                 Sample menu, JSON formatting
```

No third-party packages. Everything uses Apple frameworks and `URLSession`.

## Setup

1. Clone the repo and open `Dishglance.xcodeproj` in Xcode 26 or later.
2. Copy `Secrets.example.swift.txt` to `Dishglance/Secrets.swift`.
3. Paste a Gemini API key from [Google AI Studio](https://aistudio.google.com/apikey). For USDA, `DEMO_KEY` works for testing; a free personal key is available at [api.data.gov](https://fdc.nal.usda.gov/api-key-signup).
4. Choose an iPhone simulator and press **Command + R**.

`Dishglance/Secrets.swift` is in `.gitignore`, so keys never reach GitHub.

## Screenshots

_Coming with Checkpoint 2 screenshots._

## Known limitations

- Calorie and macro values are AI estimates, shown as ranges, and are not medical advice.
- Dish images are placeholders until AI image generation is added.
- Menu import currently uses pasted text; camera scanning and website import are planned.
- `DEMO_KEY` for USDA is limited to 30 requests per hour.
