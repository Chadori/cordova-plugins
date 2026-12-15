# cordova-plugin-pro-appmetrica

The Cordova plugin that integrates the Yandex AppMetrica SDK for both Android and iOS.

## Author
* Chadori

## Company
* Chadori Virtual Game Development Services (Chadori Virtual®)
* Chadori Computer Programming Services (Chadori®)
* Chadori LLC

## Publishing
* [Construct Master Collection](http://constructcollection.com/) (for Construct 3/2 game engines)

## Related Plugins
* `cordova-plugin-pro-appmetrica-location`: adds the Android `ACCESS_COARSE_LOCATION` / `ACCESS_FINE_LOCATION` permissions required for AppMetrica device location tracking. Install it alongside this plugin only if your app uses location tracking.

## Change Log

### 0.0.3 (December 15, 2026)
- **Removed the Android location permissions**
- `ACCESS_COARSE_LOCATION` and `ACCESS_FINE_LOCATION` are no longer declared by this plugin. Apps that use AppMetrica location tracking on Android must now also install `cordova-plugin-pro-appmetrica-location` (or the **Mobile AppMetrica (Location)** Construct 3 plugin).
- Updated the documentation files

### 0.0.2 (August 24, 2026)
- **Updated the documentation files**
- Updated Construct 3 API documentation for the Mobile AppMetrica plugin, specifically for the following ACEs:
  - Startup params
  - Report AppLovin MAX ad revenue
  - EventResponse() in the "General" category

### 0.0.1 (August 20, 2026)
- **Initial release**

### 0.0.0 (April 19, 2026)
- **Init**