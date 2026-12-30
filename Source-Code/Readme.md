# PantryMate

PantryMate is a local-first Flutter Android app for managing household pantry items,
meal plans, and grocery shopping lists. It uses Material 3 with a calm green, cream,
orange, and white palette, and stores your entries on this device with
`shared_preferences`. Your lists start empty; the app does not preload sample data.

## Features

- **Brand logo & launcher icon** — original PantryMate basket and pantry food icon (`assets/branding/pantrymate_logo.png`), Android mipmap/adaptive launcher icons, and a reusable vector `PantryMateLogo` widget.
- **Splash screen** — animated launch screen with logo, wordmark, progress indicator, and smooth fade transitions.
- **Onboarding** — three-page intro (*Manage your pantry*, *Plan your meals*, *Shop smarter*) with **Skip** and **Get Started**.
- **Navigation** — floating rounded bottom navigation bar with **Home**, **Pantry**, **Meal Planner**, **Shopping List**, and **Settings**.
- **Home dashboard** — colorful stat cards (*Total Items*, *Available Items*, *Low Stock Items*, *Shopping List Items*), quick shortcuts (*Add Items*, *View Shopping List*), *Recent Pantry Items*, and *Upcoming Meals*.
- **Pantry & inventory tracking** — add and edit pantry items (name, category, quantity, measurement unit, expiry date), increase/decrease quantities with inline steppers, filter by *Low stock* / *Unavailable* / *Expiring*, and bulk-remove unavailable items.
- **Low-stock & expiry alerts** — automatic alert banners and SnackBar replenishment notifications (with one-tap *Add to list*) plus expired and expiring-soon warnings across Home and Pantry.
- **Meal Planner** — weekly day selector with **Breakfast**, **Lunch**, **Dinner**, and **Snack** slots, meal scheduling/editing, and optional linking to saved recipes.
- **Recipe Management** — save recipes with dynamic ingredients, quantities, measurement units, prep time, servings, and step-by-step instructions; push missing ingredients directly to the Shopping List.
- **Ingredient Checking** — automatically compares recipe ingredients and quantities against available pantry inventory, flagging *In pantry*, *Need X more*, and *Missing* items.
- **Automatic Shopping List** — one-tap **Auto-generate** builds a deduplicated shopping list from missing/insufficient planned-meal ingredients and low-stock/out-of-stock pantry items, tagged by source (*Meal plan* / *Low stock*).
- **Shopping List Management** — add, edit, delete, filter (*All* / *To buy* / *Purchased*), mark items as purchased, and clear purchased entries.
- **Duplicate Purchase Prevention** — checks available pantry inventory and active Shopping List items before saving (with live inline warnings, confirmation dialogs, and *In pantry* badges).
- **SQLite Storage** — persists pantry items, quantities, expiry dates, recipes, recipe ingredients, meal plans, and shopping lists locally using `sqflite` (`pantrymate.db`), with automatic one-time migration from legacy `shared_preferences` JSON storage and zero demo data.
- **Search & Filter** — searchable Pantry (by name, category, or unit) with a filter sheet and quick pills for **grocery category**, **availability**, **expiry date**, and **stock level**.
- **Settings & Preferences** — preferred default measurement unit, notification preference toggles (*Low stock alerts*, *Expiry date alerts*) and thresholds, portable JSON **backup export & restore** (clipboard), and local SQLite data management.

- **Backup & Restore** — export and restore portable JSON backups of pantry inventory, recipes, meal plans, shopping lists, and preferences, with live backup preview, **Replace all** or **Merge by ID** restore modes, and a persisted last-backup timestamp.

## Project structure

```text
lib/
├── core/
│   ├── constants/   # App constants, units, and formatting/icon helpers
│   └── theme/       # Material 3 green, cream, and orange palette, shadows, typography
├── data/
│   ├── models/      # PantryEntry, MealPlanEntry, PantryMateData
│   └── repositories/# Local-first repository with validation and no demo seeding
├── features/
│   ├── groceries/   # Shopping List tab
│   ├── home/        # Dashboard overview with stats, shortcuts, and previews
│   ├── meals/       # Meal Planner tab and bottom sheet
│   ├── onboarding/  # Three-page onboarding carousel
│   ├── pantry/      # Pantry inventory tab
│   ├── settings/    # Settings tab (low-stock threshold, replay intro, reset)
│   ├── shared/      # Reusable logo, rounded cards, empty states, entry list & form
│   ├── shell/       # Launch gate, floating nav bar, and main shell
│   └── splash/      # Animated splash screen
├── services/        # SQLite database, ingredient/duplicate checker, preferences service
├── state/           # ChangeNotifier controller managing app state & metrics
└── main.dart        # App entry point
```

## Run locally

If the Android runner files have not been generated yet, initialize them inside `Source-Code/`:

```powershell
flutter create --platforms=android .
```

Then fetch dependencies and run:

```powershell
flutter pub get
flutter run
```

Run the app checks with:

```powershell
flutter analyze
flutter test
```

## Build release APK

```powershell
flutter build apk --release
Copy-Item .\build\app\outputs\flutter-apk\app-release.apk ..\apk\pantrymate-1.0.0.apk
```

All pantry, recipe, meal plan, and shopping list data remain on the device in SQLite.
