# Shop Scan Reminder Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Build an offline-first Flutter Android app for shops with an Apple iOS Liquid Glass bouncy UI, camera-based product photo verification, playful reminder notifications, and publish the release `.apk` to a public GitHub Release under `MATANG67/shop-scan-reminder`.

**Architecture:** Local-first Flutter app storing products and reference photo paths in `SharedPreferences` + app documents directory. On-device image verification compares captured camera frames against each product's saved photo using perceptual dHash + RGB histogram similarity (`package:image`), while `workmanager` + `flutter_local_notifications` deliver grouped per-product reminders with tap-to-scan deep linking.

**Tech Stack:** Flutter 3.50.0 (Dart 3.14.0), Android SDK (minSdk 24, targetSdk 35), `camera`, `image_picker`, `image`, `flutter_local_notifications`, `workmanager`, `shared_preferences`, `path_provider`, `permission_handler`, `uuid`, `gh` CLI.

**Spec:** `docs/superpowers/specs/2026-12-29-shop-scan-reminder-design.md`

## Global Constraints

- Exact zero-scan notification copy: title `Hey 🫵🏻👋🏻`, body `You forgot to scan <Product Name>\nDo quick or.....`
- Exact partial-scan notification copy: title `Hey 🫵🏻👋🏻`, body `Hey 🫵🏻👋🏻 you forgot to scan <Tag> s <Product Name>, only <scanned> scan.\nCome 🫴🏻 scan it.`
- Separate grouped notification per pending product (`scanned < quantity`), bundled under one Android notification group, tap-to-open directly to that product's scanner.
- Configurable reminder intervals: `15 min`, `30 min`, `1 hr`, `2 hr`, plus instant `"Send Reminder Now"` button.
- Apple iOS Liquid Glass UI: `BackdropFilter` blur, translucent fills, specular 1px gradient borders, soft ambient gradient, and `SpringSimulation` bouncy physics.
- Deliverable: public GitHub repo `MATANG67/shop-scan-reminder` with `shop-scan-reminder.apk` uploaded to a GitHub Release.

## Review Focus

- **Corrupted or missing reference image file:** If a product's saved photo file was deleted or cannot be decoded during scanning, `ImageMatcher` and the scanner UI must degrade gracefully (show `0%` match and allow manual confirm) instead of crashing.
- **Zero or negative quantity input:** Adding/editing a product must clamp `quantity >= 1` and `0 <= scanned <= quantity` so division by zero or invalid progress never occurs.
- **Notification & Camera permissions denied:** On Android 13+, denying `POST_NOTIFICATIONS` or `CAMERA` must show a clear Liquid Glass inline prompt with a button to open app settings rather than throwing an unhandled platform exception.
- **Empty tag or product name:** Product creation must validate non-empty name (and fall back cleanly if tag is left blank, omitting `<Tag> s ` if empty or requiring tag).
- **Camera scan when product is already complete (`scanned == quantity`):** Scanning a completed product must cap or clearly indicate completion (`Scanned 10 / 10 — Complete!`) without overflowing `scanned > quantity`.

---

### Task 1: Flutter Project Scaffold, Dependencies & Android Permissions

**Files:**
- Create: `pubspec.yaml`, `android/app/src/main/AndroidManifest.xml`, `android/app/build.gradle.kts` (or `build.gradle`)
- Test: `test/widget_test.dart` (default smoke test)

**Interfaces:**
- Produces: Buildable Flutter Android project in `/home/antigravity/shop_scan_reminder` with all required packages and Android permissions (`CAMERA`, `POST_NOTIFICATIONS`, `RECEIVE_BOOT_COMPLETED`, `VIBRATE`).

- [ ] **Step 1: Scaffold Flutter project and initialize git**

Run in `/home/antigravity/shop_scan_reminder`:
```bash
flutter create --org com.matang --project-name shop_scan_reminder .
git init
```

- [ ] **Step 2: Add dependencies to `pubspec.yaml`**

Add `camera`, `image_picker`, `image`, `flutter_local_notifications`, `workmanager`, `shared_preferences`, `path_provider`, `permission_handler`, `uuid` under `dependencies`, and run `flutter pub get`.

- [ ] **Step 3: Configure Android permissions and SDK levels**

Update `android/app/src/main/AndroidManifest.xml` to include:
- `<uses-permission android:name="android.permission.CAMERA" />`
- `<uses-permission android:name="android.permission.POST_NOTIFICATIONS" />`
- `<uses-permission android:name="android.permission.RECEIVE_BOOT_COMPLETED" />`
- `<uses-permission android:name="android.permission.VIBRATE" />`
- `<uses-feature android:name="android.hardware.camera" android:required="false" />`
Ensure `minSdk` is at least `24` in `android/app/build.gradle.kts` (or `build.gradle`).

- [ ] **Step 4: Verify `flutter analyze` and `flutter test`**

Run: `flutter analyze && flutter test`
Expected: 0 issues, smoke test passes.

- [ ] **Step 5: Commit**

```bash
git add -A && git commit -m "chore: scaffold Flutter Android project with dependencies and permissions"
```

---

### Task 2: Product Model, Persistence & Notification Message Builder

**Files:**
- Create: `lib/models/product.dart`
- Create: `lib/services/reminder_message_builder.dart`
- Create: `lib/services/product_repository.dart`
- Test: `test/models/product_test.dart`
- Test: `test/services/reminder_message_builder_test.dart`
- Test: `test/services/product_repository_test.dart`

**Interfaces:**
- Produces:
  - `class Product` with `id`, `name`, `tag`, `quantity`, `scanned`, `imagePath`, `createdAt`, `isComplete`, `isZeroScan`, `isPartialScan`, `copyWith(...)`, `toJson()`, `fromJson(Map<String, dynamic>)`.
  - `class ReminderMessage` (`title`, `body`) and `ReminderMessage? buildReminderMessage(Product product)`.
  - `class ProductRepository` with `loadProducts()`, `saveProduct(Product)`, `deleteProduct(String id)`, `incrementScan(String id)`, `resetScan(String id)`.

- [ ] **Step 1: Write failing tests for `Product`, `buildReminderMessage`, and `ProductRepository`**

Test cases:
- `Product.fromJson` clamps `quantity >= 1` and `0 <= scanned <= quantity`.
- `buildReminderMessage` returns `title: 'Hey 🫵🏻👋🏻'`, `body: 'You forgot to scan biscuits packet\nDo quick or.....'` when `scanned == 0`.
- `buildReminderMessage` returns `title: 'Hey 🫵🏻👋🏻'`, `body: 'Hey 🫵🏻👋🏻 you forgot to scan Matang s chocolate, only 2 scan.\nCome 🫴🏻 scan it.'` when `tag: 'Matang'`, `name: 'chocolate'`, `quantity: 11`, `scanned: 2`.
- `buildReminderMessage` returns `null` when `scanned >= quantity`.
- `ProductRepository` persists, updates, increments (capped at `quantity`), resets, and deletes products via `SharedPreferences.setMockInitialValues({})`.

- [ ] **Step 2: Run tests to verify they fail**

Run: `flutter test test/models/product_test.dart test/services/reminder_message_builder_test.dart test/services/product_repository_test.dart`
Expected: FAIL (missing files/symbols).

- [ ] **Step 3: Implement `Product`, `buildReminderMessage`, and `ProductRepository`**

Implement `lib/models/product.dart`, `lib/services/reminder_message_builder.dart`, and `lib/services/product_repository.dart`.

- [ ] **Step 4: Run tests to verify they pass**

Run: `flutter test test/models/product_test.dart test/services/reminder_message_builder_test.dart test/services/product_repository_test.dart`
Expected: PASS.

- [ ] **Step 5: Commit**

```bash
git add lib/models/ lib/services/ test/ && git commit -m "feat: add Product model, repository, and reminder message builder"
```

---

### Task 3: On-Device Image Similarity & Verification Engine

**Files:**
- Create: `lib/services/image_matcher.dart`
- Test: `test/services/image_matcher_test.dart`

**Interfaces:**
- Produces:
  - `class MatchResult { final double score; final bool isMatch; }`
  - `class ImageMatcher`: `static Future<MatchResult> compareBytes(Uint8List referenceBytes, Uint8List candidateBytes, {double threshold = 0.72})` and `static Future<MatchResult> compareFiles(String referencePath, Uint8List candidateBytes, {double threshold = 0.72})`.

- [ ] **Step 1: Write failing tests for `ImageMatcher`**

Test cases:
- Identical synthetic PNG bytes return `score >= 0.95` and `isMatch == true`.
- Brightness-shifted version of same image returns `score >= 0.72` and `isMatch == true`.
- Completely different color/pattern image returns `score < 0.72` and `isMatch == false`.
- Empty/corrupt bytes or missing file path return `score == 0.0` and `isMatch == false` without throwing.

- [ ] **Step 2: Run test to verify it fails**

Run: `flutter test test/services/image_matcher_test.dart`
Expected: FAIL.

- [ ] **Step 3: Implement `ImageMatcher` in `lib/services/image_matcher.dart`**

Decode with `package:image`, compute 9x8 grayscale dHash similarity (0.45 weight) + 16-bin per-channel RGB histogram cosine similarity (0.55 weight), return `MatchResult(score: combined, isMatch: combined >= threshold)`. Guard all decode/file reads with try-catch returning `0.0`.

- [ ] **Step 4: Run test to verify it passes**

Run: `flutter test test/services/image_matcher_test.dart`
Expected: PASS.

- [ ] **Step 5: Commit**

```bash
git add lib/services/image_matcher.dart test/services/image_matcher_test.dart && git commit -m "feat: add on-device image similarity matcher"
```

---

### Task 4: Liquid Glass Design System & Bouncy Spring Widgets

**Files:**
- Create: `lib/theme/liquid_glass.dart`
- Test: `test/theme/liquid_glass_test.dart`

**Interfaces:**
- Produces:
  - `AuroraBackground` (`Widget child`)
  - `LiquidGlassCard` (`Widget child`, `EdgeInsetsGeometry? padding`, `double borderRadius`, `Color? tintColor`, `VoidCallback? onTap`)
  - `BouncyButton` (`Widget child`, `VoidCallback? onPressed`, `double borderRadius`, `Color? tintColor`)
  - `LiquidGlassPill` (`String label`, `bool selected`, `VoidCallback? onTap`, `Color? accentColor`)
  - `ScanProgressRing` (`int scanned`, `int quantity`, `double size`)

- [ ] **Step 1: Write failing widget tests for Liquid Glass components**

Test rendering of `AuroraBackground`, `LiquidGlassCard`, `BouncyButton` (tap callback fires), `LiquidGlassPill`, and `ScanProgressRing` (displays `2/11` and handles `0/10` and `10/10`).

- [ ] **Step 2: Run test to verify it fails**

Run: `flutter test test/theme/liquid_glass_test.dart`
Expected: FAIL.

- [ ] **Step 3: Implement `lib/theme/liquid_glass.dart`**

Implement Apple iOS Liquid Glass styling (`BackdropFilter` blur sigma 22, translucent white/tinted fill, 1px specular gradient border, soft shadow) and `SpringSimulation`-driven `BouncyButton` press/release physics.

- [ ] **Step 4: Run test to verify it passes**

Run: `flutter test test/theme/liquid_glass_test.dart`
Expected: PASS.

- [ ] **Step 5: Commit**

```bash
git add lib/theme/liquid_glass.dart test/theme/liquid_glass_test.dart && git commit -m "feat: add Apple iOS Liquid Glass theme and bouncy spring widgets"
```

---

### Task 5: Notification & Background Reminder Service

**Files:**
- Create: `lib/services/notification_service.dart`
- Create: `lib/services/background_reminder_worker.dart`
- Test: `test/services/notification_service_test.dart`

**Interfaces:**
- Consumes: `Product`, `buildReminderMessage`, `ProductRepository`.
- Produces:
  - `NotificationService.instance`: `init({void Function(String productId)? onTap})`, `requestPermission()`, `showPendingReminders(List<Product> products)`, `pendingTapProductId`.
  - `BackgroundReminderWorker`: `init()`, `schedulePeriodic(Duration interval)`, `cancel()`, `getIntervalMinutes()`, `setIntervalMinutes(int minutes)`, `isEnabled()`, `setEnabled(bool enabled)`, `sendRemindersNow()`.

- [ ] **Step 1: Write failing tests for pending product filtering & notification payload formatting**

Test that `NotificationService.buildPendingPayloads(List<Product>)` excludes complete products (`scanned >= quantity`) and produces grouped notification entries with exact `title`, `body`, and `payload: product.id`.

- [ ] **Step 2: Run test to verify it fails**

Run: `flutter test test/services/notification_service_test.dart`
Expected: FAIL.

- [ ] **Step 3: Implement `NotificationService` and `BackgroundReminderWorker`**

Use `flutter_local_notifications` with Android channel `shop_scan_reminders`, `groupKey: 'shop_scan_pending'`, summary notification when `>= 2` pending items, and `workmanager` top-level `@pragma('vm:entry-point')` `callbackDispatcher` reading from `ProductRepository`.

- [ ] **Step 4: Run test to verify it passes**

Run: `flutter test test/services/notification_service_test.dart`
Expected: PASS.

- [ ] **Step 5: Commit**

```bash
git add lib/services/notification_service.dart lib/services/background_reminder_worker.dart test/services/notification_service_test.dart && git commit -m "feat: add grouped local notifications and WorkManager reminder worker"
```

---

### Task 6: App Screens (Home, Add/Edit Product, Camera Scanner, Settings) & Wiring

**Files:**
- Create: `lib/screens/home_screen.dart`
- Create: `lib/screens/add_product_sheet.dart`
- Create: `lib/screens/scan_product_screen.dart`
- Create: `lib/screens/reminder_settings_sheet.dart`
- Modify: `lib/main.dart`
- Test: `test/screens/home_screen_test.dart`

**Interfaces:**
- Consumes: `ProductRepository`, `ImageMatcher`, `NotificationService`, `BackgroundReminderWorker`, `LiquidGlass` widgets.
- Produces: Complete runnable app with `ShopScanApp` in `lib/main.dart`.

- [ ] **Step 1: Write failing widget test for `HomeScreen`**

Test empty state, rendering seeded products (`biscuits packet`, `ME biscuits`, `0/10`; `chocolate`, `Matang`, `2/11`), tag filter pills filtering the list, and `+ Add Product` button presence.

- [ ] **Step 2: Run test to verify it fails**

Run: `flutter test test/screens/home_screen_test.dart`
Expected: FAIL.

- [ ] **Step 3: Implement screens and `lib/main.dart`**

Implement:
- `HomeScreen`: Liquid Glass header, summary stats, tag filter pills, bouncy product cards with reference thumbnail, `Scanned X / Y`, `Scan` button, tap-to-edit, and floating `+ Add Product`.
- `AddProductSheet`: Camera/Gallery photo picker (saving image to app documents dir), Name, Tag (with quick-pick existing tags), Quantity stepper, Save/Reset/Delete.
- `ScanProductScreen`: Live `CameraPreview` with glass reticle, reference photo PiP, `Scan & Verify` button calling `ImageMatcher.compareFiles`, bouncy success overlay + `+1` scan, and manual `"Confirm Match"` fallback if score is below threshold. Handles denied camera permission gracefully.
- `ReminderSettingsSheet`: Enable/disable reminders, interval pills (`15 min`, `30 min`, `1 hr`, `2 hr`), and `"Send Reminder Now"` button.
- `main.dart`: Initializes notifications + WorkManager, handles tap-to-open-scanner navigation.

- [ ] **Step 4: Run all tests and analyzer**

Run: `flutter analyze && flutter test`
Expected: 0 analyzer errors, all tests PASS.

- [ ] **Step 5: Commit**

```bash
git add lib/ test/ && git commit -m "feat: implement Liquid Glass UI screens, camera scanner, and app wiring"
```

---

### Task 7: Release APK Build, Verification & GitHub Release Upload

**Files:**
- Verify: `build/app/outputs/flutter-apk/app-release.apk`

- [ ] **Step 1: Run full test suite and static analysis**

Run: `flutter analyze && flutter test`
Expected: All tests pass, no errors.

- [ ] **Step 2: Build release APK**

Run: `flutter build apk --release`
Expected: `build/app/outputs/flutter-apk/app-release.apk` created cleanly.

- [ ] **Step 3: Create public GitHub repo, push source, and upload APK release**

Run:
```bash
gh repo create MATANG67/shop-scan-reminder --public --source=. --remote=origin --push
cp build/app/outputs/flutter-apk/app-release.apk /tmp/shop-scan-reminder.apk
gh release create v1.0.0 /tmp/shop-scan-reminder.apk --title "Shop Scan Reminder v1.0.0" --notes "Android APK with Apple iOS Liquid Glass bouncy UI, camera product verification, and playful shop scan reminders."
```
Expected: Public repo created at `https://github.com/MATANG67/shop-scan-reminder` and `shop-scan-reminder.apk` downloadable from the `v1.0.0` release.
