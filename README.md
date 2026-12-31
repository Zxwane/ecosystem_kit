# ecosystem_kit

The shared Flutter kit for my apps (Timeline, Hangry, Journal, and whatever comes next), so they look, move and sync the same way.

## What's inside

- **Theme:** `EcoTheme.build(brightness, accent)`, or `EcoTheme.mono(brightness, accent)` for the black and white look where a null accent is Default (white on black, black on white), and `EcoTokens.of(context)` (bg, ink, mute, line, panel, sheet, accent and its ink, now). Outfit font bundled.
- **Palette:** the eight shared colours (`EcoPalette`) plus contrast helpers (`EcoColorMath`).
- **Icons:** `EcoIcon('camp')`, line icons on a 24 grid.
- **Motion:** `EcoMotion.ease`, `EcoMotion.pop` and standard lengths.
- **Settings:** `EcoSettingsPage` lays out every app's Settings the same way: Look (`EcoLookBox` with `EcoColourPick` rows), the app's own groups, `EcoAccountGroup`, a Danger zone of `EcoDangerRow`s, then the version line.
- **Widgets:** `EcoButton`, `EcoChip`, `EcoIconButton`, `EcoTile`, `EcoCheck`, `EcoSegmented`, `EcoSection`, `EcoGroup`, `EcoRow`, `EcoHoldStepper`, `EcoEmpty`, `showEcoSheet`, `ecoConfirm`, `EcoToast` (with Undo).
- **Loading:** `EcoSkeleton` with an `EcoBone` in the place of each word, number or picture still on its way, and `EcoSkeletonRows` for a whole list. `SyncEngine.filling` says when a phone is getting its first copy of an account.
- **Data:** `LocalStore` (SQLite on the phone, rows shaped like the cloud tables) and `SyncEngine` (pushes local edits, pulls newer rows by `updated_at`, local unsent edits always win).
- **Account:** `EcoBackend.init(...)` and `EcoSignInScreen`, one Supabase account across every app.
- **Home screen widgets:** `EcoWidgetBridge` hands JSON to a native Android widget through home_widget.

## Use it in an app

```yaml
dependencies:
  ecosystem_kit:
    git:
      url: https://github.com/Zxwane/ecosystem_kit.git
      ref: v0.1.0
```

```dart
final backend = await EcoBackend.init(
  url: supabaseUrl,
  publishableKey: supabasePublishableKey,
  storeName: 'myapp',
  tables: const [SyncTable('myapp', 'things'), SyncTable('myapp', 'settings', key: 'key', softDelete: false)],
);
```

Every synced table needs `id` (or `key`), `owner_id`, `updated_at` with the `core.set_updated_at` trigger, and `deleted_at` unless `softDelete` is false.

To work on the kit and an app side by side, add a `pubspec_overrides.yaml` to the app (kept out of git):

```yaml
dependency_overrides:
  ecosystem_kit:
    path: ../ecosystem_kit
```

## Releasing a new kit version

Bump `version` in pubspec.yaml, push, then tag it (`git tag v0.2.0 && git push --tags`) and point apps at the new `ref`.
