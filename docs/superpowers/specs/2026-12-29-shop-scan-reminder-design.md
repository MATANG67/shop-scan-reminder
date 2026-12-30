# Shop Scan Reminder — Design Document

**Date:** 2026-12-29  
**Target Platform:** Android (`.apk` distributed via GitHub Releases)  
**Framework:** Flutter

---

## 1. Intent & Why

A mobile Android app built for **shops** to track product restocking/inventory scanning and make sure no item is forgotten. Shopkeepers add products with a reference photo, target quantity, and tag, then use their phone camera to scan physical products and verify they match the saved product image. Whenever any product still has `scanned == 0` or `0 < scanned < quantity`, the app sends playful, unmistakable reminder notifications until everything is scanned.

---

## 2. Goals, Non-Goals, and Anti-Goals

### Goals
- **Product Management:** Add, edit, and delete products with:
  - **Product Name** (e.g., `biscuits packet`, `chocolate`)
  - **Reference Image** (captured via camera or picked from gallery)
  - **Target Quantity** (integer >= 1, e.g., `10`, `11`)
  - **Tag** (e.g., `ME biscuits`, `Matang`)
  - **Scanned Count** (starts at `0`, increments on verified scans, with option to reset/adjust)
- **Camera Scan & Image Verification:**
  - Open live camera for a product, showing the saved reference photo alongside the live viewfinder.
  - Capture/scan the physical product and verify it matches the saved reference image on-device (using perceptual hash + color-histogram similarity), incrementing `scanned` on match.
- **Playful Reminder Notifications:**
  - For products with **0 scans**:
    `Hey 🫵🏻👋🏻`
    `You forgot to scan <Product Name>`
    `Do quick or.....`
  - For products with **partial scans** (`0 < scanned < quantity`):
    `Hey 🫵🏻👋🏻 you forgot to scan <Tag> s <Product Name>, only <scanned> scan.`
    `Come 🫴🏻 scan it.`
  - Periodic background reminder scheduling + instant "Check & Notify Now" trigger, with tap-to-open directly to the pending product.
- **Apple iOS Liquid Glass UI:**
  - Translucent frosted-glass surfaces (`BackdropFilter` blur, subtle tinted fills, specular 1px gradient borders, soft ambient aurora background).
  - Smooth, bouncy spring physics (`SpringSimulation` / `BouncingScrollPhysics` / press-scale bounce) on cards, buttons, sheets, and progress indicators.
- **Offline-First Persistence:** All products, reference images, scan counts, and reminder preferences stored locally on-device.
- **GitHub + APK Delivery:** Push full source to a GitHub repository under `MATANG67`, build a release `.apk`, and upload it to a GitHub Release for direct download.

### Non-Goals
- Multi-device cloud sync, user accounts, or backend server (single-device offline shop app for v1).
- iOS `.ipa` binary (Android `.apk` only).
- Mandatory barcode/QR scanning (verification is photo-based against the product's saved image).

### Anti-Goals
- Flat, rigid Material cards without frosted glass, blur, or spring bounce.
- Crashing or silently failing when Android Camera or Notification (`POST_NOTIFICATIONS`) permissions are not yet granted.

---

## 3. Constraints

- **Build Environment:** Linux VM with Flutter (`/opt/flutter`), Android SDK (`/opt/android-sdk`), Java 21, Gradle, and `gh` CLI (`MATANG67`).
- **Android Compatibility:** Minimum SDK 24+ (Android 7.0+), Target SDK 34/35, handling Android 13+ runtime `POST_NOTIFICATIONS` permission and `CAMERA` permission cleanly.
- **Exact Notification Wording:** Preserve the user's requested phrasing and emojis (`🫵🏻👋🏻`, `🫴🏻`) for zero-scan and partial-scan reminders.

---

## 4. Approaches Considered

1. **Flutter Android App (Chosen):**
   - Renders real-time `BackdropFilter` Liquid Glass surfaces and 60/120fps spring animations consistently across Android devices, with mature plugins for camera, local image processing, SQLite/local storage, and Android local notifications. Builds `.apk` directly via `flutter build apk --release`.
   - *Trade-off:* ~20–30 MB APK size due to bundled Flutter engine.
2. **Native Android (Kotlin + Jetpack Compose):**
   - Smaller APK (~5–10 MB), but replicating iOS Liquid Glass blur and spring physics consistently on older Android versions requires significantly more custom graphics code.
3. **Capacitor / WebView Wrapper:**
   - Easy CSS glassmorphism, but WebView camera permissions and background scheduled notifications are less reliable when the app is closed.

---

## 5. Architecture & User Flow

1. **Home / Shop Inventory Screen:**
   - Ambient soft gradient background with floating Liquid Glass header showing total pending vs. completed items and a Settings/Reminders button.
   - Horizontal bouncy tag filter pills (`All`, `ME biscuits`, `Matang`, etc.) + status filter.
   - Glass product cards displaying: reference photo thumbnail, product name, tag pill, `Scanned X / Y` progress bar/ring, and a bouncy `Scan` button (plus tap card to edit/reset).
   - Floating Liquid Glass `+ Add Product` button.
2. **Add / Edit Product Modal Sheet:**
   - Bouncy glass bottom sheet with Camera/Gallery photo picker, Product Name field, Tag field (with quick-select chips for existing tags), Quantity stepper, and Save/Delete actions.
3. **Camera Scan & Verify Screen:**
   - Live camera preview with a rounded glass reticle, floating reference photo PiP ("Verify against this photo"), live/instant similarity match feedback, and a bouncy `Scan & Verify` shutter button.
   - Compares captured image against the saved reference image on-device (perceptual dHash + RGB/HSV color histogram similarity). If similarity meets threshold, plays a bouncy success pulse and increments `scanned` (`+1`). If lighting/angle causes a low score, shows the match % and lets the shopkeeper retry or manually confirm.
4. **Reminder Engine & Settings:**
   - Periodic background check (via `workmanager` + `flutter_local_notifications`, configurable at **15 min / 30 min / 1 hr / 2 hr**) that inspects all products where `scanned < quantity` and fires a **separate grouped notification for each pending product** (bundled under a single Android notification group so the shade stays organized).
   - Tapping any notification opens the app directly to that product's scanner.
   - Includes a **"Send Reminder Now"** button in Settings so the shopkeeper can trigger/test notifications immediately.
5. **GitHub & APK Distribution:**
   - New **public** repository `MATANG67/shop-scan-reminder` with a GitHub Release containing `shop-scan-reminder.apk` for direct phone download without sign-in.

---

## 6. Calls Made & Left to the Builder

**Calls Made (Finalized):**
- **Multi-product notifications:** Separate grouped notification per pending product (bundled in one Android notification group, tap-to-open specific product).
- **GitHub repository:** New **public** repo `MATANG67/shop-scan-reminder` with `.apk` attached to a GitHub Release.
- **Reminder intervals:** Configurable **15 min / 30 min / 1 hr / 2 hr** background checks via `WorkManager`, plus instant **"Send Reminder Now"** button.

**Left to the Builder:**
- Selecting exact compatible Flutter pub package versions for the installed Flutter 3.50.0 / Gradle / Android SDK toolchain.
- Tuning on-device image similarity weights and thresholds for reliable shop-floor matching.
- Fine-tuning Liquid Glass blur sigma, tint opacity, specular border gradients, and spring stiffness/damping values.
