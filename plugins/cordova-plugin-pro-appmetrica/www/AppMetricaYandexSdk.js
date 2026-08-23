const exec = require('cordova/exec');

const AppMetricaYandexSdk = "AppMetricaYandexSdk";

function asBoolean(value, fallback) {
  return typeof value === "boolean" ? value : fallback;
}

function asString(value, fallback) {
  return typeof value === "string" && value.length > 0 ? value : fallback;
}

function asNumber(value, fallback) {
  return typeof value === "number" && Number.isFinite(value) ? value : fallback;
}


/**
 * Initializes AppMetrica with the full cross-platform bridge contract.
 *
 * Args order mapped to native `init(args, callbackContext)`:
 *  0 apiKey
 *  1 isLocationTracking
 *  2 sessionTimeoutInSecs
 *  3 isActivityAutoTracking (sessionsAutoTracking on iOS)
 *  4 isLoggingEnabled
 *  5 isCrashReportingEnabled
 *  6 isAdvIdentifiersTracking
 *  7 appVersion
 *  8 isToHandleFirstActivationUpdate
 *  9 handleFirstActivationAsUpdate
 * 10 isWithDataSendingEnabled
 * 11 isNativeCrashReportingEnabled
 * 12 isDebug
 * 13 customLocation - { latitude: number, longitude: number } or null/omitted for auto-detection
 */
exports.init = function(options, successCallback, errorCallback) {
  const opts = options || {};

  const args = [
    asString(opts.apiKey, ""),
    asBoolean(opts.isLocationTracking, false),
    asNumber(opts.sessionTimeoutInSecs, 10),
    asBoolean(opts.isActivityAutoTracking, true),
    asBoolean(opts.isLoggingEnabled, false),
    asBoolean(opts.isCrashReportingEnabled, true),
    asBoolean(opts.isAdvIdentifiersTracking, true),
    asString(opts.appVersion, ""),
    asBoolean(opts.isToHandleFirstActivationUpdate, false),
    asBoolean(opts.handleFirstActivationAsUpdate, false),
    asBoolean(opts.isWithDataSendingEnabled, true),
    asBoolean(opts.isNativeCrashReportingEnabled, true),
    asBoolean(opts.isDebug, false),
    opts.customLocation || null  // { latitude: number, longitude: number } or null
  ];

  exec(
    function(result) {
      if (typeof successCallback === "function") {
        successCallback(result);
      }
    },
    function(error) {
      if (typeof errorCallback === "function") {
        errorCallback(error);
      }
    },
    AppMetricaYandexSdk,
    "init",
    args
  );
};

/**
 * Reports an AppMetrica event.
 *
 * Native args mapping:
 * 0 eventName
 * 1 eventValues (optional; object/array/string/number/bool)
 */
exports.reportEvent = function(eventName, eventValues, successCallback, errorCallback) {
  const args = [asString(eventName, "")];

  if (eventValues !== undefined) {
    args.push(eventValues);
  }

  exec(successCallback, errorCallback, AppMetricaYandexSdk, "reportEvent", args);
};

/**
 * Reports a custom AppMetrica error.
 *
 * Native args mapping:
 * 0 message
 * 1 payload (optional):
 *   - groupIdentifier | groupId | group
 *   - message (fallback if arg0 is empty)
 *   - error/throwable object with optional stack fields
 */
exports.reportError = function(message, errorValues, successCallback, errorCallback) {
  const args = [asString(message, "")];

  if (errorValues !== undefined) {
    args.push(errorValues);
  }

  exec(successCallback, errorCallback, AppMetricaYandexSdk, "reportError", args);
};

/**
 * Sends buffered AppMetrica events immediately.
 *
 * Native args mapping:
 * none
 */
exports.sendEventsBuffer = function(successCallback, errorCallback) {
  exec(successCallback, errorCallback, AppMetricaYandexSdk, "sendEventsBuffer", []);
};

/**
 * Sets AppMetrica user profile ID.
 *
 * Native args mapping:
 * 0 userProfileID
 */
exports.setUserProfileID = function(userProfileID, successCallback, errorCallback) {
  const args = [asString(userProfileID, "")];
  exec(successCallback, errorCallback, AppMetricaYandexSdk, "setUserProfileID", args);
};

/**
 * Reports AppMetrica user profile attributes.
 *
 * Native args mapping:
 * 0 userProfile (object)
 */
exports.reportUserProfile = function(userProfile, successCallback, errorCallback) {
  const args = [userProfile || {}];
  exec(successCallback, errorCallback, AppMetricaYandexSdk, "reportUserProfile", args);
};

/**
 * Reports an e-commerce event.
 *
 * Native args mapping:
 * 0 ecommerceData (object)
 * 1 apiKey (optional)
 */
exports.reportEcommerce = function(ecommerceData, apiKey, successCallback, errorCallback) {
  const args = [ecommerceData || {}];

  if (typeof apiKey === "string" && apiKey.trim()) {
    args.push(apiKey);
  }

  exec(successCallback, errorCallback, AppMetricaYandexSdk, "reportEcommerce", args);
};

/**
 * Reports revenue without receipt validation.
 *
 * Native args mapping:
 * 0 revenueInJson (object)
 * 1 apiKey (optional)
 */
exports.reportRevenue = function(revenueInJson, apiKey, successCallback, errorCallback) {
  const args = [revenueInJson || {}];

  if (typeof apiKey === "string" && apiKey.trim()) {
    args.push(apiKey);
  }

  exec(successCallback, errorCallback, AppMetricaYandexSdk, "reportRevenue", args);
};

/**
 * Reports revenue with receipt validation.
 *
 * Native args mapping:
 * 0 revenueInJson (object)
 * 1 receiptInJson (object)
 * 2 apiKey (optional)
 */
exports.reportRevenueWithValidation = function(revenueInJson, receiptInJson, apiKey, successCallback, errorCallback) {
  const args = [revenueInJson || {}, receiptInJson || {}];

  if (typeof apiKey === "string" && apiKey.trim()) {
    args.push(apiKey);
  }

  exec(successCallback, errorCallback, AppMetricaYandexSdk, "reportRevenueWithValidation", args);
};

/**
 * Reports a single AppLovin MAX ad impression as AppMetrica ad revenue.
 *
 * Maps the adInfo object produced by the AppLovin MAX Cordova plugin
 * ({ adUnitId, creativeId, networkName, placement, revenue }) onto
 * reportAdRevenue. AppLovin MAX reports revenue in USD, so currency is
 * always "USD".
 *
 * Native args mapping (via reportAdRevenue):
 * 0 adRevenueInJson (object)
 * 1 apiKey (optional)
 */
exports.reportAppLovinMaxAdRevenue = function(adInfo, apiKey, successCallback, errorCallback) {
  const payload = appLovinAdRevenueFromAdInfo(adInfo, "");
  if (!payload) {
    if (typeof errorCallback === "function") {
      errorCallback("reportAppLovinMaxAdRevenue requires adInfo.revenue to be a positive number.");
    }
    return;
  }
  exports.reportAdRevenue(payload, apiKey, successCallback, errorCallback);
};

// ---------------------------------------------------------------------------
// Automatic AppLovin MAX ad revenue reporting.
// Pure-JS hook (no native args): subscribes to the AppLovin MAX Cordova
// plugin's revenue-bearing window events and forwards every impression to
// AppMetrica via reportAdRevenue (main API key), exactly like the IAP hook
// below does for purchases.
//
// The AppLovin MAX Cordova plugin bridge in this workspace (v2.1.0) has no
// MaxAdRevenueListener - the adInfo carried by its window events is:
//   { adUnitId, creativeId, networkName, placement, revenue }
// and MAX pays revenue at impression time. For interstitials and rewarded
// ads that moment is the Displayed event; banners/MREC have no impression
// event in this bridge, so their auto-refresh revenue is only captured
// when a bridge version that fires On*AdRevenuePaidEvent is used - the
// hook pre-attaches those listeners regardless.
// ---------------------------------------------------------------------------

let appLovinMaxAdRevenueReportingActive = false;

// dedupe key -> ms of the last report; the same impression can surface
// through more than one subscribed event (e.g. a Displayed event plus a
// future On*AdRevenuePaidEvent from a newer bridge version).
let appLovinMaxAdRevenueReported = {};

const APPLOVIN_MAX_AD_REVENUE_DEDUPE_WINDOW_MS = 15000;
const APPLOVIN_MAX_AD_REVENUE_PRUNE_AFTER_MS = 60000;

const APPLOVIN_MAX_AD_REVENUE_EVENTS = [
  "OnAdRevenuePaidEvent",            // bridges exposing MaxAdRevenueListener
  "OnBannerAdRevenuePaidEvent",
  "OnMRecAdRevenuePaidEvent",
  "OnInterstitialAdRevenuePaidEvent",
  "OnRewardedAdRevenuePaidEvent",
  "OnAppOpenAdRevenuePaidEvent",
  "OnNativeAdRevenuePaidEvent",
  "OnInterstitialDisplayedEvent",    // v2.1.0 bridge: fullscreen impression moment
  "OnRewardedAdDisplayedEvent"
];

function getAppLovinMaxBridge() {
  if (typeof window === "undefined") {
    return undefined;
  }
  return window.applovin || window.AppLovinMAX || undefined;
}

function appLovinAdTypeFromEventName(eventName) {
  const name = String(eventName || "");
  if (name.indexOf("Banner") !== -1) {
    return "BANNER";
  }
  if (name.indexOf("MRec") !== -1) {
    return "MREC";
  }
  if (name.indexOf("Interstitial") !== -1) {
    return "INTERSTITIAL";
  }
  if (name.indexOf("Rewarded") !== -1) {
    return "REWARDED";
  }
  if (name.indexOf("AppOpen") !== -1) {
    return "APP_OPEN";
  }
  if (name.indexOf("Native") !== -1) {
    return "NATIVE";
  }
  return "";
}

function appLovinAdRevenueFromAdInfo(adInfo, adType) {
  const info = adInfo || {};
  const revenue = Number(info.revenue);
  if (!Number.isFinite(revenue) || revenue <= 0) {
    return null;
  }

  const payload = {
    amount: revenue,
    currency: "USD",
    adNetwork: typeof info.networkName === "string" ? info.networkName : "",
    adUnitId: typeof info.adUnitId === "string" ? info.adUnitId : "",
    adPlacementName: typeof info.placement === "string" ? info.placement : ""
  };

  if (adType) {
    payload.adType = adType;
  }
  if (typeof info.creativeId === "string" && info.creativeId.length > 0) {
    payload.payload = { creativeId: info.creativeId };
  }

  return payload;
}

function appLovinMaxAdRevenueReportKey(payload) {
  // placement is part of the key: two impressions of the same unit + network
  // + amount on DIFFERENT placements must both be reported.
  return [payload.adType || "", payload.adUnitId, payload.adNetwork, payload.adPlacementName || "", String(payload.amount)].join("|");
}

function reportAppLovinAdRevenueEvent(eventName, adInfo) {
  const payload = appLovinAdRevenueFromAdInfo(adInfo, appLovinAdTypeFromEventName(eventName));
  if (!payload) {
    return;
  }

  const now = Date.now();
  const key = appLovinMaxAdRevenueReportKey(payload);
  const lastReported = appLovinMaxAdRevenueReported[key];
  if (lastReported !== undefined && (now - lastReported) < APPLOVIN_MAX_AD_REVENUE_DEDUPE_WINDOW_MS) {
    return; // same impression surfaced through a second event - report once
  }

  for (const existingKey in appLovinMaxAdRevenueReported) {
    if ((now - appLovinMaxAdRevenueReported[existingKey]) > APPLOVIN_MAX_AD_REVENUE_PRUNE_AFTER_MS) {
      delete appLovinMaxAdRevenueReported[existingKey];
    }
  }
  appLovinMaxAdRevenueReported[key] = now;

  exports.reportAdRevenue(payload, "", noop, reportRevenueErrorLogger);
}

/**
 * Activates automatic AppLovin MAX ad revenue reporting.
 *
 * Pure-JS hook - call it once, at any time: it only subscribes window
 * event listeners, so it may run before or after the AppLovin MAX SDK is
 * initialized. Requires the AppLovin MAX Cordova plugin to be loaded
 * (window.applovin / window.AppLovinMAX). Calling it again while already
 * active is a no-op and reports success.
 *
 * Event surface:
 *  - OnInterstitialDisplayedEvent / OnRewardedAdDisplayedEvent - the
 *    AppLovin MAX Cordova v2.1.0 bridge's impression events; MAX pays
 *    revenue for those formats at display time.
 *  - OnAdRevenuePaidEvent / On<Format>AdRevenuePaidEvent - pre-attached
 *    for bridge versions that expose MaxAdRevenueListener (banner/MREC
 *    auto-refresh impressions are only visible through these).
 * The same impression surfacing through more than one of those events is
 * reported once; events with a missing or non-positive revenue are
 * ignored.
 *
 * Native args mapping:
 * none (each impression is forwarded through reportAdRevenue)
 */
exports.activateAppLovinMaxAdRevenueReporting = function(successCallback, errorCallback) {
  if (appLovinMaxAdRevenueReportingActive) {
    if (typeof successCallback === "function") {
      successCallback("AppLovin MAX ad revenue reporting already active");
    }
    return;
  }

  if (typeof window === "undefined" || typeof window.addEventListener !== "function") {
    if (typeof errorCallback === "function") {
      errorCallback("activateAppLovinMaxAdRevenueReporting requires a browser environment (window.addEventListener).");
    }
    return;
  }

  if (!getAppLovinMaxBridge()) {
    if (typeof errorCallback === "function") {
      errorCallback("activateAppLovinMaxAdRevenueReporting requires the AppLovin MAX Cordova plugin (window.applovin / window.AppLovinMAX) to be loaded.");
    }
    return;
  }

  for (const eventName of APPLOVIN_MAX_AD_REVENUE_EVENTS) {
    window.addEventListener(eventName, function(adInfo) {
      reportAppLovinAdRevenueEvent(eventName, adInfo);
    });
  }

  appLovinMaxAdRevenueReportingActive = true;
  if (typeof successCallback === "function") {
    successCallback("AppLovin MAX ad revenue reporting activated");
  }
};

// ---------------------------------------------------------------------------
// Automatic IAP revenue reporting via cordova-plugin-purchase.
// Pure-JS hook: no native code involved - it reuses reportRevenue and
// reportRevenueWithValidation above with the exact field mapping the
// cordova-plugin-purchase -> Mobile IAP (Pro) flow produces:
//   Android: transaction.nativePurchase.receipt   -> receipt.data
//            transaction.nativePurchase.signature -> receipt.signature
//            product.pricing (priceMicros/currency) -> price fields
//   iOS:     adapter.refreshReceipt().appStoreReceipt -> receipt.data
//            transaction.transactionId -> revenue.transactionID
//            product.pricing (priceMicros/currency) -> price fields
//            (v13 Apple transactions carry no amountMicros/currency)
// ---------------------------------------------------------------------------

let paymentRevenueReportingActive = false;

// Fresh-purchase gate vs. restore re-approvals (iOS re-fires `approved` for
// restored transactions): a transaction older than this window at finish time
// is treated as restored and is NOT reported again as new revenue.
const PAYMENT_REVENUE_APPROVED_WINDOW_MS = 7 * 24 * 60 * 60 * 1000;

// transactionId -> purchaseTime (ms since epoch) or null when unknown.
let paymentRevenueApprovedTransactions = {};
// transactionId -> true (each finished transaction is reported at most once).
let paymentRevenueReportedTransactions = {};

function noop() {
}

function reportRevenueErrorLogger(error) {
  try {
    console.warn("[AppMetricaYandexSdk] revenue report failed:", error);
  } catch (ignore) {
  }
}

function getPurchaseNamespace() {
  return typeof window !== "undefined" ? window.CdvPurchase : undefined;
}

function getPurchaseStore() {
  const cdv = getPurchaseNamespace();
  return cdv ? cdv.store : undefined;
}

function purchaseTimeOf(transaction) {
  if (transaction && transaction.purchaseDate) {
    const time = transaction.purchaseDate.getTime
      ? transaction.purchaseDate.getTime()
      : Number(transaction.purchaseDate);
    if (Number.isFinite(time)) {
      return time;
    }
  }
  return null;
}

function rememberApprovedTransaction(transaction) {
  if (transaction && transaction.transactionId) {
    paymentRevenueApprovedTransactions[transaction.transactionId] = purchaseTimeOf(transaction);
  }
}

function isApplePlatform() {
  return typeof cordova !== "undefined" && cordova.platformId === "ios";
}

function appleAppStoreAdapterId() {
  const cdv = typeof window !== "undefined" ? window.CdvPurchase : undefined;
  if (cdv && cdv.Platform && cdv.Platform.APPLE_APPSTORE) {
    return cdv.Platform.APPLE_APPSTORE;
  }
  return "ios-appstore";
}

function paymentRevenueFromTransaction(product, transaction) {
  const pricing = (product && product.pricing) || {};
  const nativePurchase = (transaction && transaction.nativePurchase) || {};
  const productRef = (transaction && Array.isArray(transaction.products) && transaction.products.length > 0)
    ? transaction.products[0]
    : null;

  const revenue = {
    // Prefer the specific product this iteration is reporting (multi-product
    // transactions carry several ids); fall back to products[0]/native data.
    productID: (product && product.id) || (productRef && productRef.id) || nativePurchase.productId || "",
    quantity: Math.max(1, Math.floor(asNumber(nativePurchase.quantity, asNumber(transaction.quantity, 1))))
  };

  // Transaction-level price is only set by some adapters (Braintree, IapticJS,
  // test). The Apple AppStore adapter in v13 does NOT set amountMicros/currency
  // on transactions - on iOS the product-level pricing below is the effective
  // price source.
  if (transaction.amountMicros != null && transaction.currency) {
    revenue.priceMicros = Math.floor(asNumber(transaction.amountMicros, 0));
    revenue.currency = transaction.currency;
  } else if (pricing.priceMicros != null && pricing.currency) {
    revenue.priceMicros = Math.floor(asNumber(pricing.priceMicros, 0));
    revenue.currency = pricing.currency;
  } else {
    // Last resort: decimal price object. NOTE pricing.price is a LOCALIZED
    // string (e.g. "$2.99") in cordova-plugin-purchase - only use it when it
    // parses to a finite number; otherwise return null so the caller skips
    // the report instead of emitting a corrupt event both natives reject.
    const priceAmount = pricing.price != null ? Number(pricing.price) : NaN;
    if (!Number.isFinite(priceAmount)) {
      return null;
    }
    revenue.price = {
      amount: priceAmount,
      currency: pricing.currency || ""
    };
  }

  return revenue;
}

function reportFinishedPurchaseTransaction(transaction) {
  const store = getPurchaseStore();
  if (!store) {
    return;
  }

  // Gate 1: only transactions approved in this session count as new revenue.
  // Restored purchases re-fire `finished` (and on iOS even `approved`), which
  // would otherwise inflate AppMetrica revenue with re-reported old purchases.
  const transactionId = transaction && transaction.transactionId;
  if (!transactionId || paymentRevenueReportedTransactions[transactionId]) {
    return;
  }
  if (paymentRevenueApprovedTransactions[transactionId] === undefined) {
    return;
  }

  // Gate 2: freshness - a re-approved transaction from a restore carries an
  // old purchaseDate, unlike a purchase made right now.
  const purchasedAt = paymentRevenueApprovedTransactions[transactionId];
  if (purchasedAt !== null && (Date.now() - purchasedAt) > PAYMENT_REVENUE_APPROVED_WINDOW_MS) {
    return;
  }

  paymentRevenueReportedTransactions[transactionId] = true;
  delete paymentRevenueApprovedTransactions[transactionId]; // prune: reported once, keep maps bounded

  const products = (transaction && Array.isArray(transaction.products)) ? transaction.products : [];
  products.forEach(function(productRef) {
    const product = (productRef && productRef.id) ? store.get(productRef.id) : undefined;
    if (!product) {
      return;
    }

    const revenue = paymentRevenueFromTransaction(product, transaction);
    if (!revenue) {
      reportRevenueErrorLogger("No usable price for product " + (productRef && productRef.id ? productRef.id : "(unknown)") + " - skipping its IAP revenue report.");
      return;
    }

    if (isApplePlatform()) {
      const adapter = typeof store.getAdapter === "function" ? store.getAdapter(appleAppStoreAdapterId()) : undefined;
      if (!adapter || typeof adapter.refreshReceipt !== "function") {
        exports.reportRevenue(revenue, "", noop, reportRevenueErrorLogger);
        return;
      }

      adapter.refreshReceipt().then(function(appReceipt) {
        if (appReceipt && appReceipt.isError) {
          exports.reportRevenue(revenue, "", noop, reportRevenueErrorLogger);
          return;
        }
        const receiptData = (appReceipt && appReceipt.appStoreReceipt) || "";
        if (transaction.transactionId) {
          revenue.transactionID = transaction.transactionId;
        }
        if (receiptData) {
          exports.reportRevenueWithValidation(revenue, { data: receiptData }, "", noop, reportRevenueErrorLogger);
        } else {
          exports.reportRevenue(revenue, "", noop, reportRevenueErrorLogger);
        }
      }).catch(function() {
        exports.reportRevenue(revenue, "", noop, reportRevenueErrorLogger);
      });
      return;
    }

    // Android (Google Play): receipt.data = originalJson, receipt.signature = Play signature.
    const nativePurchase = transaction.nativePurchase || {};
    const receipt = {
      data: nativePurchase.receipt || "",
      signature: nativePurchase.signature || ""
    };

    if (receipt.data && receipt.signature) {
      exports.reportRevenueWithValidation(revenue, receipt, "", noop, reportRevenueErrorLogger);
    } else {
      exports.reportRevenue(revenue, "", noop, reportRevenueErrorLogger);
    }
  });
}

/**
 * Activates automatic IAP revenue reporting via cordova-plugin-purchase.
 *
 * Hooks CdvPurchase.store.when().finished(transaction) and reports each
 * finished product to AppMetrica:
 *  - receipt validation is used whenever the platform provides the required
 *    fields (Android: nativePurchase.receipt + .signature; iOS: refreshed
 *    appStoreReceipt + transaction.transactionId);
 *  - otherwise a plain reportRevenue fallback keeps the event flowing.
 *  - products with no usable price (no priceMicros/currency and a
 *    non-numeric localized pricing.price) are skipped with a warning
 *    instead of reporting a corrupt price.
 *
 * Anti-duplicate gating:
 *  - only transactions approved in this session are reported (restored
 *    purchases re-fire `finished` - and on iOS even `approved` - but must
 *    not be counted as new revenue);
 *  - approved transactions older than 7 days at finish time are skipped
 *    (catches iOS restore re-approvals carrying an old purchaseDate);
 *  - each transaction is reported at most once.
 *
 * Pure-JS hook - call it once, at any time: the store reference is resolved
 * lazily and listeners attach to the store singleton, so activating before or
 * after CdvPurchase.store.initialize() both work (already approved-but-unfinished
 * transactions are seeded on activation). Calling it again while active is a no-op.
 *
 * Native args mapping:
 * none
 */
exports.activatePaymentRevenueReporting = function(successCallback, errorCallback) {
  if (paymentRevenueReportingActive) {
    if (typeof successCallback === "function") {
      successCallback("payment revenue reporting already active");
    }
    return;
  }

  const store = getPurchaseStore();
  if (!store) {
    if (typeof errorCallback === "function") {
      errorCallback("activatePaymentRevenueReporting requires window.CdvPurchase.store (cordova-plugin-purchase) to be loaded.");
    }
    return;
  }
  if (typeof store.when !== "function") {
    if (typeof errorCallback === "function") {
      errorCallback("activatePaymentRevenueReporting requires cordova-plugin-purchase v13+ (store.when).");
    }
    return;
  }

  // Track newly approved purchases so `finished` can distinguish fresh
  // purchases from restored ones (see reportFinishedPurchaseTransaction).
  store.when().approved(function(transaction) {
    rememberApprovedTransaction(transaction);
  });

  // Late-activation support: seed from transactions already approved before
  // this hook was installed. Stale restored entries carry old purchaseDates
  // and are filtered out again at finish time.
  const approvedState = (function() {
    const cdv = getPurchaseNamespace();
    return (cdv && cdv.TransactionState) ? cdv.TransactionState.APPROVED : "approved";
  })();
  if (store.localTransactions && typeof store.localTransactions.forEach === "function") {
    store.localTransactions.forEach(function(tx) {
      if (tx && tx.state === approvedState) {
        rememberApprovedTransaction(tx);
      }
    });
  }

  store.when().finished(function(transaction) {
    reportFinishedPurchaseTransaction(transaction);
  });

  paymentRevenueReportingActive = true;
  if (typeof successCallback === "function") {
    successCallback("payment revenue reporting activated");
  }
};

/**
 * Reports ad revenue.
 *
 * Native args mapping:
 * 0 adRevenueInJson (object)
 * 1 apiKey (optional)
 */
exports.reportAdRevenue = function(adRevenueInJson, apiKey, successCallback, errorCallback) {
  const args = [adRevenueInJson || {}];

  if (typeof apiKey === "string" && apiKey.trim()) {
    args.push(apiKey);
  }

  exec(successCallback, errorCallback, AppMetricaYandexSdk, "reportAdRevenue", args);
};

/**
 * Requests deferred deeplink.
 *
 * Native args mapping:
 * none
 *
 * Fires window events on result (via cordova.fireWindowEvent):
 *
 * onAppMetricaDeferredDeeplinkLoaded
 *   { deeplink: string }  - fired when the deferred deeplink URL is resolved.
 *
 * onAppMetricaDeferredDeeplinkError
 *   { description: string, referrer?: string }  - fired when the request fails.
 */
exports.requestDeferredDeeplink = function(successCallback, errorCallback) {
  exec(successCallback, errorCallback, AppMetricaYandexSdk, "requestDeferredDeeplink", []);
};

/**
 * Requests deferred deeplink parameters.
 *
 * Native args mapping:
 * none
 *
 * Fires window events on result (via cordova.fireWindowEvent):
 *
 * onAppMetricaDeferredDeeplinkParametersLoaded
 *   { parameters: object }  - fired when the parameters map is resolved.
 *
 * onAppMetricaDeferredDeeplinkParametersError
 *   { description: string, referrer?: string }  - fired when the request fails.
 */
exports.requestDeferredDeeplinkParameters = function(successCallback, errorCallback) {
  exec(successCallback, errorCallback, AppMetricaYandexSdk, "requestDeferredDeeplinkParameters", []);
};

/**
 * Enables or disables AppMetrica data sending.
 *
 * Native args mapping:
 * 0 isEnabled
 */
exports.setDataSendingEnabled = function(isEnabled, successCallback, errorCallback) {
  const args = [asBoolean(isEnabled, true)];
  exec(successCallback, errorCallback, AppMetricaYandexSdk, "setDataSendingEnabled", args);
};

/**
 * Enables or disables AppMetrica location tracking at runtime.
 *
 * Native args mapping:
 * 0 isEnabled
 */
exports.setLocationTrackingEnabled = function(isEnabled, successCallback, errorCallback) {
  const args = [asBoolean(isEnabled, true)];
  exec(successCallback, errorCallback, AppMetricaYandexSdk, "setLocationTrackingEnabled", args);
};

/**
 * Sets a custom device location, overriding automatic detection.
 * Pass isReset = true to clear the custom location and return to auto-detection.
 * A null/undefined latitude is also treated as a reset for backwards compatibility.
 *
 * Native args mapping:
 * 0 latitude (number, or null when isReset is true)
 * 1 longitude (number, or null when isReset is true)
 * 2 isReset (boolean)
 */
exports.setCustomLocation = function(latitude, longitude, isReset = false, successCallback, errorCallback) {
  const shouldReset = asBoolean(isReset, false) || latitude == null;
  const args = [
    shouldReset ? null : asNumber(latitude, 0),
    shouldReset ? null : asNumber(longitude, 0),
    shouldReset
  ];

  exec(successCallback, errorCallback, AppMetricaYandexSdk, "setCustomLocation", args);
};

/**
 * Resumes a session for the main API key (manual session tracking).
 * Only needed if sessionsAutoTracking is disabled at init.
 *
 * Native args mapping:
 * none
 */
exports.resumeSession = function(successCallback, errorCallback) {
  exec(successCallback, errorCallback, AppMetricaYandexSdk, "resumeSession", []);
};

/**
 * Pauses a session for the main API key (manual session tracking).
 * Only needed if sessionsAutoTracking is disabled at init.
 *
 * Native args mapping:
 * none
 */
exports.pauseSession = function(successCallback, errorCallback) {
  exec(successCallback, errorCallback, AppMetricaYandexSdk, "pauseSession", []);
};

/**
 * Requests startup params from AppMetrica.
 *
 * Native args mapping:
 * 0 requestedKeys (optional string array)
 */
exports.getStartupParams = function(requestedKeys, successCallback, errorCallback) {
  const args = Array.isArray(requestedKeys) ? [requestedKeys] : [];
  exec(successCallback, errorCallback, AppMetricaYandexSdk, "getStartupParams", args);
};

/**
 * Requests a native availability diagnostics report.
 *
 * Native args mapping:
 * none
 */
exports.getNativeAvailabilityReport = function(successCallback, errorCallback) {
  exec(successCallback, errorCallback, AppMetricaYandexSdk, "getNativeAvailabilityReport", []);
};