<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/logo-dark.png">
    <img src="docs/logo.png" width="110" alt="Cook King logo">
  </picture>
</p>

<h1 align="center">Cook King</h1>

<p align="center">
  A Malaysian-flavoured recipe app for iPhone: find a dish, plan the week, shop once and cook hands-free.
</p>

<p align="center">
  <img src="https://img.shields.io/badge/iOS-17.6%2B-orange" alt="iOS 17.6+">
  <img src="https://img.shields.io/badge/SwiftUI-Observation-orange" alt="SwiftUI">
  <img src="https://img.shields.io/badge/Xcode-16%2B-blue" alt="Xcode 16+">
  <img src="https://img.shields.io/badge/data-on%20device-green" alt="Data stays on device">
  <img src="https://img.shields.io/badge/license-MIT-lightgrey" alt="MIT License">
</p>

---

## A quick tour

<table>
  <tr>
    <td align="center" width="25%">
      <img src="docs/screen-home.png" width="200" alt="Home screen"><br>
      <b>What to cook now</b><br>
      <sub>A greeting for the time of day, featured dishes and ideas for the next meal.</sub>
    </td>
    <td align="center" width="25%">
      <img src="docs/screen-recipe.png" width="200" alt="Recipe page"><br>
      <b>Cook hands-free</b><br>
      <sub>Pick 1–5 people, tick off ingredients, then cook by voice with step timers.</sub>
    </td>
    <td align="center" width="25%">
      <img src="docs/screen-planner.png" width="200" alt="Meal Planner"><br>
      <b>Plan the week</b><br>
      <sub>Breakfast, lunch and dinner for each day, with reminders and a shopping list.</sub>
    </td>
    <td align="center" width="25%">
      <img src="docs/screen-search.png" width="200" alt="Search"><br>
      <b>Find anything</b><br>
      <sub>Search by dish, cuisine or ingredient, or browse quick ideas.</sub>
    </td>
  </tr>
</table>

## Features

**Recipes**
- 19 home-style recipes, from Penang Laksa and Nasi Kerabu to Chili Crab and Spaghetti Bolognese
- Ingredient amounts for 1 to 5 people, with a checklist to tick off while you gather them
- Hundreds more dishes from around the world through [TheMealDB](https://www.themealdb.com)

**Cook Mode**
- One step at a time, in large text
- **Hands-free:** the app reads each step aloud, and you say "next", "back", "repeat" or "start timer"
- Timers pulled straight from the steps ("simmer for 20 minutes"), with an alert when they finish
- A short rating once the meal is done

**Meal Planner**
- A week you can swipe through, with dots on days that have meals planned
- Breakfast, lunch and dinner slots, plus a daily dish idea for empty ones
- **Cooking reminders:** a notification when it's time to start, based on each dish's cooking time
- **Shopping list:** the week's ingredients on one list, grouped by item or by dish, with ticks and sharing

**Search**
- Matches names, other names, cuisines and ingredients, with the typed words highlighted
- Filters for cuisine, meal and cooking time, and sorting by best match, quickest or A–Z
- Recent searches, word suggestions and quick-idea shortcuts

**Favorites and profile**
- A photo grid of saved dishes, with sorting, cuisine filters, a Surprise Me pick and undo
- Profile photo, cooking skill, spice level and the number of people you usually cook for
- **Diet settings** (Vegetarian, No Seafood, No Beef) that hide dishes that don't fit
- Automatic, Light or Dark appearance

## Getting started

**You'll need** a Mac with Xcode 16 or later. The app runs on iPhones with iOS 17.6 or later.

```bash
git clone https://github.com/sunquickpapi/CookKing.git
cd CookKing
open CookKingApp.xcodeproj
```

Choose an iPhone simulator or your own iPhone, then press **⌘R**.

To run it on your own iPhone, choose your Apple ID team under **Signing & Capabilities** first. You can do this without a cable: connect the phone once by cable, then tick **Connect via network** in **Window → Devices and Simulators**.

## How it's built

| Part | What it does |
| --- | --- |
| **SwiftUI and Observation** | Every screen. `@Observable` models are shared through the environment. |
| **`NavigationStack` per tab** | Each tab keeps its own history, and `AppRouter` opens pages from anywhere. |
| **`Resources/recipes.json`** | Every built-in recipe: servings, ingredients, steps, cuisines and meal times. |
| **TheMealDB API** | World dishes. Opened dishes are saved on the phone so they load offline. |
| **AVSpeechSynthesizer and Speech** | Reading steps aloud and listening for voice commands in Cook Mode. |
| **UserNotifications** | Cooking timers and meal reminders. |
| **UserDefaults** | Favorites, plans, ticks, settings and profile. Nothing leaves the phone. |

```
CookKingApp/
├── App/          App entry, tabs and navigation (AppRouter, RootView)
├── Models/       Recipes, saved data, search, meal planning, timers, voice
├── Screens/      Home, Planner, Favorites, Profile, Search, Recipe, Cook Mode…
├── Components/   Shared pieces: headers, cards, logo animation, styles
└── Resources/    recipes.json
```

## Notes

- **TheMealDB key:** the app uses TheMealDB's free test key (`1`), which is meant for development and learning. A store release needs a [supporter key](https://www.themealdb.com/api.php), set in `Models/AppInfo.swift`.
- **Diet tags** come from each recipe's ingredient list. A recipe without one is hidden whenever a diet is on, since it can't be checked.
- **Privacy:** there's no account and no server. Profile, photo and plans are kept only on the phone.

## Credits

Cook King started at **STDCx**, a three-week native iOS programme, in December 2024. It was rebuilt in December 2026.

Made by **Muhammad Naufal bin Mohd Nizam** ([fvlnzm.my](https://fvlnzm.my)).

World recipes and photos come from [TheMealDB](https://www.themealdb.com). Built-in recipe photos belong to their owners.

## License

Cook King's code is released under the [MIT License](LICENSE). You're free to use, change and share it, as long as the copyright notice stays. Recipe photos and TheMealDB content aren't covered by this license.
