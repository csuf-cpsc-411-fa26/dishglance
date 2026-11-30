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
4. **Fallback for printed menus.** Take a photo (or pick one), Vision reads the text on device, the app pairs each dish with the price printed beside it (menu boards are multi-column, and the price column often sits half a row off the names, so the top price is matched to the top dish rather than the geometrically closest one), Gemini structures the result, and the same photo pipeline runs.

## Features

- **Discover**: restaurant search, recent menus with thumbnails, and a camera button for printed menus
- **Menu screen**: a header with the restaurant's logo, address and Directions, Call and Website buttons (like a place in Maps), live three-step progress (finding the menu, reading the dishes, finding photos), then a two-column photo grid with section chips, each card showing the price and an approximate calorie count; pull to refresh re-reads the website; a clear fallback when nothing is found online
- **Dish detail**: large photo with its source ("Photo from the restaurant", "Photo from the web", "AI generated image"), price, section, description, ingredients and allergens when the menu lists them, a calorie estimate for one serving, and an optional USDA lookup to check it against verified data
- **Share a dish**: the share button on the dish screen sends the photo with the dish name, restaurant, price and calories
- **Feedback you can feel**: a light haptic when a section chip is picked, when a menu finishes building, when the last photo lands, when a scan is read, and a distinct one when something fails
- **AI images are always marked**: any picture the Gemini image model generated carries a sparkles badge in its top right corner, in the grid, in Favorites and on the dish screen, so a rendering is never mistaken for a photo of the real dish
- **Favorites**: heart any dish; favorites are grouped by restaurant and persist on the device
- **Scan a menu**: camera or photo library, one photo per board (several boards add up), Vision OCR with dish and price kept on one line, Gemini structuring, editable text before building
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

### Field test: a restaurant with no website

George's Hamburgers in Fullerton is unclaimed on Yelp and has no website, so there is nothing online to read. Three diner photos of its menu boards (uploaded to Yelp in May 2026) stood in for the camera. The app went through the real fallback path: Apple Maps returned no website, the screen offered the scan, Vision read the three boards on device in under a second each, Gemini turned the text into 65 dishes in 12 sections, and the photo pipeline found a web photo for all 65.

| | |
|---|---|
| ![No website](screenshots/27-georges-no-website.png) | ![Scanned text](screenshots/28-georges-scan-ocr.png) |
| Apple Maps has no website, so the app offers the scan | Vision's text, with each dish paired to its price |
| ![Scanned menu](screenshots/30-georges-grid.png) | ![Scanned dish](screenshots/31-georges-dish.png) |
| 65 dishes with photos from three board photos | A scanned dish, its web photo and the price off the board |

### Calories on every dish

Gemini estimates a calorie range for one serving of each dish from its ingredients and portion, for menus read online and for scanned ones. The card shows the middle of the range, the dish screen shows the range, and the USDA lookup is there to check it.

| | |
|---|---|
| ![Calories on cards](screenshots/32-dtf-calories.png) | ![Calories on a dish](screenshots/33-dtf-dish-calories.png) |
| Price and approximate calories on every card | The estimate and the USDA check on the dish screen |
| ![Restaurant header](screenshots/34-restaurant-header.png) | |
| Logo, address, Directions, Call and Website above the menu | |

Checked against the boards by hand:

| Board photo | Prices on the board | Prices the app got right |
|---|---|---|
| Breakfast board, shot straight on | 23 | 23 (one omelet was dropped from the list) |
| Burger board, shot at an angle | 21 | 18 |
| Letter-tile board, shot at an angle | 17 | 13 |

The first run paired only about two thirds of the prices, because Vision returns fragments sorted by height and the boards are multi-column. The fix is `MenuLineBuilder`: it keeps the price fragments in their columns, and for each column pairs prices with the dish to their left in the direction (prices half a row above or half a row below the names) that leaves the fewest fragments unpaired. The remaining misses are all on the angled photos, where Vision misread letter tiles ("TAOUTOS2FOR", "PRIED BUPRITO") or ran two prices together.

## How this meets the CPSC 411 requirements

| Requirement | Where it is in Dishglance |
|---|---|
| At least 5 SwiftUI views with navigation | 8 screens: Discover, Menu (progress, grid and fallback), Dish detail, Scan a menu, Favorites, Settings, API Console, request detail. TabView plus NavigationStack with typed values (`MenuSource`, `DishContext`), a sheet (menu sources), a full-screen cover (camera). Every screen shows user-driven or API-driven content. |
| At least 5 Swift data types | `Array` (dishes, candidate pages), `Dictionary` (dishes grouped by section), `Set` (allergens, seen URLs), `struct` (`MenuItem`, `MenuResult`, `Restaurant`), `class` (`SavedMenu`, `FavoriteDish`, `APILog`, view models), `enum` (`MenuOrigin`, `DiscoveryStep`, `LoadState`, `APIError`, `DishImageSource`), `Optional` (price, photo, website), tuple (`DishImageResolver.resolve` returns the item and a quota flag). |
| At least 1 web API with loading, success and error states | Four: Gemini, Serper, USDA, plus Apple Maps. `APIClient` times and logs every call; the menu screen shows step-by-step progress, a clear "No menu found online" fallback, and error text with a retry. Keys live in the gitignored `Secrets.swift`. |
| At least 5 SwiftUI elements with real input | `List`, `Form`, `TextField`, `TextEditor`, `Toggle`, `Button`, `Menu`, `ScrollView`, `LazyVGrid`, `Image`, `AsyncImage`, `ProgressView`, `Alert`, `PhotosPicker`, `.searchable`. Search, scan, paste, section chips and the heart all change app data or navigation. |
| Persistent user data | SwiftData `SavedMenu` and `FavoriteDish`, `@AppStorage` preferences, and a photo cache on disk. Created and changed from the interface (build, heart, swipe to delete, toggles). |
| Meaningful animation, Light and Dark Mode | Photos fade in as the pipeline finds them, progress steps animate to checkmarks, the heart bounces, section filtering animates the grid. Only system colors and materials are used, so both appearance modes work. |
| App icon | A generated 1024 px icon in `Assets.xcassets` (fork and knife with the sparkles mark). |
| Version control and README | Regular commits since Checkpoint 2, this README with setup, APIs, storage, screenshots and limitations. |
| Extra credit: LLM integration | Gemini is in the core workflow: it reads menu pages and structures scanned menus. |

## Known limitations

- Menus that live only inside JavaScript ordering widgets or PDFs may come back partial; the scan fallback covers those.
- Opening hours are not shown: MapKit does not expose them, and scraping them from a website is unreliable.
- Scanning works best straight on. Angled photos of letter-tile boards lose some prices, and a dish name Vision mangles comes through mangled; the text is editable before the menu is built.
- Web photos are the closest match the search finds, not always the restaurant's own plating. The source label on each dish says which it is.
- Google's own Custom Search API is closed to new customers, which is why Serper stands in for it.
- AI image generation is off until the Google AI project has billing.
