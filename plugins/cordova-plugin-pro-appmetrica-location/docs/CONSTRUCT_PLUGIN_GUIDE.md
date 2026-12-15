# Mobile AppMetrica (Location) - Construct 3 Plugin Guide

Reference guide for the **Mobile AppMetrica (Location)** Construct 3 plugin (`Chadori_MobileAppMetrica_Location`): what it is, when you need it, and how it works alongside the main **Mobile AppMetrica** plugin.

For the main plugin (every property, condition, expression, and action), see [Mobile AppMetrica - Construct 3 Plugin Guide](cordova-plugin-pro-appmetrica/docs/CONSTRUCT_PLUGIN_GUIDE.md).

---

## Overview

- **Plugin ID:** `Chadori_MobileAppMetrica_Location`
- **Category:** Monetisation
- **Object type:** Single-global - add it once to your project; it is not placed per-instance on a layout.
- **Author:** Chadori (Construct Master Collection)
- **Backing Cordova plugin:** `cordova-plugin-pro-appmetrica-location` (`0.0.1`), bundled and referenced automatically.

Mobile AppMetrica (Location) has a single purpose: when the project is exported through Cordova, it adds the `cordova-plugin-pro-appmetrica-location` Cordova plugin, which declares these permissions in the Android `AndroidManifest.xml`:

```xml
<uses-permission android:name="android.permission.ACCESS_COARSE_LOCATION" />
<uses-permission android:name="android.permission.ACCESS_FINE_LOCATION" />
```

AppMetrica uses `ACCESS_COARSE_LOCATION` for approximate location and `ACCESS_FINE_LOCATION` for precise location when device location tracking is enabled.

### Why It Is a Separate Plugin

Up to `cordova-plugin-pro-appmetrica` `0.0.2`, the location permissions were always declared by the main plugin. Starting with `0.0.3` they were moved into this separate plugin, so apps that do not use location tracking no longer request location access in their Android manifest. Add this plugin only if you actually use AppMetrica location tracking.

### Yandex Affiliation

Yandex AppMetrica is a product owned and operated by **Yandex**. This Construct 3 plugin and its companion Cordova plugin (`cordova-plugin-pro-appmetrica-location`) are an independent, third-party integration built by Chadori for the Construct Master Collection - they are **not published, endorsed, or maintained by Yandex**.

---

## When You Need It

Add **Mobile AppMetrica (Location)** to your project if you use either of these **Mobile AppMetrica** actions to enable device location tracking on Android:

| Mobile AppMetrica action | Category | Needs this plugin on Android? |
|---|---|---|
| **Set isLocationTracking** → `true` | Configuration | Yes |
| **Set location tracking enabled** → `true` | Location | Yes |
| **Set custom location** (init or runtime) | Configuration / Location | No - a custom location is supplied by your app, not detected from the device |

Without this plugin, the Android app does not declare the location permissions, so AppMetrica cannot read the device location even when location tracking is enabled.

---

## Export & Platform Requirements

- **Android:** Adds the two location permissions to the exported app. This is the only platform it affects.
- **iOS:** No effect. The Cordova plugin has no iOS platform section.
- **Browser preview, Web (HTML5), NW.js, Electron:** No effect. Cordova plugins are only included in Cordova (Android/iOS) exports.

The plugin only **declares** the permissions. On Android 6.0 (API 23) and later, location is a runtime permission, so the user must still grant it on the device before AppMetrica can read the device location. Neither this plugin nor **Mobile AppMetrica** requests that permission at runtime.

---

## Usage

1. Add **Mobile AppMetrica** to your project (if it is not already there).
2. Add **Mobile AppMetrica (Location)** to your project. There is nothing to configure.
3. Enable location tracking in your event sheet, either before **Initialize** or at runtime:

```
// C3 Event Sheet equivalent:
//   On start of layout
//     Action: Mobile AppMetrica → Set isLocationTracking → true
//     Action: Mobile AppMetrica → Initialize → "YOUR_APPMETRICA_API_KEY"
//
//   (or, after On initialized)
//     Action: Mobile AppMetrica → Set location tracking enabled → true
```

4. Export to Android through Cordova and test on a device or emulator.

To stop declaring the location permissions, remove **Mobile AppMetrica (Location)** from the project and re-export.

---

## Plugin Properties

None.

---

## Conditions

None.

---

## Expressions

None.

---

## Actions

None. All location actions (**Set isLocationTracking**, **Set location tracking enabled**, **Set custom location**) live in the main **Mobile AppMetrica** plugin.

---

## See Also

- [Mobile AppMetrica - Construct 3 Plugin Guide](cordova-plugin-pro-appmetrica/docs/CONSTRUCT_PLUGIN_GUIDE.md) - the main plugin, including its [Configuration](cordova-plugin-pro-appmetrica/docs/CONSTRUCT_PLUGIN_GUIDE.md#configuration) and [Location](cordova-plugin-pro-appmetrica/docs/CONSTRUCT_PLUGIN_GUIDE.md#location) actions.
- [API_USAGE.md](cordova-plugin-pro-appmetrica/docs/API_USAGE.md) - the underlying `AppMetricaYandexSdk` Cordova/JavaScript API, including [setLocationTrackingEnabled](cordova-plugin-pro-appmetrica/docs/API_USAGE.md#setlocationtrackingenabled).
