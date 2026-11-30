# Dishglance

See the menu before you order. Pick a restaurant and Dishglance finds its current menu online and shows every dish with a photo. If the restaurant never published photos, the app finds them on the web or generates them. If the menu is not online at all, point the camera at the printed menu and get the same result.

CPSC 411 (Mobile Device Application Programming for iOS), CSUF, Fall 2026.

## Team

- Armin Nikpour (solo)

## Why

At a Persian restaurant in Irvine I wanted to see what I was ordering. Yelp had no menu with pictures. Five minutes of digging later I found the restaurant's online ordering page, which had a photo of every item. That menu existed, it was just hidden behind the wrong door. Dishglance does that digging for you, in about ten seconds, for the restaurant you are sitting in.

## How it works

1. **Find the restaurant.** Apple Maps search (MapKit) gives the name, address and website.
2. **Find the menu.** The app fetches the restaurant's homepage, harvests its menu and online-ordering links (for example `/menu/`, `/lunch-specials/`, Toast, ChowNow, order.online), and has Gemini read those pages with its `url_context` tool. Gemini returns the dishes as JSON: section, name, description, price and, when the page has one, the photo URL. When the first pass is thin it follows the menu links once more.
3. **Get a photo for every dish**, cheapest and most truthful source first:
   - the photo on the restaurant's own page,
   - a web image search (Serper, which returns Google Images results),
   - an AI-generated image (Gemini image model).
   Every photo is cached on disk, so a menu opens instantly and offline the second time.
4. **Fallback for printed menus.** Take a photo (or pick one), Vision reads the text on device, Gemini structures it, and the same photo pipeline runs.

## Features

- **Discover**: restaurant search, recent menus with thumbnails, and a camera button for printed menus
- **Menu screen**: live three-step progress (finding the menu, reading the dishes, finding photos), then a two-column photo grid with section chips; a clear fallback when nothing is found online
- **Dish detail**: large photo with its source ("Photo from the restaurant", "Photo from the web", "AI generated image"), price, section, description, ingredients and allergens when the menu lists them, and an optional USDA nutrition lookup
- **Favorites**: heart any dish; favorites are grouped by restaurant and persist on the device
- **Scan a menu**: camera or photo library, Vision OCR, Gemini structuring, editable text before building
- **Settings**: toggle web photos and AI images, clear the photo cache, and an API Console that logs every request with method, endpoint, status, timing and JSON (keys masked)

## APIs

| API | Method | Purpose |
|---|---|---|
| [Google Gemini API](https://ai.google.dev/gemini-api/docs) `models/gemini-3.5-flash-lite:generateContent` | POST | Reads menu pages with the `url_context` tool and returns dishes as JSON; structures scanned or pasted menu text with a response schema |
| [Google Gemini API](https://ai.google.dev/gemini-api/docs) `models/gemini-3.1-flash-lite-image:generateContent` | POST | Generates a dish image when no real photo can be found (needs billing enabled on the Google AI project) |
| [Serper](https://serper.dev) `/images` and `/search` | POST | Google Images results for dish photos, Google Search results for menu pages |
| [USDA FoodData Central](https://fdc.nal.usda.gov/api-guide) `/fdc/v1/foods/search` | GET | Verified nutrition data for similar foods, shown on request |

All four are public APIs that need a free key. Apple Maps (MapKit) and Vision are Apple frameworks and need none.

## User data

- **SwiftData** `SavedMenu`: every menu the app builds, with the restaurant, where the menu was read from, and the dishes (with their cached photo file names) stored as JSON. Opening a saved restaurant is instant and works offline.
- **SwiftData** `FavoriteDish`: dishes the user hearted, keyed by dish id so a heart can be toggled from anywhere.
- **UserDefaults** (`@AppStorage`): whether web photos and AI images are allowed.
- **Caches/DishImages**: downloaded and generated photos, resized to 1024 px and saved as JPEG by `ImageStore`.

## Architecture

SwiftUI with an MVVM structure. No third-party packages; everything is Apple frameworks and `URLSession`.

```
Dishglance/
├── DishglanceApp.swift        App entry, SwiftData container (SavedMenu, FavoriteDish)
├── ContentView.swift          TabView: Discover, Favorites, Settings
├── Config/                    AppConfig: model names, base URLs, limits
├── Models/                    MenuItem, MenuResult, Restaurant, SavedMenu, FavoriteDish,
│                              DiscoveryProgress, Gemini and USDA request/response types
├── Services/
│   ├── APIClient              Every network call, timed and logged with keys masked
│   ├── GeminiService          readPages (url_context), parseMenu (JSON schema), generateImage
│   ├── MenuDiscoveryService   Harvests menu links, reads pages, follows links once
│   ├── ImageSearchService     Serper web and image search
│   ├── DishImageResolver      Website photo, then web photo, then AI image, 4 at a time
│   ├── ImageStore             Disk and memory cache for dish photos
│   ├── MenuScanService        Vision text recognition for printed menus
│   ├── RestaurantSearchService  MapKit
│   └── USDAService            FoodData Central lookup
├── ViewModels/                @Observable: Discover, MenuScreen, MenuImport, NutritionCheck
└── Views/                     Discover, Menu, Favorites, Settings, Shared (photo, camera)
```

## Setup

1. Clone the repo and open `Dishglance.xcodeproj` in Xcode 27.
2. Copy `Secrets.example.swift.txt` to `Dishglance/Secrets.swift`.
3. Paste keys:
   - Gemini: [Google AI Studio](https://aistudio.google.com/apikey). The free tier covers menu reading; image generation needs billing on the project.
   - Serper: [serper.dev](https://serper.dev), 2,500 free queries. Leave empty to skip web photos.
   - USDA: [api.data.gov](https://fdc.nal.usda.gov/api-key-signup), free. `DEMO_KEY` works for a few requests.
4. Pick an iPhone simulator (iPhone 18 Pro is what I use) and press Command + R.

`Dishglance/Secrets.swift` is in `.gitignore`, so keys never reach GitHub. The camera needs a real device; on the simulator use "Choose a photo".

## Deployment

Dishglance runs from Xcode on a simulator or a signed iPhone. It is not on TestFlight or the App Store.

## Screenshots

| | |
|---|---|
| ![Discover](screenshots/12-discover.png) | ![Building the menu](screenshots/13-building-menu.png) |
| Discover: restaurant logos on recent menus, initials when there is no logo | Live progress while the menu is found |
| ![Photos filling in](screenshots/13-finding-photos.png) | ![Visual menu](screenshots/21-javiers-grid.png) |
| Photos filling in from web search | Javier's: 61 of 67 dishes with photos |
| ![Darya menu](screenshots/14-visual-menu.png) | ![Dish detail](screenshots/15-dish-detail.png) |
| Darya: photos from the restaurant's own site | A dish, its photo source, and the heart |
| ![Favorites](screenshots/16-favorites.png) | ![Scan a menu](screenshots/17-scan-menu.png) |
| Favorites (SwiftData) | Printed menu fallback |
| ![Din Tai Fung](screenshots/23-dintaifung-grid.png) | ![No menu fallback](screenshots/22-no-menu-fallback.png) |
| Din Tai Fung: 85 dishes, photos from dtf.com | When nothing is online, scan it instead |
| ![API Console](screenshots/18-api-console.png) | ![Serper image search](screenshots/19-api-serper.png) |
| Every request, logged | A dish photo search, 200 |
| ![Discover in Light Mode](screenshots/26-discover-light.png) | ![Discover in Dark Mode](screenshots/12-discover.png) |
| Light Mode | Dark Mode: system colors and materials only |

## How this meets the CPSC 411 requirements

| Requirement | Where it is in Dishglance |
|---|---|
| At least 5 SwiftUI views with navigation | 8 screens: Discover, Menu (progress, grid and fallback), Dish detail, Scan a menu, Favorites, Settings, API Console, request detail. TabView plus NavigationStack with typed values (`MenuSource`, `DishContext`), a sheet (menu sources), a full-screen cover (camera). Every screen shows user-driven or API-driven content. |
| At least 5 Swift data types | `Array` (dishes, candidate pages), `Dictionary` (dishes grouped by section), `Set` (allergens, seen URLs), `struct` (`MenuItem`, `MenuResult`, `Restaurant`), `class` (`SavedMenu`, `FavoriteDish`, `APILog`, view models), `enum` (`MenuOrigin`, `DiscoveryStep`, `LoadState`, `APIError`, `DishImageSource`), `Optional` (price, photo, website), tuple (`DishImageResolver.resolve` returns the item and a quota flag). |
| At least 1 web API with loading, success and error states | Four: Gemini, Serper, USDA, plus Apple Maps. `APIClient` times and logs every call; the menu screen shows step-by-step progress, a clear "No menu found online" fallback, and error text with a retry. Keys live in the gitignored `Secrets.swift`. |
| At least 5 SwiftUI elements with real input | `List`, `Form`, `TextField`, `TextEditor`, `Toggle`, `Button`, `Menu`, `ScrollView`, `LazyVGrid`, `Image`, `AsyncImage`, `ProgressView`, `Alert`, `PhotosPicker`, `.searchable`. Search, scan, paste, section chips and the heart all change app data or navigation. |
| Persistent user data | SwiftData `SavedMenu` and `FavoriteDish`, `@AppStorage` preferences, and a photo cache on disk. Created and changed from the interface (build, heart, swipe to delete, toggles). |
| Meaningful animation, Light and Dark Mode | Photos fade in as the pipeline finds them, progress steps animate to checkmarks, the heart bounces, section filtering animates the grid. Only system colors and materials are used, so both appearance modes work. |
| Version control and README | Regular commits since Checkpoint 2, this README with setup, APIs, storage, screenshots and limitations. |
| Extra credit: LLM integration | Gemini is in the core workflow: it reads menu pages and structures scanned menus. |

## Known limitations

- Menus that live only inside JavaScript ordering widgets or PDFs may come back partial; the scan fallback covers those.
- Web photos are the closest match the search finds, not always the restaurant's own plating. The source label on each dish says which it is.
- Google's own Custom Search API is closed to new customers, which is why Serper stands in for it.
- AI image generation is off until the Google AI project has billing.
