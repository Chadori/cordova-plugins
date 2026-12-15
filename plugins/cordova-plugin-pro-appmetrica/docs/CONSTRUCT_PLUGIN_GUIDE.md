# Mobile AppMetrica - Construct 3 Plugin Guide

Reference guide for the **Mobile AppMetrica** Construct 3 plugin (`Chadori_MobileAppMetrica`): what it is, how it relates to Yandex AppMetrica, what platforms it supports, and a complete listing of every property, condition, expression, and action it exposes.

For JSON payload construction (Ecommerce, Revenue, User Profile, etc.), see [CONSTRUCT_PLUGIN_JSON_GUIDE.md](./CONSTRUCT_PLUGIN_JSON_GUIDE.md). For the underlying Cordova/JavaScript API, see [API_USAGE.md](./API_USAGE.md).

---

## Overview

- **Plugin ID:** `Chadori_MobileAppMetrica`
- **Category:** Monetisation
- **Object type:** Single-global - add it once to your project (typically on your first/loading layout); it is not placed per-instance on a layout.
- **Author:** Chadori (Construct Master Collection)
- **Backing Cordova plugin:** `cordova-plugin-pro-appmetrica`, bundled and referenced automatically.

Mobile AppMetrica wraps **Yandex AppMetrica** - Yandex's mobile analytics, crash reporting, attribution, and revenue-tracking SDK - as a Construct 3 plugin. It lets an event sheet initialize the SDK, report custom events/errors, build user profiles, report Ecommerce/IAP/ad revenue, resolve deferred deeplinks, and query startup/diagnostic data, all without writing any native code.

### Yandex Affiliation

Yandex AppMetrica is a product owned and operated by **Yandex**. This Construct 3 plugin and its companion Cordova plugin (`cordova-plugin-pro-appmetrica`) are an independent, third-party integration built by Chadori for the Construct Master Collection - they are **not published, endorsed, or maintained by Yandex**. Under the hood they simply bundle and call the official native AppMetrica SDKs:

| Platform | Native dependency | Default version | Configurable via |
|---|---|---|---|
| Android | `io.appmetrica.analytics:analytics` (Gradle) | `8.1.0` | `APPMETRICA_YANDEX_ANDROID_VERSION` |
| Android | AppMetrica Gradle plugin | `2.1.0` | `APPMETRICA_YANDEX_ANDROID_GRADLE_PLUGIN_VERSION` |
| iOS | `AppMetricaAnalytics` (CocoaPod) | `~> 6.2.0` | `APPMETRICA_YANDEX_IOS_VERSION` |

Android builds also automatically add an `AppMetricaYandexDeeplinkActivity` (used for deferred-deeplink attribution).

### Location Permissions (Android)

Starting with `cordova-plugin-pro-appmetrica` `0.0.3`, this plugin **no longer** declares the Android `ACCESS_COARSE_LOCATION` / `ACCESS_FINE_LOCATION` permissions. If you enable device location tracking (**Set isLocationTracking** or **Set location tracking enabled**), also add the companion **Mobile AppMetrica (Location)** Construct 3 plugin (`Chadori_MobileAppMetricaLocation`), which adds the `cordova-plugin-pro-appmetrica-location` Cordova plugin to declare them. See [Mobile AppMetrica (Location) - Construct 3 Plugin Guide](cordova-plugin-pro-appmetrica-location/docs/CONSTRUCT_PLUGIN_GUIDE.md).

---

## Export & Platform Requirements

Mobile AppMetrica is **native-only**: it requires exporting the project through Cordova to **Android** and/or **iOS**. It does **not** work in:

- Browser preview / debug preview in the Construct 3 editor
- Web (HTML5) exports
- NW.js / Electron desktop exports

On any unsupported target, the native bridge object never exists, so:

- The **Initialize** action fails immediately, triggering **On initialize failed** with the message `"The AppMetrica SDK is not available. Please export to Android or iOS."`.
- Every other action becomes a silent no-op (it only logs a warning to the console, and only when **Debug** is checked).

Always test AppMetrica features on an actual Android/iOS build (device or emulator), never in editor preview.

---

## Usage Order - Read This First

Every action except **Initialize** is guarded internally and does **nothing** until initialization has completed. Recommended order on your event sheet:

1. Run any **Configuration** actions you need (Set isLoggingEnabled, Set appVersion, etc.) - these only take effect if set *before* Initialize.
2. Run **Initialize** with your API key.
3. Wait for the **On initialized** trigger (or check **Is initialized**) before calling any other action.
4. From then on, Reporting / Ecommerce / Revenue / Ad Revenue / Profile / Deeplink / Misc actions will actually reach the native SDK.

```
// C3 Event Sheet equivalent:
//   On start of layout
//     Action: Set isCrashReportingEnabled → true
//     Action: Initialize → "YOUR_APPMETRICA_API_KEY"
//
//   On initialized
//     Action: Report event → "session_start"
```

**Initialize** is also idempotent - calling it again after it has already succeeded (or while a call is still pending) is ignored.

---

## Plugin Properties

Configured once via the object's Properties panel in the Construct 3 editor - there is no runtime action to change these after the object is created.

| Group | Property | Type | Default | Description |
|---|---|---|---|---|
| Config | **Debug** | Checkbox | `false` | Logs internal plugin process details (bridge calls) to the console. |
| Automation | **Report Payments** | Checkbox | `true` | Automatically reports in-app purchases/subscriptions made via Mobile IAP (Pro) / `cordova-plugin-purchase`, right after a successful Initialize. Equivalent to calling **Activate payment revenue reporting** yourself. |
| AppLovin | **Report AppLovin Adverts** | Checkbox | `true` | Automatically activates AppLovin MAX ad revenue reporting right after a successful Initialize (interstitial + rewarded impressions, forwarded to AppMetrica through the AppLovin MAX Cordova plugin's window events). Equivalent to calling **Activate AppLovin MAX ad revenue reporting** yourself. |

> **Config**, **Automation**, and **AppLovin** are visual group headers in the Properties panel, not settable properties themselves.

If you uncheck **Report AppLovin Adverts** or **Report Payments**, you can still enable that reporting later at runtime with the corresponding **Activate…** action (see [Revenue](#revenue) / [Ad Revenue](#ad-revenue) below).

---

## Conditions

10 total. All except **Is initialized** are triggers (event-sheet triggers, not pollable booleans).

### Initialization

| Condition | Type | Description |
|---|---|---|
| **On initialized** | Trigger | Fires once Initialize has completed successfully. |
| **On initialize failed** | Trigger | Fires if Initialize fails (e.g. wrong export target, native init error). |
| **Is initialized** | Condition | `true` once initialization has completed; usable as a regular boolean check. |

### Deferred Deeplink

| Condition | Type | Description |
|---|---|---|
| **On deferred deeplink loaded** | Trigger | Fires when a deferred deeplink URL is resolved successfully after **Request deferred deeplink**. |
| **On deferred deeplink error** | Trigger | Fires when a **Request deferred deeplink** request fails. |
| **On deferred deeplink parameters loaded** | Trigger | Fires when deferred deeplink parameters are resolved successfully after **Request deferred deeplink parameters**. |
| **On deferred deeplink parameters error** | Trigger | Fires when a **Request deferred deeplink parameters** request fails. |

### Misc.

| Condition | Type | Description |
|---|---|---|
| **On native availability report loaded** | Trigger | Fires when **Get native availability report** resolves. |
| **On startup params loaded** | Trigger | Fires when **Get startup params** resolves successfully; read the result with the `StartupParams` expression. |
| **On startup params error** | Trigger | Fires when a **Get startup params** request fails; read the description with the `StartupParamsError` expression. |

---

## Expressions

8 total, all return strings (JSON payloads are returned as JSON-encoded strings - parse them with Construct's JSON expressions if you need individual fields).

| Expression | Returns | Description |
|---|---|---|
| `EventResponse` | `string` (JSON) | The raw JSON of whichever trigger fired most recently (deeplink result, deeplink error, startup params result, or native availability report) - a generic "last response" reader. |
| `DeferredDeeplink` | `string` | The resolved deeplink URL, set on **On deferred deeplink loaded**. |
| `DeferredDeeplinkParameters` | `string` (JSON) | The resolved parameters map, set on **On deferred deeplink parameters loaded**. |
| `DeferredDeeplinkError` | `string` | The error description, set on **On deferred deeplink error** / **On deferred deeplink parameters error**. |
| `DeferredDeeplinkErrorReferrer` | `string` | The referrer string from the same error triggers, if available. |
| `NativeAvailabilityReport` | `string` (JSON) | The diagnostics report, set on **On native availability report loaded**. See [getNativeAvailabilityReport](./API_USAGE.md#getnativeavailabilityreport) for its shape. |
| `StartupParams` | `string` (JSON) | The resolved startup params map, set on **On startup params loaded**. |
| `StartupParamsError` | `string` | The error description, set on **On startup params error**. |

---

## Actions

61 total, grouped into 15 categories matching the plugin's editor layout. Most Ecommerce/Revenue/Ad Revenue actions take raw JSON string parameters - for full JSON schemas and step-by-step construction tutorials, see [CONSTRUCT_PLUGIN_JSON_GUIDE.md](./CONSTRUCT_PLUGIN_JSON_GUIDE.md).

### Initialization

| Action | Parameters | Description |
|---|---|---|
| **Initialize** | API Key (string) | Initializes AppMetrica using the API key plus whatever Configuration actions were run beforehand. |

### Configuration

Call these **before** Initialize - they only set values used the next time Initialize runs.

| Action | Parameters | Default | Description |
|---|---|---|---|
| **Set isLocationTracking** | Value (boolean) | `false` | Enable/disable location tracking. On Android, requires the [Mobile AppMetrica (Location)](#location-permissions-android) plugin. |
| **Set sessionTimeoutInSecs** | Value (number) | `10` | Session timeout in seconds. |
| **Set isActivityAutoTracking** | Value (boolean) | `true` | Enable/disable automatic activity tracking. |
| **Set isLoggingEnabled** | Value (boolean) | `false` | Enable/disable AppMetrica SDK-internal logging. |
| **Set isCrashReportingEnabled** | Value (boolean) | `true` | Enable/disable crash reporting. |
| **Set isAdvIdentifiersTracking** | Value (boolean) | `true` | Enable/disable advertising identifier tracking. |
| **Set appVersion** | Value (string) | `""` | Custom app version string reported to AppMetrica. |
| **Set isToHandleFirstActivationUpdate** | Value (boolean) | `false` | Enable/disable first-activation-update handling. |
| **Set handleFirstActivationAsUpdate** | Value (boolean) | `false` | Treat the first activation as an update. |
| **Set isWithDataSendingEnabled** | Value (boolean) | `true` | Enable/disable data sending at startup. |
| **Set isNativeCrashReportingEnabled** | Value (boolean) | `true` | Enable/disable native (Android) crash reporting. |
| **Set custom location** | Latitude (number), Longitude (number) | - | Sets the device location override at init time; omit both to use auto-detection. |

### Reporting

| Action | Parameters | Description |
|---|---|---|
| **Report event** | Event Name (string) | Reports an event using whatever the Report Builder currently holds (see [Report Builder](#report-builder)). |
| **Report event in JSON** | Event Name (string), Event Values JSON (string) | Reports an event with an explicit JSON values payload. |
| **Report error** | Message (string), Error Values JSON (string) | Reports a custom error, optionally with `groupIdentifier`/`error` fields. |
| **Send events buffer** | - | Flushes buffered events immediately. |

### Report Builder

Accumulates key/value pairs used by the plain **Report event** action.

| Action | Parameters | Description |
|---|---|---|
| **Add event report property** | Key (string), Value (any) | Adds/overwrites a key in the pending event report data. |
| **Remove event report property** | Key (string) | Removes a key from the pending event report data. |
| **Reset event report data** | - | Clears all pending event report data. |

### User Profile

| Action | Parameters | Description |
|---|---|---|
| **Set user profile ID** | User Profile ID (string) | Sets the AppMetrica user profile identifier. |
| **Report user profile** | - | Reports whatever the User Profile Builder currently holds (see [User Profile Builder](#user-profile-builder)). |
| **Report user profile in JSON** | User Profile JSON (string) | Reports a user profile directly from a JSON payload. |

### Ecommerce

| Action | Parameters | Description |
|---|---|---|
| **Report Ecommerce in JSON** | Ecommerce Data JSON (string), API Key (string, optional) | Reports one of the 7 Ecommerce event types (`showScreen`, `showProductCard`, `showProductDetails`, `addCartItem`, `removeCartItem`, `beginCheckout`, `purchase`). Full object reference and construction tutorial: [CONSTRUCT_PLUGIN_JSON_GUIDE.md → Ecommerce](./CONSTRUCT_PLUGIN_JSON_GUIDE.md#ecommerce). Nested fields are type-validated; malformed nested JSON uses the error callback path instead of being coerced. |

### User Profile Builder

Accumulates fields used by the plain **Report user profile** action.

| Action | Parameters | Description |
|---|---|---|
| **Reset user profile data** | - | Clears the pending user profile builder data. |
| **Set user profile name** | Value (string) | Display name. |
| **Set user profile gender** | Value (string) | `male`, `female`, or `other`. |
| **Set user profile birth date age** | Value (number) | Age in years. |
| **Set user profile notifications enabled** | Is Enabled (boolean) | Push notification permission status. |
| **Set user profile custom string** | Key (string), Value (string) | Sets a custom string attribute. |
| **Set user profile custom number** | Key (string), Value (number) | Sets a custom numeric attribute. |
| **Set user profile custom counter** | Key (string), Value (number) | Adds a delta to a custom counter attribute (incremented, not replaced). |
| **Add user profile phone hash** | Value (string) | Appends a hashed phone number. |
| **Add user profile email hash** | Value (string) | Appends a hashed email address. |
| **Add user profile Telegram login hash** | Value (string) | Appends a hashed Telegram login. |
| **Set user profile custom bool** | Key (string), Value (boolean) | Sets a custom boolean attribute. |
| **Set user profile custom string if undefined** | Key (string), Value (string) | Sets a custom string attribute only if not already defined. |
| **Set user profile custom number if undefined** | Key (string), Value (number) | Sets a custom numeric attribute only if not already defined. |
| **Set user profile custom bool if undefined** | Key (string), Value (boolean) | Sets a custom boolean attribute only if not already defined. |
| **Reset user profile custom string** | Key (string) | Resets/clears a custom string attribute. |
| **Reset user profile custom number** | Key (string) | Resets/clears a custom numeric attribute. |
| **Reset user profile custom bool** | Key (string) | Resets/clears a custom boolean attribute. |

### Revenue

| Action | Parameters | Description |
|---|---|---|
| **Report revenue in JSON** | Revenue JSON (string), API Key (string, optional) | Reports revenue from a raw JSON payload (micros or decimal `price` format). |
| **Report revenue with validation in JSON** | Revenue JSON (string), Receipt JSON (string), API Key (string, optional) | Same, plus a receipt payload for server-side validation. |
| **Report revenue for Android** | Product ID, Quantity, Price Micros, Currency, Payload JSON, API Key | Builds and reports an Android revenue payload from discrete fields. |
| **Report revenue with validation for Android** | Product ID, Quantity, Price Micros, Currency, Original JSON, Signature, Payload JSON, API Key | Same, plus `receipt.data`/`receipt.signature` (**both required on Android**). |
| **Report revenue for iOS** | Product ID, Quantity, Price, Currency, Payload JSON, API Key | Builds and reports an iOS revenue payload (decimal price) from discrete fields. |
| **Report revenue with validation for iOS** | Product ID, Quantity, Price, Currency, Transaction ID, Receipt Data, Payload JSON, API Key | Same, plus `revenue.transactionID` + `receipt.data` (**both required on iOS**). |
| **Activate payment revenue reporting** | - | Manually attaches `cordova-plugin-purchase` auto-reporting listeners; only needed if **Report Payments** is unchecked. |

### Ad Revenue

| Action | Parameters | Description |
|---|---|---|
| **Report ad revenue** | Ad Revenue JSON (string), API Key (string, optional) | Reports ad revenue from a specific ad network (amount is in dollars, not micros). |
| **Report AppLovin MAX ad revenue** | Ad Info JSON (string), API Key (string, optional) | Manually reports a single AppLovin MAX ad impression from an ad info JSON payload (`adUnitId`, `networkName`, `placement`, `revenue`); one-shot with no deduplication and no AppLovin SDK involvement. |
| **Activate AppLovin MAX ad revenue reporting** | - | Manually activates automatic AppLovin MAX ad revenue reporting (requires the AppLovin MAX Cordova plugin); only needed if **Report AppLovin Adverts** is unchecked. |

### Deferred Deeplink

| Action | Parameters | Description |
|---|---|---|
| **Request deferred deeplink** | - | Requests the deferred deeplink URL; resolves via **On deferred deeplink loaded** / **On deferred deeplink error**. |
| **Request deferred deeplink parameters** | - | Requests deferred deeplink parameters; resolves via **On deferred deeplink parameters loaded** / **On deferred deeplink parameters error**. |

### Location

> **Android:** device location tracking requires the companion **Mobile AppMetrica (Location)** plugin, which declares the location permissions. **Set custom location** does not need it. See [Location Permissions (Android)](#location-permissions-android).

| Action | Parameters | Description |
|---|---|---|
| **Set location tracking enabled** | Value (boolean, default `false`) | Enables/disables location tracking at runtime. |
| **Set custom location** | Latitude (number), Longitude (number), Reset (boolean, default `false`) | Sets a custom device location. Set Reset to `true` to return to auto-detection. |

### Session

| Action | Parameters | Description |
|---|---|---|
| **Resume session** | - | Manually resumes the main API key session (only needed if `isActivityAutoTracking` is disabled). |
| **Pause session** | - | Manually pauses the main API key session. |

### Misc.

| Action | Parameters | Description |
|---|---|---|
| **Set data sending enabled** | Value (boolean, default `true`) | Enables/disables data sending to AppMetrica. |
| **Get startup params** | Requested Keys (string) | Comma-separated list, e.g. `appmetrica_uuid, appmetrica_device_id, appmetrica_device_id_hash`. Whitespace and empty entries are ignored. Resolves via **On startup params loaded** / **On startup params error**; read the result with the `StartupParams` expression. |
| **Get native availability report** | - | Requests a diagnostics report of which native AppMetrica features are available; resolves via **On native availability report loaded**. |

---

## See Also

- [API_USAGE.md](./API_USAGE.md) - the underlying `AppMetricaYandexSdk` Cordova/JavaScript API, method by method.
- [CONSTRUCT_PLUGIN_JSON_GUIDE.md](./CONSTRUCT_PLUGIN_JSON_GUIDE.md) - JSON construction reference and tutorials for every JSON-based action (Ecommerce, Revenue, Ad Revenue, User Profile).
- [Mobile AppMetrica (Location) - Construct 3 Plugin Guide](cordova-plugin-pro-appmetrica-location/docs/CONSTRUCT_PLUGIN_GUIDE.md) - the companion plugin that adds the Android location permissions (`cordova-plugin-pro-appmetrica-location`).
