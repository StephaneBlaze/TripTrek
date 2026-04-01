# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Commands

```bash
# Run the app
C:/Users/Blazko/flutter/flutter/bin/flutter.bat run

# Build
C:/Users/Blazko/flutter/flutter/bin/flutter.bat build apk
C:/Users/Blazko/flutter/flutter/bin/flutter.bat build ios

# Analyze (lint)
C:/Users/Blazko/flutter/flutter/bin/flutter.bat analyze

# Run tests
C:/Users/Blazko/flutter/flutter/bin/flutter.bat test

# Run a single test file
C:/Users/Blazko/flutter/flutter/bin/flutter.bat test test/widget_test.dart

# Get dependencies
C:/Users/Blazko/flutter/flutter/bin/flutter.bat pub get
```

## Architecture

**Feature-first Clean Architecture.** Each feature lives under `lib/features/<feature>/` with three layers:
- `data/models/` — plain Dart classes with `fromMap`/`toMap` for sqflite
- `data/repositories/` — raw sqflite queries, all DB access here
- `presentation/providers/` — Riverpod `StateNotifierProvider` (or `FutureProvider`) wrapping repositories
- `presentation/screens/` — `ConsumerWidget` / `ConsumerStatefulWidget` screens
- `presentation/widgets/` — reusable widgets scoped to the feature

Cross-feature shared code lives in `lib/core/`: database singleton, theme, router, extensions, reusable widgets.

## Key Patterns

**Database:** Single `DatabaseHelper.instance` singleton (`lib/core/database/database_helper.dart`). All 11 tables are created in `_onCreate`. Schema version is `1` — there is no migration logic yet. All child tables use `ON DELETE CASCADE`. The DB file is `triptrek.db`.

**State management:** All providers follow the same pattern — `StateNotifierProvider.family<Notifier, AsyncValue<List<T>>, String>` keyed by `trekId`. Every notifier exposes `load()`, `create()`, `update()`, `delete()`. Call `ref.invalidate(provider)` to force a refresh from another provider.

**Cross-feature reactivity:** `EntriesNotifier` holds a `Ref _ref` and calls `_ref.invalidate(trekByIdProvider(trekId))` + `_ref.invalidate(treksProvider)` after every mutation so trek stats (computed from entries) update in real time across all screens.

**Stats are not stored:** `totalDistance`, `totalCost`, `dPlusCumul`, `dMinusCumul`, `entryCount` on `TrekModel` are mutable fields populated at query time by the repository via a `SUM()/COUNT()` aggregate query — not columns in the `treks` table.

**New entry ID before save:** `EntryFormScreen` pre-generates its ID with `Uuid().v4()` stored in `_preGeneratedId` so that photos added before submission already carry the correct `entryId`.

**GPX maps in lists:** `GpxMapWidget` is always rendered with `interactive: true`. When embedded inside a scrollable list (e.g. `EntryCard`), wrap it in `AbsorbPointer` so tiles load normally but scroll gestures are not stolen. Do **not** use `InteractiveFlag.none` — it prevents tiles from loading entirely.

**Pack optimization flow:**
- `PackItemModel` has `isUsed`, `isUseful`, `keepForNext`, `optimizationNotes` fields.
- Items with `keep_for_next = 1` are the "optimized" set.
- When creating a new trek, `TrekFormScreen._submit()` queries `PackRepository.getLastCompletedTrekIdWithOptimizedItems()` and offers to copy them via `copyOptimizedPack(sourceTrekId, newTrekId)`.
- When marking a trek complete, `TrekDetailScreen._handleMenu` shows a dialog that navigates to `_tabIndex = 1` (the Sac tab) for optimization.

**Navigation:** GoRouter flat routes (no nested `ShellRoute`). The trek detail's bottom nav (`TrekDetailScreen`) uses `IndexedStack` with 5 tabs: Journées (0), Sac (1), Achats (2), Nourriture (3), Recettes (4). Sub-screens inside a tab use `context.push()`.

## Features Summary

| Feature | Trek-scoped | Global |
|---|---|---|
| Treks | — | ✓ (home screen) |
| Entries (journées) | ✓ | — |
| Gear library | — | ✓ (`/gear`) |
| Pack | ✓ | weight shown on home via `gearLibraryWeightProvider` |
| Shopping | ✓ | — |
| Food inventory | ✓ | — |
| Recipes + gas | ✓ | — |

**Gas cartridges:** Keyed by `trekId`. Only one cartridge is `is_active = 1` at a time. `GasCartridgeType` enum defines ml100/ml230/ml450 with their total minutes. `consumeGas()` in `RecipeRepository` uses `MIN(total_minutes, used_minutes + ?)` to clamp at capacity. After cooking, `recipesProvider.cook()` calls `_ref.invalidate(gasCartridgesProvider(trekId))`.

## Code Conventions

- Use `.withValues(alpha: x)` — **not** `.withOpacity(x)` (deprecated in Flutter 3.27+).
- All cross-feature imports use absolute package paths: `package:triptrek/features/...` — never relative `../../`.
- `CardThemeData` (not `CardTheme`) for `ThemeData` in `app_theme.dart`.
- Extensions for display formatting are in `lib/core/utils/extensions.dart`: `toKm()`, `toKg()`, `toEuro()`, `toMeter()`, `toGrams()`, `toMinutes()`, `toDisplayDate()`.
