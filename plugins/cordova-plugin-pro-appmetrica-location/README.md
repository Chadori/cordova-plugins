# cordova-plugin-pro-appmetrica-location

The Cordova plugin that adds the Android location permissions required for Yandex AppMetrica location tracking.

It is a companion to `cordova-plugin-pro-appmetrica` and its sole purpose is to add the following to the Android `AndroidManifest.xml`:

```xml
<uses-permission android:name="android.permission.ACCESS_COARSE_LOCATION" />
<uses-permission android:name="android.permission.ACCESS_FINE_LOCATION" />
```

Install it only if your app enables AppMetrica location tracking (`isLocationTracking` at init, or `setLocationTrackingEnabled(true)` at runtime). It has no JavaScript API and no effect on iOS.

For Construct 3, use the **Mobile AppMetrica (Location)** plugin, which adds this Cordova plugin automatically. See [CONSTRUCT_PLUGIN_GUIDE.md](./docs/CONSTRUCT_PLUGIN_GUIDE.md).

## Author
* Chadori

## Company
* Chadori Virtual Game Development Services (Chadori Virtual®)
* Chadori Computer Programming Services (Chadori®)
* Chadori LLC

## Publishing
* [Construct Master Collection](http://constructcollection.com/) (for Construct 3/2 game engines)

## Change Log

### 0.0.1 (December 15, 2026)
- **Initial release**
- Adds the Android `ACCESS_COARSE_LOCATION` and `ACCESS_FINE_LOCATION` permissions (moved out of `cordova-plugin-pro-appmetrica` as of its 0.0.3 release)
