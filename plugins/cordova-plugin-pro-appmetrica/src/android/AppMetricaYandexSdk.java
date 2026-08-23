// Cordova plugin package
package com.chadorivirtual.chadori.mobile.appmetrica;

import io.appmetrica.analytics.AppMetrica;
import io.appmetrica.analytics.AppMetricaConfig;
import io.appmetrica.analytics.AdRevenue;
import io.appmetrica.analytics.AdType;
import io.appmetrica.analytics.Revenue;
import io.appmetrica.analytics.profile.Attribute;
import io.appmetrica.analytics.profile.GenderAttribute;
import io.appmetrica.analytics.profile.UserProfile;
import io.appmetrica.analytics.ecommerce.ECommerceEvent;
import io.appmetrica.analytics.ecommerce.ECommerceScreen;
import io.appmetrica.analytics.ecommerce.ECommercePrice;
import io.appmetrica.analytics.ecommerce.ECommerceAmount;
import io.appmetrica.analytics.ecommerce.ECommerceProduct;
import io.appmetrica.analytics.ecommerce.ECommerceReferrer;
import io.appmetrica.analytics.ecommerce.ECommerceCartItem;
import io.appmetrica.analytics.ecommerce.ECommerceOrder;
import java.math.BigDecimal;
import java.math.RoundingMode;
import java.lang.reflect.Field;
import java.lang.reflect.Method;

// Android packages
import android.util.Log;
import android.content.Context;

// Cordova required packages
import org.apache.cordova.CallbackContext;
import org.apache.cordova.CordovaInterface;
import org.apache.cordova.CordovaPlugin;
import org.apache.cordova.CordovaWebView;
//import org.apache.cordova.PluginResult;

// Java Utilities
import org.json.JSONArray;
import org.json.JSONException;
import org.json.JSONObject;
import org.json.JSONTokener;
import java.util.ArrayList;
import java.util.Currency;
import java.util.HashMap;
import java.util.Locale;
import java.util.Map;

public class AppMetricaYandexSdk extends CordovaPlugin {

	///////////////////////////////////////////////////////////////////////////////////////////////////////////////
	// Constants

	// Class name for logs.
	private static final String TAG = "AppMetricaYandexSdk";

	//** AppMetrica **//
	private static final String API_KEY = "YOUR_APPMETRICA_API_KEY";

	//** Cordova **//
	private CordovaWebView webview;

	//** Plugin **//
	private boolean isDebug = false;

	//** Events **//
	private static final String EVENT_ON_DEFERRED_DEEPLINK_LOADED = "onAppMetricaDeferredDeeplinkLoaded";
	private static final String EVENT_ON_DEFERRED_DEEPLINK_ERROR = "onAppMetricaDeferredDeeplinkError";
	private static final String EVENT_ON_DEFERRED_DEEPLINK_PARAMETERS_LOADED = "onAppMetricaDeferredDeeplinkParametersLoaded";
	private static final String EVENT_ON_DEFERRED_DEEPLINK_PARAMETERS_ERROR = "onAppMetricaDeferredDeeplinkParametersError";

	///////////////////////////////////////////////////////////////////////////////////////////////////////////////
	// Cordova Android

	@Override
	public void initialize(final CordovaInterface cordova, final CordovaWebView webView) {
		super.initialize(cordova, webView);
		this.webview = webView;
	}

	@Override
	public boolean execute(final String action, JSONArray args, final CallbackContext callbackContext) {

		final AppMetricaYandexSdk self = this;

		cordova.getActivity().runOnUiThread(() -> {

			switch (action)
			{
				case "init":
					self.init(args, callbackContext); // [apiKey(""), isLocationTracking(false), sessionTimeoutInSecs(10),
													  //  isActivityAutoTracking(true), isLoggingEnabled(false), isCrashReportingEnabled(true),
													  //  isAdvIdentifiersTracking(true), appVersion(""), isToHandleFirstActivationUpdate(false), handleFirstActivationAsUpdate(false),
													  //  isWithDataSendingEnabled(true),
													  // --- Obscure implementations ---
													  //  isNativeCrashReportingEnabled(true)]
													  // --- Plugin implementations ---
													  //  isDebugMode(false),
													  // --- Additional implementations ---
													  //  customLocation(null | { latitude, longitude })]
					break;
				case "reportEvent":
					self.reportEvent(args, callbackContext); // [eventName(""), eventValues({})]
					break;
				case "reportError":
					self.reportError(args, callbackContext); // [eventName(""), eventValues({})]
					break;
				case "sendEventsBuffer":
					self.sendEventsBuffer(args, callbackContext); // []
					break;
				case "setUserProfileID":
					self.setUserProfileID(args, callbackContext); // [userProfileID("")]
					break;
				case "reportUserProfile":
					self.reportUserProfile(args, callbackContext); // [userProfile({})]
					break;
				case "reportEcommerce":
					self.reportEcommerce(args, callbackContext); // [ecommerceData({}), apiKey("")]
					break;
				case "reportRevenue":
					self.reportRevenue(args, callbackContext); // [revenueInJson({}), apiKey("")]
					break;
				case "reportRevenueWithValidation":
					self.reportRevenueWithValidation(args, callbackContext); // [revenueInJson({}), receiptInJson({}), apiKey("")]
					break;
				case "reportAdRevenue":
					self.reportAdRevenue(args, callbackContext); // [adRevenueInJson({}), apiKey("")]
					break;
				case "requestDeferredDeeplink":
					self.requestDeferredDeeplink(args, callbackContext); // []
					break;
				case "requestDeferredDeeplinkParameters":
					self.requestDeferredDeeplinkParameters(args, callbackContext); // []
					break;
				case "setDataSendingEnabled":
					self.setDataSendingEnabled(args, callbackContext); // [isEnabled(true)]
					break;
				case "setLocationTrackingEnabled":
					self.setLocationTrackingEnabled(args, callbackContext); // [isEnabled(true)]
					break;
				case "setCustomLocation":
					self.setCustomLocation(args, callbackContext); // [latitude, longitude, isReset(boolean)]
					break;
				case "resumeSession":
					self.resumeSession(args, callbackContext); // []
					break;
				case "pauseSession":
					self.pauseSession(args, callbackContext); // []
					break;
				case "getStartupParams":
					self.getStartupParams(args, callbackContext); // []
					break;
				case "getNativeAvailabilityReport":
					self.getNativeAvailabilityReport(args, callbackContext); // []
					break;
				default:
					callbackContext.error("\"" + action + "\" is not a recognized \"[AppMetrica SDK]\" method.");
			}
		});

		return true;
	}

	///////////////////////////////////////////////////////////////////////////////////////////////////////////////
	// Listeners

	@Override
	public void onResume(final boolean multitasking) {
		super.onResume(multitasking);
	}

	@Override
	public void onPause(final boolean multitasking) {
		super.onPause(multitasking);
	}

	///////////////////////////////////////////////////////////////////////////////////////////////////////////////
	//----------------------------------------> CORDOVA METHODS <------------------------------------------------//
	///////////////////////////////////////////////////////////////////////////////////////////////////////////////

	///////////////////////////////////////////////////////////////////////////////////////////////////////////////
	// ---> init
	///////////////////////////////////////////////////////////////////////////////////////////////////////////////

	private void init(final JSONArray args, final CallbackContext callbackContext) {
		if (this.isDebug) {
			Log.d(TAG, "AppMetricaYandexSdk init called with args: " + (args != null ? args.toString() : "null"));
		}

		final String appMetricaApiKey = getStringArg(args, 0, API_KEY);
		final boolean isLocationTracking = getBooleanArg(args, 1, false);
		final int sessionTimeoutInSecs = getIntArg(args, 2, 10);
		final boolean isActivityAutoTracking = getBooleanArg(args, 3, true);
		final boolean isLoggingEnabled = getBooleanArg(args, 4, false);
		final boolean isCrashReportingEnabled = getBooleanArg(args, 5, true);
		final boolean isAdvIdentifiersTracking = getBooleanArg(args, 6, true);
		final String appVersion = getStringArg(args, 7, "");
		final boolean isToHandleFirstActivationUpdate = getBooleanArg(args, 8, false);
		final boolean handleFirstActivationAsUpdate = getBooleanArg(args, 9, false);
		final boolean isWithDataSendingEnabled = getBooleanArg(args, 10, true);
		final boolean isNativeCrashReportingEnabled = getBooleanArg(args, 11, true);

		final boolean isDebugMode = getBooleanArg(args, 12, false);
		this.isDebug = isDebugMode;

		try {
			AppMetricaConfig.Builder configBuilder = AppMetricaConfig.newConfigBuilder(appMetricaApiKey)
					.withLocationTracking(isLocationTracking)
					.withSessionTimeout(Math.max(0, sessionTimeoutInSecs))
					.withSessionsAutoTrackingEnabled(isActivityAutoTracking)
					.withCrashReporting(isCrashReportingEnabled)
					.withAdvIdentifiersTracking(isAdvIdentifiersTracking);

			if (isLoggingEnabled) {
				try {
					java.lang.reflect.Method m = configBuilder.getClass().getMethod("withLogs");
					m.invoke(configBuilder);
				} catch (NoSuchMethodException e) {
					Log.w(TAG, "init: withLogs() not found in this AppMetrica SDK version; logging not enabled via config.");
				}
			}

			if (!appVersion.isEmpty()) {
				configBuilder.withAppVersion(appVersion);
			}

			configBuilder.withDataSendingEnabled(isWithDataSendingEnabled);

			// Native crash reporting is enabled by default; only call the builder
			// to explicitly disable it, since method availability varies by SDK version.
			if (!isNativeCrashReportingEnabled) {
				try {
					java.lang.reflect.Method m = configBuilder.getClass().getMethod("withNativeCrashReporting", boolean.class);
					m.invoke(configBuilder, false);
				} catch (NoSuchMethodException e) {
					Log.w(TAG, "init: withNativeCrashReporting(boolean) not found; native crash reporting cannot be disabled via config.");
				}
			}

			// Init-time custom location (index 13): { latitude: number, longitude: number }
			final JSONObject customLocationJson = args != null && args.length() > 13 ? args.optJSONObject(13) : null;
			if (customLocationJson != null) {
				double initLat = customLocationJson.optDouble("latitude", Double.NaN);
				double initLon = customLocationJson.optDouble("longitude", Double.NaN);
				if (!Double.isNaN(initLat) && !Double.isNaN(initLon)) {
					android.location.Location initLocation = new android.location.Location("");
					initLocation.setLatitude(initLat);
					initLocation.setLongitude(initLon);
					configBuilder.withLocation(initLocation);
				}
			}

			if (isToHandleFirstActivationUpdate) {
				configBuilder.handleFirstActivationAsUpdate(handleFirstActivationAsUpdate);
			}

			final AppMetricaConfig config = configBuilder.build();
			AppMetrica.activate(cordova.getActivity().getApplicationContext(), config);

			// Automatic tracking of user activity, enabled by default (isActivityAutoTracking).
			// Docs: call AppMetrica.enableActivityAutoTracking(application) after activation.
			if (isActivityAutoTracking) {
				AppMetrica.enableActivityAutoTracking(cordova.getActivity().getApplication());
			}

			if (this.isDebug) {
				Log.d(TAG, "AppMetrica config built: " + config.toString());
			}

			callbackContext.success("AppMetricaYandexSdk initialized successfully.");

		} catch (Exception e) {
			Log.e(TAG, "AppMetricaYandexSdk init failed", e);
			callbackContext.error("AppMetricaYandexSdk init: Critical error - " + e.getMessage());
		}
	}
	
	///////////////////////////////////////////////////////////////////////////////////////////////////////////////
	// ---> reportEvent
	///////////////////////////////////////////////////////////////////////////////////////////////////////////////
	
	private void reportEvent(final JSONArray args, final CallbackContext callbackContext) {
		try {
			if (this.isDebug) {
				Log.d(TAG, "reportEvent received: " + (args != null ? args.toString() : "null"));
			}

			final String eventName = args != null ? args.optString(0, "") : "";

			if (eventName == null || eventName.trim().isEmpty()) {
				if (this.isDebug) {
					Log.w(TAG, "reportEvent rejected: eventName is empty");
				}
				callbackContext.error("reportEvent requires eventName at args[0].");
				return;
			}

			final Object eventValues = args != null && args.length() > 1 ? args.opt(1) : null;

			final String sentName;
			final String sentAttributes;

			if (eventValues == null || JSONObject.NULL.equals(eventValues)) {
				AppMetrica.reportEvent(eventName);
				sentName = eventName;
				sentAttributes = "(none)";
			} else if (eventValues instanceof JSONObject || eventValues instanceof JSONArray) {
				final String valuesString = String.valueOf(eventValues);
				AppMetrica.reportEvent(eventName, valuesString);
				sentName = eventName;
				sentAttributes = valuesString;
			} else {
				final String valueAsString = String.valueOf(eventValues);
				if (valueAsString.trim().isEmpty()) {
					AppMetrica.reportEvent(eventName);
					sentName = eventName;
					sentAttributes = "(none)";
				} else {
					AppMetrica.reportEvent(eventName, valueAsString);
					sentName = eventName;
					sentAttributes = valueAsString;
				}
			}

			if (this.isDebug) {
				Log.d(TAG, "reportEvent sent: " + sentName + ", attributes=" + sentAttributes);
			}

			callbackContext.success();
		} catch (Exception e) {
			Log.e(TAG, "reportEvent failed", e);
			callbackContext.error("reportEvent failed: " + e.getMessage());
		}
	}

	///////////////////////////////////////////////////////////////////////////////////////////////////////////////
	// ---> reportError
	///////////////////////////////////////////////////////////////////////////////////////////////////////////////

	private void reportError(final JSONArray args, final CallbackContext callbackContext) {
		try {
			if (this.isDebug) {
				Log.d(TAG, "reportError received: " + (args != null ? args.toString() : "null"));
			}

			String message = args != null ? args.optString(0, "") : "";
			JSONObject payload = args != null && args.length() > 1 ? args.optJSONObject(1) : null;

			String groupIdentifier = "";
			Throwable throwable = null;

			if (payload != null) {
				groupIdentifier = getFirstString(payload, "groupIdentifier", "groupId", "group");

				if (message == null || message.trim().isEmpty()) {
					message = getFirstString(payload, "message", "eventName");
				}

				throwable = buildThrowableFromPayload(payload, message);
			}

			if (message == null || message.trim().isEmpty()) {
				if (this.isDebug) {
					Log.w(TAG, "reportError rejected: message is empty");
				}
				callbackContext.error("reportError requires message at args[0] or payload.message.");
				return;
			}

			final String sentMessage;
			final String sentGroupIdentifier;
			final boolean sentHasThrowable;

			if (groupIdentifier != null && !groupIdentifier.trim().isEmpty()) {
				if (throwable != null) {
					AppMetrica.reportError(groupIdentifier, message, throwable);
				} else {
					AppMetrica.reportError(groupIdentifier, message);
				}
				sentMessage = message;
				sentGroupIdentifier = groupIdentifier;
				sentHasThrowable = (throwable != null);
			} else {
				if (throwable == null) {
					throwable = new Throwable(message);
				}
				AppMetrica.reportError(message, throwable);
				sentMessage = message;
				sentGroupIdentifier = "(none)";
				sentHasThrowable = true;
			}

			if (this.isDebug) {
				Log.d(TAG, "reportError sent: message=" + sentMessage + ", groupIdentifier=" 
					+ sentGroupIdentifier + ", hasThrowable=" + sentHasThrowable);
			}

			callbackContext.success();
		} catch (Exception e) {
			Log.e(TAG, "reportError failed", e);
			callbackContext.error("reportError failed: " + e.getMessage());
		}
	}

	///////////////////////////////////////////////////////////////////////////////////////////////////////////////
	// ---> sendEventsBuffer
	///////////////////////////////////////////////////////////////////////////////////////////////////////////////
	
	private void sendEventsBuffer(final JSONArray args, final CallbackContext callbackContext) {
		try {
			if (this.isDebug) {
				Log.d(TAG, "sendEventsBuffer called");
			}

			AppMetrica.sendEventsBuffer();
			callbackContext.success();
		} catch (Exception e) {
			Log.e(TAG, "sendEventsBuffer failed", e);
			callbackContext.error("sendEventsBuffer failed: " + e.getMessage());
		}
	}

	///////////////////////////////////////////////////////////////////////////////////////////////////////////////
	// ---> setUserProfileID
	///////////////////////////////////////////////////////////////////////////////////////////////////////////////
	
	private void setUserProfileID(final JSONArray args, final CallbackContext callbackContext) {
		try {
			if (this.isDebug) {
				Log.d(TAG, "setUserProfileID received: " + (args != null ? args.toString() : "null"));
			}

			final String userProfileID = args != null ? args.optString(0, "") : "";

			if (userProfileID == null || userProfileID.trim().isEmpty()) {
				if (this.isDebug) {
					Log.w(TAG, "setUserProfileID rejected: userProfileID is empty");
				}
				callbackContext.error("setUserProfileID requires a non-empty value at args[0].");
				return;
			}

			AppMetrica.setUserProfileID(userProfileID);

			if (this.isDebug) {
				Log.d(TAG, "setUserProfileID sent: " + userProfileID);
			}

			callbackContext.success();
		} catch (Exception e) {
			Log.e(TAG, "setUserProfileID failed", e);
			callbackContext.error("setUserProfileID failed: " + e.getMessage());
		}
	}

	///////////////////////////////////////////////////////////////////////////////////////////////////////////////
	// ---> reportUserProfile
	///////////////////////////////////////////////////////////////////////////////////////////////////////////////

	private void reportUserProfile(final JSONArray args, final CallbackContext callbackContext) {
		try {
			if (this.isDebug) {
				Log.d(TAG, "reportUserProfile received: " + (args != null ? args.toString() : "null"));
			}

			final JSONObject payload = args != null ? args.optJSONObject(0) : null;
			if (payload == null) {
				if (this.isDebug) {
					Log.w(TAG, "reportUserProfile rejected: payload is null");
				}
				callbackContext.error("reportUserProfile requires a JSON object at args[0].");
				return;
			}

			UserProfile.Builder builder = UserProfile.newBuilder();

			if (payload.has("name") && !payload.isNull("name")) {
				builder.apply(Attribute.name().withValue(payload.optString("name")));
			}

			if (payload.has("gender") && !payload.isNull("gender")) {
				String genderRaw = payload.optString("gender", "").trim().toLowerCase();
				switch (genderRaw) {
					case "male":
						builder.apply(Attribute.gender().withValue(GenderAttribute.Gender.MALE));
						break;
					case "female":
						builder.apply(Attribute.gender().withValue(GenderAttribute.Gender.FEMALE));
						break;
					case "other":
						builder.apply(Attribute.gender().withValue(GenderAttribute.Gender.OTHER));
						break;
					default:
						Log.w(TAG, "reportUserProfile: unsupported gender value: " + genderRaw);
				}
			}

			int age = -1;
			if (payload.has("birthDateAge") && !payload.isNull("birthDateAge")) {
				age = payload.optInt("birthDateAge", -1);
			} else {
				JSONObject birthDate = payload.optJSONObject("birthDate");
				if (birthDate != null) {
					age = birthDate.optInt("age", -1);
				}
			}
			if (age >= 0) {
				builder.apply(Attribute.birthDate().withAge(age));
			}

			if (payload.has("notificationsEnabled") && !payload.isNull("notificationsEnabled")) {
				builder.apply(Attribute.notificationsEnabled().withValue(payload.optBoolean("notificationsEnabled")));
			}

			JSONObject customStrings = payload.optJSONObject("customString");
			if (customStrings != null) {
				JSONArray keys = customStrings.names();
				if (keys != null) {
					for (int i = 0; i < keys.length(); i++) {
						String key = keys.optString(i, null);
						if (key == null || customStrings.isNull(key)) {
							continue;
						}
						builder.apply(Attribute.customString(key).withValue(customStrings.optString(key, "")));
					}
				}
			}

			JSONObject customNumbers = payload.optJSONObject("customNumber");
			if (customNumbers != null) {
				JSONArray keys = customNumbers.names();
				if (keys != null) {
					for (int i = 0; i < keys.length(); i++) {
						String key = keys.optString(i, null);
						if (key == null || customNumbers.isNull(key)) {
							continue;
						}
						Object value = customNumbers.opt(key);
						if (value instanceof Number) {
							builder.apply(Attribute.customNumber(key).withValue(((Number) value).doubleValue()));
						}
					}
				}
			}

			JSONObject customCounters = payload.optJSONObject("customCounter");
			if (customCounters != null) {
				JSONArray keys = customCounters.names();
				if (keys != null) {
					for (int i = 0; i < keys.length(); i++) {
						String key = keys.optString(i, null);
						if (key == null || customCounters.isNull(key)) {
							continue;
						}
						Object value = customCounters.opt(key);
						if (value instanceof Number) {
							builder.apply(Attribute.customCounter(key).withDelta(((Number) value).intValue()));
						}
					}
				}
			}

			JSONObject customBools = payload.optJSONObject("customBool");
			if (customBools != null) {
				JSONArray keys = customBools.names();
				if (keys != null) {
					for (int i = 0; i < keys.length(); i++) {
						String key = keys.optString(i, null);
						if (key == null || customBools.isNull(key)) {
							continue;
						}
						Object value = customBools.opt(key);
						if (value instanceof Boolean) {
							builder.apply(Attribute.customBoolean(key).withValue((Boolean) value));
						}
					}
				}
			}

			JSONObject customStringsIfUndef = payload.optJSONObject("customStringIfUndefined");
			if (customStringsIfUndef != null) {
				JSONArray keys = customStringsIfUndef.names();
				if (keys != null) {
					for (int i = 0; i < keys.length(); i++) {
						String key = keys.optString(i, null);
						if (key == null || customStringsIfUndef.isNull(key)) {
							continue;
						}
						builder.apply(Attribute.customString(key).withValueIfUndefined(customStringsIfUndef.optString(key, "")));
					}
				}
			}

			JSONArray customStringReset = payload.optJSONArray("customStringReset");
			if (customStringReset != null && customStringReset.length() > 0) {
				String[] resetKeys = jsonArrayToStringArray(customStringReset);
				for (String key : resetKeys) {
					if (key != null && !key.isEmpty()) {
						builder.apply(Attribute.customString(key).withValueReset());
					}
				}
			}

			JSONObject customNumbersIfUndef = payload.optJSONObject("customNumberIfUndefined");
			if (customNumbersIfUndef != null) {
				JSONArray keys = customNumbersIfUndef.names();
				if (keys != null) {
					for (int i = 0; i < keys.length(); i++) {
						String key = keys.optString(i, null);
						if (key == null || customNumbersIfUndef.isNull(key)) {
							continue;
						}
						Object value = customNumbersIfUndef.opt(key);
						if (value instanceof Number) {
							builder.apply(Attribute.customNumber(key).withValueIfUndefined(((Number) value).doubleValue()));
						}
					}
				}
			}

			JSONObject customBoolsIfUndef = payload.optJSONObject("customBoolIfUndefined");
			if (customBoolsIfUndef != null) {
				JSONArray keys = customBoolsIfUndef.names();
				if (keys != null) {
					for (int i = 0; i < keys.length(); i++) {
						String key = keys.optString(i, null);
						if (key == null || customBoolsIfUndef.isNull(key)) {
							continue;
						}
						Object value = customBoolsIfUndef.opt(key);
						if (value instanceof Boolean) {
							builder.apply(Attribute.customBoolean(key).withValueIfUndefined((Boolean) value));
						}
					}
				}
			}

			JSONArray customNumberReset = payload.optJSONArray("customNumberReset");
			if (customNumberReset != null && customNumberReset.length() > 0) {
				String[] resetKeys = jsonArrayToStringArray(customNumberReset);
				for (String key : resetKeys) {
					if (key != null && !key.isEmpty()) {
						builder.apply(Attribute.customNumber(key).withValueReset());
					}
				}
			}

			JSONArray customBoolReset = payload.optJSONArray("customBoolReset");
			if (customBoolReset != null && customBoolReset.length() > 0) {
				String[] resetKeys = jsonArrayToStringArray(customBoolReset);
				for (String key : resetKeys) {
					if (key != null && !key.isEmpty()) {
						builder.apply(Attribute.customBoolean(key).withValueReset());
					}
				}
			}

			JSONArray phoneHash = payload.optJSONArray("phoneHash");
			if (phoneHash != null && phoneHash.length() > 0) {
				builder.apply(Attribute.phoneHash().withPhoneValues(jsonArrayToStringArray(phoneHash)));
			}

			JSONArray emailHash = payload.optJSONArray("emailHash");
			if (emailHash != null && emailHash.length() > 0) {
				builder.apply(Attribute.emailHash().withEmailValues(jsonArrayToStringArray(emailHash)));
			}

			JSONArray telegramLoginHash = payload.optJSONArray("telegramLoginHash");
			if (telegramLoginHash != null && telegramLoginHash.length() > 0) {
				builder.apply(Attribute.telegramLoginHash().withTelegramLoginValues(jsonArrayToStringArray(telegramLoginHash)));
			}

			final UserProfile userProfile = builder.build();
			AppMetrica.reportUserProfile(userProfile);

			if (this.isDebug) {
				Log.d(TAG, "reportUserProfile sent: " + userProfile.toString());
			}

			callbackContext.success();
		} catch (Exception e) {
			Log.e(TAG, "reportUserProfile failed", e);
			callbackContext.error("reportUserProfile failed: " + e.getMessage());
		}
	}
	
	///////////////////////////////////////////////////////////////////////////////////////////////////////////////
	// ---> reportEcommerce
	///////////////////////////////////////////////////////////////////////////////////////////////////////////////
	
	private void reportEcommerce(final JSONArray args, final CallbackContext callbackContext) {
		try {
			if (this.isDebug) {
				Log.d(TAG, "reportEcommerce received: " + (args != null ? args.toString() : "null"));
			}

			final JSONObject ecommerceData = args != null ? args.optJSONObject(0) : null;
			final String apiKey = args != null && args.length() > 1 ? args.optString(1, "") : "";

			if (ecommerceData == null) {
				if (this.isDebug) {
					Log.w(TAG, "reportEcommerce rejected: ecommerceData is null");
				}
				callbackContext.error("reportEcommerce requires a JSON object at args[0].");
				return;
			}

			String eventType = ecommerceData.optString("eventType", "").toLowerCase();
			if (eventType.isEmpty()) {
				if (this.isDebug) {
					Log.w(TAG, "reportEcommerce rejected: eventType is empty");
				}
				callbackContext.error("reportEcommerce requires an eventType field (showProductDetails, showProductCard, addCartItem, removeCartItem, beginCheckout, purchase, showScreen).");
				return;
			}

			ECommerceEvent event = null;

			switch (eventType) {
				case "showproductdetails":
					event = buildShowProductDetailsEvent(ecommerceData);
					break;
				case "showproductcard":
					event = buildShowProductCardEvent(ecommerceData);
					break;
				case "addcartitem":
					event = buildAddCartItemEvent(ecommerceData);
					break;
				case "removecartitem":
					event = buildRemoveCartItemEvent(ecommerceData);
					break;
				case "begincheckout":
					event = buildBeginCheckoutEvent(ecommerceData);
					break;
				case "purchase":
					event = buildPurchaseEvent(ecommerceData);
					break;
				case "showscreen":
					event = buildShowScreenEvent(ecommerceData);
					break;
				default:
					if (this.isDebug) {
						Log.w(TAG, "reportEcommerce rejected: unknown eventType=" + eventType);
					}
					callbackContext.error("Unknown eventType: " + eventType);
					return;
			}

			if (event == null) {
				if (this.isDebug) {
					Log.w(TAG, "reportEcommerce rejected: event builder returned null for eventType=" + eventType);
				}
				callbackContext.error("Failed to build e-commerce event.");
				return;
			}

			final boolean sentWithReporter = !apiKey.isEmpty();
			if (sentWithReporter) {
				AppMetrica.getReporter(cordova.getActivity().getApplicationContext(), apiKey).reportECommerce(event);
			} else {
				AppMetrica.reportECommerce(event);
			}

			if (this.isDebug) {
				Log.d(TAG, "reportEcommerce sent: eventType=" + eventType + ", event=" + event + ", withReporter=" + sentWithReporter);
			}

			callbackContext.success();
		} catch (Exception e) {
			Log.e(TAG, "reportEcommerce failed", e);
			callbackContext.error("reportEcommerce failed: " + e.getMessage());
		}
	}
	
	///////////////////////////////////////////////////////////////////////////////////////////////////////////////
	// ---> reportRevenue --> reportRevenueWithValidation
	///////////////////////////////////////////////////////////////////////////////////////////////////////////////
	
	private void reportRevenue(final JSONArray args, final CallbackContext callbackContext) {
		try {
			if (this.isDebug) {
				Log.d(TAG, "reportRevenue received: " + (args != null ? args.toString() : "null"));
			}

			final JSONObject revenueJson = args != null ? args.optJSONObject(0) : null;
			final String apiKey = args != null && args.length() > 1 ? args.optString(1, "") : "";

			if (revenueJson == null) {
				if (this.isDebug) {
					Log.w(TAG, "reportRevenue rejected: revenueJson is null");
				}
				callbackContext.error("reportRevenue requires a JSON object at args[0].");
				return;
			}

			Revenue revenue = buildRevenue(revenueJson, null);
			reportRevenueInternal(revenue, apiKey);

			if (this.isDebug) {
				Log.d(TAG, "reportRevenue sent: " + revenue.toString() + ", withReporter=" + !apiKey.isEmpty());
			}

			callbackContext.success();
		} catch (Exception e) {
			Log.e(TAG, "reportRevenue failed", e);
			callbackContext.error("reportRevenue failed: " + e.getMessage());
		}
	}

	private void reportRevenueWithValidation(final JSONArray args, final CallbackContext callbackContext) {
		try {
			if (this.isDebug) {
				Log.d(TAG, "reportRevenueWithValidation received: " + (args != null ? args.toString() : "null"));
			}

			final JSONObject revenueJson = args != null ? args.optJSONObject(0) : null;
			final JSONObject receiptJson = args != null && args.length() > 1 ? args.optJSONObject(1) : null;
			final String apiKey = args != null && args.length() > 2 ? args.optString(2, "") : "";

			if (revenueJson == null) {
				if (this.isDebug) {
					Log.w(TAG, "reportRevenueWithValidation rejected: revenueJson is null");
				}
				callbackContext.error("reportRevenueWithValidation requires revenue JSON at args[0].");
				return;
			}

			if (receiptJson == null) {
				if (this.isDebug) {
					Log.w(TAG, "reportRevenueWithValidation rejected: receiptJson is null");
				}
				callbackContext.error("reportRevenueWithValidation requires receipt JSON at args[1].");
				return;
			}

			String receiptData = receiptJson.optString("data", "");
			String receiptSignature = receiptJson.optString("signature", "");

			if (receiptData.isEmpty() || receiptSignature.isEmpty()) {
				if (this.isDebug) {
					Log.w(TAG, "reportRevenueWithValidation rejected: receipt data or signature is empty");
				}
				callbackContext.error("receipt.data and receipt.signature are required for reportRevenueWithValidation.");
				return;
			}

			Revenue.Receipt receipt = Revenue.Receipt.newBuilder()
					.withData(receiptData)
					.withSignature(receiptSignature)
					.build();

			Revenue revenue = buildRevenue(revenueJson, receipt);
			reportRevenueInternal(revenue, apiKey);

			if (this.isDebug) {
				Log.d(TAG, "reportRevenueWithValidation sent: " + revenue.toString() + ", withReporter=" + !apiKey.isEmpty());
			}

			callbackContext.success();
		} catch (Exception e) {
			Log.e(TAG, "reportRevenueWithValidation failed", e);
			callbackContext.error("reportRevenueWithValidation failed: " + e.getMessage());
		}
	}

	///////////////////////////////////////////////////////////////////////////////////////////////////////////////
	// ---> reportAdRevenue
	///////////////////////////////////////////////////////////////////////////////////////////////////////////////
	
	private void reportAdRevenue(final JSONArray args, final CallbackContext callbackContext) {
		try {
			if (this.isDebug) {
				Log.d(TAG, "reportAdRevenue received: " + (args != null ? args.toString() : "null"));
			}

			final JSONObject adRevenueJson = args != null ? args.optJSONObject(0) : null;
			final String apiKey = args != null && args.length() > 1 ? args.optString(1, "") : "";

			if (adRevenueJson == null) {
				if (this.isDebug) {
					Log.w(TAG, "reportAdRevenue rejected: adRevenueJson is null");
				}
				callbackContext.error("reportAdRevenue requires a JSON object at args[0].");
				return;
			}

			AdRevenue adRevenue = buildAdRevenue(adRevenueJson);
			reportAdRevenueInternal(adRevenue, apiKey);

			if (this.isDebug) {
				Log.d(TAG, "reportAdRevenue sent: " + adRevenue.toString() + ", withReporter=" + !apiKey.isEmpty());
			}

			callbackContext.success();
		} catch (Exception e) {
			Log.e(TAG, "reportAdRevenue failed", e);
			callbackContext.error("reportAdRevenue failed: " + e.getMessage());
		}
	}
	
	///////////////////////////////////////////////////////////////////////////////////////////////////////////////
	// ---> requestDeferredDeeplink
	///////////////////////////////////////////////////////////////////////////////////////////////////////////////
	
	private void requestDeferredDeeplink(final JSONArray args, final CallbackContext callbackContext) {
		try {
			Class<?> listenerClass = resolveClass(
					"io.appmetrica.analytics.DeferredDeeplinkListener",
					"io.appmetrica.analytics.deferreddeeplink.DeferredDeeplinkListener"
			);

			if (listenerClass == null) {
				if (this.isDebug) {
					Log.w(TAG, "requestDeferredDeeplink rejected: DeferredDeeplinkListener class not found");
				}
				callbackContext.error("DeferredDeeplinkListener class was not found in AppMetrica SDK.");
				return;
			}

			Object listenerProxy = java.lang.reflect.Proxy.newProxyInstance(
					listenerClass.getClassLoader(),
					new Class<?>[]{listenerClass},
					(proxy, method, methodArgs) -> {
						Object objectMethodResult = handleProxyObjectMethod(proxy, method, methodArgs);
						if (objectMethodResult != PROXY_OBJECT_METHOD_UNHANDLED) {
							return objectMethodResult;
						}

						String methodName = method.getName();

						if ("onDeeplinkLoaded".equals(methodName)) {
							String deeplink = (methodArgs != null && methodArgs.length > 0 && methodArgs[0] != null)
									? String.valueOf(methodArgs[0])
									: "";
							JSONObject data = new JSONObject();
							data.put("deeplink", deeplink);
							if (isDebug) {
								Log.d(TAG, "requestDeferredDeeplink callback: event=" + EVENT_ON_DEFERRED_DEEPLINK_LOADED + ", data=" + data.toString());
							}
							fireEventTrigger(EVENT_ON_DEFERRED_DEEPLINK_LOADED, data);
						} else if ("onError".equals(methodName)) {
							String description = methodArgs != null && methodArgs.length > 0
									? extractErrorDescription(methodArgs[0])
									: "Unknown deferred deeplink error";
							String referrer = methodArgs != null && methodArgs.length > 1 && methodArgs[1] != null
									? String.valueOf(methodArgs[1])
									: null;

							JSONObject data = new JSONObject();
							data.put("description", description);
							if (referrer != null) {
								data.put("referrer", referrer);
							}
							if (isDebug) {
								Log.w(TAG, "requestDeferredDeeplink callback: event=" + EVENT_ON_DEFERRED_DEEPLINK_ERROR + ", data=" + data.toString());
							}
							fireEventTrigger(EVENT_ON_DEFERRED_DEEPLINK_ERROR, data);
						}

						return null;
					}
			);

			Method requestMethod = AppMetrica.class.getMethod("requestDeferredDeeplink", listenerClass);
			requestMethod.invoke(null, listenerProxy);

			if (this.isDebug) {
				Log.d(TAG, "requestDeferredDeeplink sent: listener registered");
			}

			callbackContext.success();
		} catch (Exception e) {
			Log.e(TAG, "requestDeferredDeeplink failed", e);
			callbackContext.error("requestDeferredDeeplink failed: " + e.getMessage());
		}
	}
	
	///////////////////////////////////////////////////////////////////////////////////////////////////////////////
	// ---> requestDeferredDeeplinkParameters
	///////////////////////////////////////////////////////////////////////////////////////////////////////////////
	
	private void requestDeferredDeeplinkParameters(final JSONArray args, final CallbackContext callbackContext) {
		try {
			Class<?> listenerClass = resolveClass(
					"io.appmetrica.analytics.DeferredDeeplinkParametersListener",
					"io.appmetrica.analytics.deferreddeeplink.DeferredDeeplinkParametersListener"
			);

			if (listenerClass == null) {
				if (this.isDebug) {
					Log.w(TAG, "requestDeferredDeeplinkParameters rejected: DeferredDeeplinkParametersListener class not found");
				}
				callbackContext.error("DeferredDeeplinkParametersListener class was not found in AppMetrica SDK.");
				return;
			}

			Object listenerProxy = java.lang.reflect.Proxy.newProxyInstance(
					listenerClass.getClassLoader(),
					new Class<?>[]{listenerClass},
					(proxy, method, methodArgs) -> {
						Object objectMethodResult = handleProxyObjectMethod(proxy, method, methodArgs);
						if (objectMethodResult != PROXY_OBJECT_METHOD_UNHANDLED) {
							return objectMethodResult;
						}

						String methodName = method.getName();

						if ("onParametersLoaded".equals(methodName)) {
							JSONObject data = new JSONObject();
							if (methodArgs != null && methodArgs.length > 0 && methodArgs[0] instanceof Map) {
								@SuppressWarnings("unchecked")
								Map<String, String> params = (Map<String, String>) methodArgs[0];
								JSONObject paramsJson = new JSONObject();
								for (Map.Entry<String, String> entry : params.entrySet()) {
									paramsJson.put(entry.getKey(), entry.getValue());
								}
								data.put("parameters", paramsJson);
							}
							if (isDebug) {
								Log.d(TAG, "requestDeferredDeeplinkParameters callback: event=" + EVENT_ON_DEFERRED_DEEPLINK_PARAMETERS_LOADED + ", data=" + data.toString());
							}
							fireEventTrigger(EVENT_ON_DEFERRED_DEEPLINK_PARAMETERS_LOADED, data);
						} else if ("onError".equals(methodName)) {
							String description = methodArgs != null && methodArgs.length > 0
									? extractErrorDescription(methodArgs[0])
									: "Unknown deferred deeplink parameters error";
							String referrer = methodArgs != null && methodArgs.length > 1 && methodArgs[1] != null
									? String.valueOf(methodArgs[1])
									: null;

							JSONObject data = new JSONObject();
							data.put("description", description);
							if (referrer != null) {
								data.put("referrer", referrer);
							}
							if (isDebug) {
								Log.w(TAG, "requestDeferredDeeplinkParameters callback: event=" + EVENT_ON_DEFERRED_DEEPLINK_PARAMETERS_ERROR + ", data=" + data.toString());
							}
							fireEventTrigger(EVENT_ON_DEFERRED_DEEPLINK_PARAMETERS_ERROR, data);
						}

						return null;
					}
			);

			Method requestMethod = AppMetrica.class.getMethod("requestDeferredDeeplinkParameters", listenerClass);
			requestMethod.invoke(null, listenerProxy);

			if (this.isDebug) {
				Log.d(TAG, "requestDeferredDeeplinkParameters sent: listener registered");
			}

			callbackContext.success();
		} catch (Exception e) {
			Log.e(TAG, "requestDeferredDeeplinkParameters failed", e);
			callbackContext.error("requestDeferredDeeplinkParameters failed: " + e.getMessage());
		}
	}

	///////////////////////////////////////////////////////////////////////////////////////////////////////////////
	// ---> setDataSendingEnabled
	///////////////////////////////////////////////////////////////////////////////////////////////////////////////
	
	private void setDataSendingEnabled(final JSONArray args, final CallbackContext callbackContext) {
		try {
			if (this.isDebug) {
				Log.d(TAG, "setDataSendingEnabled received: " + (args != null ? args.toString() : "null"));
			}

			final boolean isEnabled = args != null && args.length() > 0 && !args.isNull(0)
					? args.optBoolean(0, true)
					: true;

			AppMetrica.setDataSendingEnabled(isEnabled);

			if (this.isDebug) {
				Log.d(TAG, "setDataSendingEnabled sent: isEnabled=" + isEnabled);
			}

			callbackContext.success();
		} catch (Exception e) {
			Log.e(TAG, "setDataSendingEnabled failed", e);
			callbackContext.error("setDataSendingEnabled failed: " + e.getMessage());
		}
	}

	///////////////////////////////////////////////////////////////////////////////////////////////////////////////
	// ---> setLocationTrackingEnabled
	///////////////////////////////////////////////////////////////////////////////////////////////////////////////
	
	private void setLocationTrackingEnabled(final JSONArray args, final CallbackContext callbackContext) {
		try {
			if (this.isDebug) {
				Log.d(TAG, "setLocationTrackingEnabled received: " + (args != null ? args.toString() : "null"));
			}

			final boolean isEnabled = args != null && args.length() > 0 && !args.isNull(0)
					? args.optBoolean(0, true)
					: true;

			AppMetrica.setLocationTracking(isEnabled);

			if (this.isDebug) {
				Log.d(TAG, "setLocationTrackingEnabled sent: isEnabled=" + isEnabled);
			}

			callbackContext.success();
		} catch (Exception e) {
			Log.e(TAG, "setLocationTrackingEnabled failed", e);
			callbackContext.error("setLocationTrackingEnabled failed: " + e.getMessage());
		}
	}

	///////////////////////////////////////////////////////////////////////////////////////////////////////////////
	// ---> setCustomLocation
	///////////////////////////////////////////////////////////////////////////////////////////////////////////////
	
	private void setCustomLocation(final JSONArray args, final CallbackContext callbackContext) {
		try {
			if (this.isDebug) {
				Log.d(TAG, "setCustomLocation received: " + (args != null ? args.toString() : "null"));
			}

			// Bridge contract: args[0] = latitude, args[1] = longitude, args[2] = isReset (boolean).
			// Legacy payloads of [latitude, longitude] (no flag) are still supported.
			final boolean isReset = args != null && args.length() > 2 && args.optBoolean(2, false);

			// isReset (or too few args) means reset to auto-detection.
			if (isReset || args == null || args.length() < 2 || args.isNull(0) || args.isNull(1)) {
				AppMetrica.setLocation(null);
				if (this.isDebug) {
					Log.d(TAG, "setCustomLocation reset to auto-detection");
				}
				callbackContext.success();
				return;
			}

			final double latitude = args.optDouble(0, 0);
			final double longitude = args.optDouble(1, 0);

			android.location.Location location = new android.location.Location("");
			location.setLatitude(latitude);
			location.setLongitude(longitude);

			AppMetrica.setLocation(location);

			if (this.isDebug) {
				Log.d(TAG, "setCustomLocation sent: latitude=" + latitude + ", longitude=" + longitude);
			}

			callbackContext.success();
		} catch (Exception e) {
			Log.e(TAG, "setCustomLocation failed", e);
			callbackContext.error("setCustomLocation failed: " + e.getMessage());
		}
	}

	///////////////////////////////////////////////////////////////////////////////////////////////////////////////
	// ---> resumeSession (main API key)
	///////////////////////////////////////////////////////////////////////////////////////////////////////////////
	
	private void resumeSession(final JSONArray args, final CallbackContext callbackContext) {
		try {
			// Docs: AppMetrica.resumeSession(activity)
			AppMetrica.resumeSession(cordova.getActivity());
			callbackContext.success();
		} catch (Exception e) {
			Log.e(TAG, "resumeSession failed", e);
			callbackContext.error("resumeSession failed: " + e.getMessage());
		}
	}

	///////////////////////////////////////////////////////////////////////////////////////////////////////////////
	// ---> pauseSession (main API key)
	///////////////////////////////////////////////////////////////////////////////////////////////////////////////
	
	private void pauseSession(final JSONArray args, final CallbackContext callbackContext) {
		try {
			// Docs: AppMetrica.pauseSession(activity)
			AppMetrica.pauseSession(cordova.getActivity());
			callbackContext.success();
		} catch (Exception e) {
			Log.e(TAG, "pauseSession failed", e);
			callbackContext.error("pauseSession failed: " + e.getMessage());
		}
	}

	///////////////////////////////////////////////////////////////////////////////////////////////////////////////
	// ---> getStartupParams
	///////////////////////////////////////////////////////////////////////////////////////////////////////////////
	
	private void getStartupParams(final JSONArray args, final CallbackContext callbackContext) {
		try {
			if (this.isDebug) {
				Log.d(TAG, "getStartupParams received: " + (args != null ? args.toString() : "null"));
			}

			final Class<?> startupParamsCallbackClass = resolveClass(
					"io.appmetrica.analytics.StartupParamsCallback",
					"io.appmetrica.analytics.startupparams.StartupParamsCallback"
			);

			if (startupParamsCallbackClass == null) {
				if (this.isDebug) {
					Log.w(TAG, "getStartupParams rejected: StartupParamsCallback class not found");
				}
				callbackContext.error("StartupParamsCallback is not available in this AppMetrica SDK version.");
				return;
			}

			final java.util.List<String> requestedKeys = new java.util.ArrayList<>();
			if (args != null && args.length() > 0) {
				JSONArray requestedKeysArray = args.optJSONArray(0);
				if (requestedKeysArray != null) {
					for (int i = 0; i < requestedKeysArray.length(); i++) {
						if (!requestedKeysArray.isNull(i)) {
							String key = requestedKeysArray.optString(i, "").trim();
							if (!key.isEmpty()) {
								requestedKeys.add(key);
							}
						}
					}
				}
			}

			final java.util.List<String> keys = resolveStartupParamsKeys(startupParamsCallbackClass, requestedKeys);

			Object startupParamsCallbackProxy = java.lang.reflect.Proxy.newProxyInstance(
					startupParamsCallbackClass.getClassLoader(),
					new Class<?>[]{startupParamsCallbackClass},
					(proxy, method, methodArgs) -> {
						Object objectMethodResult = handleProxyObjectMethod(proxy, method, methodArgs);
						if (objectMethodResult != PROXY_OBJECT_METHOD_UNHANDLED) {
							return objectMethodResult;
						}

						final String methodName = method.getName();

						if ("onReceive".equals(methodName)) {
							JSONObject resultJson = methodArgs != null && methodArgs.length > 0
									? serializeStartupParamsResult(methodArgs[0])
									: new JSONObject();
							if (isDebug) {
								Log.d(TAG, "getStartupParams callback success: " + resultJson.toString());
							}
							callbackContext.success(resultJson);
						} else if ("onRequestError".equals(methodName)) {
							JSONObject errorJson = new JSONObject();
							if (methodArgs != null && methodArgs.length > 0 && methodArgs[0] != null) {
								errorJson.put("reason", extractStartupParamsReason(methodArgs[0]));
							}
							if (methodArgs != null && methodArgs.length > 1 && methodArgs[1] != null) {
								errorJson.put("result", serializeStartupParamsResult(methodArgs[1]));
							}
							if (isDebug) {
								Log.w(TAG, "getStartupParams callback error: " + errorJson.toString());
							}
							callbackContext.error(errorJson.toString());
						}

						return null;
					}
			);

			Method requestStartupParamsMethod = AppMetrica.class.getMethod(
					"requestStartupParams",
					Context.class,
					startupParamsCallbackClass,
					java.util.List.class
			);

			requestStartupParamsMethod.invoke(
					null,
					cordova.getActivity().getApplicationContext(),
					startupParamsCallbackProxy,
					keys
			);

			if (this.isDebug) {
				Log.d(TAG, "getStartupParams requested keys: " + keys.toString());
			}
		} catch (NoSuchMethodException e) {
			Log.e(TAG, "getStartupParams unavailable", e);
			callbackContext.error("getStartupParams is not available in this AppMetrica SDK version.");
		} catch (Exception e) {
			Log.e(TAG, "getStartupParams failed", e);
			callbackContext.error("getStartupParams failed: " + e.getMessage());
		}
	}

	// ----------:> DEBUGGING METHODS <:---------- \\

	///////////////////////////////////////////////////////////////////////////////////////////////////////////////
	// ---> getNativeAvailabilityReport
	///////////////////////////////////////////////////////////////////////////////////////////////////////////////

	private void getNativeAvailabilityReport(final JSONArray args, final CallbackContext callbackContext) {
		try {
			JSONObject report = new JSONObject();
			report.put("platform", "android");
			report.put("appMetricaClassAvailable", AppMetrica.class != null);

			report.put("reportEvent", hasMethod(AppMetrica.class, "reportEvent", String.class));
			report.put("reportError", hasMethod(AppMetrica.class, "reportError", String.class, Throwable.class));
			report.put("reportUserProfile", hasMethod(AppMetrica.class, "reportUserProfile", UserProfile.class));
			report.put("reportECommerce", hasMethod(AppMetrica.class, "reportECommerce", ECommerceEvent.class));
			report.put("reportRevenue", hasMethod(AppMetrica.class, "reportRevenue", Revenue.class));
			report.put("reportAdRevenue", hasMethod(AppMetrica.class, "reportAdRevenue", AdRevenue.class));
			report.put("sendEventsBuffer", hasMethod(AppMetrica.class, "sendEventsBuffer"));
			report.put("setDataSendingEnabled", hasMethod(AppMetrica.class, "setDataSendingEnabled", boolean.class));

			Class<?> deeplinkListenerClass = resolveClass(
					"io.appmetrica.analytics.DeferredDeeplinkListener",
					"io.appmetrica.analytics.deferreddeeplink.DeferredDeeplinkListener"
			);
			report.put("requestDeferredDeeplink", deeplinkListenerClass != null && hasMethod(AppMetrica.class, "requestDeferredDeeplink", deeplinkListenerClass));

			Class<?> deeplinkParamsListenerClass = resolveClass(
					"io.appmetrica.analytics.DeferredDeeplinkParametersListener",
					"io.appmetrica.analytics.deferreddeeplink.DeferredDeeplinkParametersListener"
			);
			report.put("requestDeferredDeeplinkParameters", deeplinkParamsListenerClass != null && hasMethod(AppMetrica.class, "requestDeferredDeeplinkParameters", deeplinkParamsListenerClass));

			report.put("revenueBuilder", hasMethod(Revenue.class, "newBuilder", long.class, Currency.class));
			report.put("adRevenueBuilder", hasMethod(AdRevenue.class, "newBuilder", BigDecimal.class, Currency.class));

			callbackContext.success(report);
		} catch (Exception e) {
			Log.e(TAG, "getNativeAvailabilityReport failed", e);
			callbackContext.error("getNativeAvailabilityReport failed: " + e.getMessage());
		}
	}

	///////////////////////////////////////////////////////////////////////////////////////////////////////////////
	//-----------------------------------------> HELPER METHODS <------------------------------------------------//
	///////////////////////////////////////////////////////////////////////////////////////////////////////////////

	///////////////////////////////////////////////////////////////////////////////////////////////////////////////
	// --> Init <--
	///////////////////////////////////////////////////////////////////////////////////////////////////////////////

	private String getStringArg(final JSONArray args, final int index, final String fallback) {
		if (args == null || index >= args.length() || args.isNull(index)) {
			return fallback;
		}

		String value = args.optString(index, fallback);
		return value != null && !value.isEmpty() ? value : fallback;
	}

	private boolean getBooleanArg(final JSONArray args, final int index, final boolean fallback) {
		if (args == null || index >= args.length() || args.isNull(index)) {
			return fallback;
		}

		return args.optBoolean(index, fallback);
	}

	private int getIntArg(final JSONArray args, final int index, final int fallback) {
		if (args == null || index >= args.length() || args.isNull(index)) {
			return fallback;
		}

		return args.optInt(index, fallback);
	}

	///////////////////////////////////////////////////////////////////////////////////////////////////////////////
	// --> Report Event <--
	///////////////////////////////////////////////////////////////////////////////////////////////////////////////

	// No helpers required for reportEvent

	///////////////////////////////////////////////////////////////////////////////////////////////////////////////
	// --> Report Error <--
	///////////////////////////////////////////////////////////////////////////////////////////////////////////////

	private String getFirstString(final JSONObject json, final String... keys) {
		if (json == null || keys == null) {
			return "";
		}

		for (String key : keys) {
			if (key == null || !json.has(key) || json.isNull(key)) {
				continue;
			}

			String value = json.optString(key, "").trim();
			if (!value.isEmpty()) {
				return value;
			}
		}

		return "";
	}

	private Throwable buildThrowableFromPayload(final JSONObject payload, final String fallbackMessage) {
		if (payload == null) {
			return null;
		}

		JSONObject throwableJson = payload.optJSONObject("error");
		if (throwableJson == null) {
			throwableJson = payload.optJSONObject("throwable");
		}

		JSONArray stackTraceJson = payload.optJSONArray("stackTrace");
		String stackString = getFirstString(payload, "stackTraceString", "stack");

		if (throwableJson != null) {
			if (stackTraceJson == null) {
				stackTraceJson = throwableJson.optJSONArray("stackTrace");
			}
			if (stackString.isEmpty()) {
				stackString = getFirstString(throwableJson, "stackTraceString", "stack");
			}
		}

		if (throwableJson == null && stackTraceJson == null && stackString.isEmpty()) {
			return null;
		}

		String message = fallbackMessage != null ? fallbackMessage : "";
		String type = "";

		if (throwableJson != null) {
			type = getFirstString(throwableJson, "type", "name", "className");
			String throwableMessage = getFirstString(throwableJson, "message", "localizedMessage", "description");
			if (!throwableMessage.isEmpty()) {
				message = throwableMessage;
			}
		}

		String throwableMessage = message;
		if (!type.isEmpty()) {
			throwableMessage = throwableMessage.isEmpty() ? type : type + ": " + throwableMessage;
		}

		Throwable throwable = new Throwable(throwableMessage);

		if (stackTraceJson != null && stackTraceJson.length() > 0) {
			throwable.setStackTrace(parseStackTraceElements(stackTraceJson));
		} else if (!stackString.isEmpty()) {
			throwable = new Throwable(throwableMessage + "\n" + stackString);
		}

		return throwable;
	}

	private StackTraceElement[] parseStackTraceElements(final JSONArray stackTraceJson) {
		ArrayList<StackTraceElement> elements = new ArrayList<>();
		for (int i = 0; i < stackTraceJson.length(); i++) {
			JSONObject line = stackTraceJson.optJSONObject(i);
			if (line == null) {
				continue;
			}

			String className = getFirstString(line, "className", "declaringClass");
			if (className.isEmpty()) {
				className = "unknown";
			}

			String methodName = getFirstString(line, "methodName", "method");
			if (methodName.isEmpty()) {
				methodName = "unknown";
			}

			String fileName = getFirstString(line, "fileName", "file");
			if (fileName.isEmpty()) {
				fileName = null;
			}

			int lineNumber = line.has("lineNumber") && !line.isNull("lineNumber")
					? line.optInt("lineNumber", -1)
					: line.optInt("line", -1);

			elements.add(new StackTraceElement(className, methodName, fileName, lineNumber));
		}

		return elements.toArray(new StackTraceElement[0]);
	}

	///////////////////////////////////////////////////////////////////////////////////////////////////////////////
	// --> Send Events Buffer <--
	///////////////////////////////////////////////////////////////////////////////////////////////////////////////

	// No helpers required for sendEventsBuffer

	///////////////////////////////////////////////////////////////////////////////////////////////////////////////
	// --> Set User Profile ID <--
	///////////////////////////////////////////////////////////////////////////////////////////////////////////////

	// No helpers required for setUserProfileID

	///////////////////////////////////////////////////////////////////////////////////////////////////////////////
	// --> Report User Profile <--
	///////////////////////////////////////////////////////////////////////////////////////////////////////////////

	private String[] jsonArrayToStringArray(JSONArray input) {
		ArrayList<String> output = new ArrayList<>();
		for (int i = 0; i < input.length(); i++) {
			if (!input.isNull(i)) {
				output.add(input.optString(i));
			}
		}
		return output.toArray(new String[0]);
	}

	///////////////////////////////////////////////////////////////////////////////////////////////////////////////
	// --> Report Ecommerce <--
	///////////////////////////////////////////////////////////////////////////////////////////////////////////////

	private ECommerceEvent buildShowProductDetailsEvent(JSONObject data) throws JSONException {
		ECommerceProduct product = parseProduct(data.optJSONObject("product"));
		ECommerceReferrer referrer = parseReferrer(data.optJSONObject("referrer"));
		return ECommerceEvent.showProductDetailsEvent(product, referrer);
	}

	private ECommerceEvent buildAddCartItemEvent(JSONObject data) throws JSONException {
		ECommerceCartItem cartItem = parseCartItem(data);
		return ECommerceEvent.addCartItemEvent(cartItem);
	}

	private ECommerceEvent buildRemoveCartItemEvent(JSONObject data) throws JSONException {
		ECommerceCartItem cartItem = parseCartItem(data);
		return ECommerceEvent.removeCartItemEvent(cartItem);
	}

	private ECommerceEvent buildBeginCheckoutEvent(JSONObject data) throws JSONException {
		ECommerceOrder order = parseOrder(data.optJSONObject("order"));
		return ECommerceEvent.beginCheckoutEvent(order);
	}

	private ECommerceEvent buildPurchaseEvent(JSONObject data) throws JSONException {
		ECommerceOrder order = parseOrder(data.optJSONObject("order"));
		return ECommerceEvent.purchaseEvent(order);
	}

	private ECommerceEvent buildShowScreenEvent(JSONObject data) throws JSONException {
		ECommerceScreen screen = parseScreen(data.optJSONObject("screen"));
		if (screen == null) {
			return null;
		}
		return ECommerceEvent.showScreenEvent(screen);
	}

	private ECommerceEvent buildShowProductCardEvent(JSONObject data) throws JSONException {
		ECommerceProduct product = parseProduct(data.optJSONObject("product"));
		ECommerceScreen screen = parseScreen(data.optJSONObject("screen"));
		return ECommerceEvent.showProductCardEvent(product, screen);
	}

	private ECommerceProduct parseProduct(JSONObject productData) throws JSONException {
		if (productData == null) {
			return new ECommerceProduct("");
		}

		String id = productData.optString("id", "");
		ECommerceProduct product = new ECommerceProduct(id);

		if (productData.has("name")) {
			product.setName(productData.optString("name"));
		}

		if (productData.has("categoriesPath")) {
			product.setCategoriesPath(jsonArrayToList(productData.optJSONArray("categoriesPath")));
		}

		if (productData.has("promocodes")) {
			product.setPromocodes(jsonArrayToList(productData.optJSONArray("promocodes")));
		}

		if (productData.has("payload")) {
			product.setPayload(jsonObjectToMap(productData.optJSONObject("payload")));
		}

		if (productData.has("actualPrice")) {
			product.setActualPrice(parsePrice(productData.optJSONObject("actualPrice")));
		}

		if (productData.has("originalPrice")) {
			product.setOriginalPrice(parsePrice(productData.optJSONObject("originalPrice")));
		}

		return product;
	}

	private ECommercePrice parsePrice(JSONObject priceData) throws JSONException {
		if (priceData == null) {
			return null;
		}

		JSONObject amountData = priceData.optJSONObject("amount");
		ECommerceAmount mainAmount = parseAmount(amountData);
		if (mainAmount == null) {
			mainAmount = new ECommerceAmount(0, "");
		}

		ECommercePrice price = new ECommercePrice(mainAmount);

		if (priceData.has("internalComponents")) {
			price.setInternalComponents(parseAmountList(priceData.optJSONArray("internalComponents")));
		}

		return price;
	}

	private ECommerceAmount parseAmount(JSONObject amountData) throws JSONException {
		if (amountData == null) {
			return null;
		}

		double value = amountData.optDouble("amount", 0);
		String unit = amountData.optString("currency", amountData.optString("unit", ""));

		return new ECommerceAmount(value, unit);
	}

	private java.util.List<ECommerceAmount> parseAmountList(JSONArray amountArray) throws JSONException {
		java.util.List<ECommerceAmount> amounts = new ArrayList<>();
		if (amountArray != null) {
			for (int i = 0; i < amountArray.length(); i++) {
				ECommerceAmount amount = parseAmount(amountArray.optJSONObject(i));
				if (amount != null) {
					amounts.add(amount);
				}
			}
		}
		return amounts;
	}

	private ECommerceScreen parseScreen(JSONObject screenData) throws JSONException {
		if (screenData == null) {
			return null;
		}

		ECommerceScreen screen = new ECommerceScreen();

		if (screenData.has("name")) {
			screen.setName(screenData.optString("name"));
		}

		if (screenData.has("categoriesPath")) {
			screen.setCategoriesPath(jsonArrayToList(screenData.optJSONArray("categoriesPath")));
		}

		if (screenData.has("searchQuery")) {
			screen.setSearchQuery(screenData.optString("searchQuery"));
		}

		if (screenData.has("payload")) {
			screen.setPayload(jsonObjectToMap(screenData.optJSONObject("payload")));
		}

		return screen;
	}

	private ECommerceReferrer parseReferrer(JSONObject referrerData) throws JSONException {
		if (referrerData == null) {
			return null;
		}

		ECommerceReferrer referrer = new ECommerceReferrer();

		if (referrerData.has("type")) {
			referrer.setType(referrerData.optString("type"));
		}

		if (referrerData.has("identifier")) {
			referrer.setIdentifier(referrerData.optString("identifier"));
		}

		if (referrerData.has("screen")) {
			referrer.setScreen(parseScreen(referrerData.optJSONObject("screen")));
		}

		return referrer;
	}

	private ECommerceCartItem parseCartItem(JSONObject cartItemData) throws JSONException {
		if (cartItemData == null) {
			return null;
		}

		ECommerceProduct product = parseProduct(cartItemData.optJSONObject("product"));
		double quantity = cartItemData.optDouble("quantity", 1.0);

		ECommercePrice price = null;
		if (cartItemData.has("price")) {
			price = parsePrice(cartItemData.optJSONObject("price"));
		}

		ECommerceCartItem cartItem = new ECommerceCartItem(product, price, quantity);

		if (cartItemData.has("referrer")) {
			cartItem.setReferrer(parseReferrer(cartItemData.optJSONObject("referrer")));
		}

		return cartItem;
	}

	private ECommerceOrder parseOrder(JSONObject orderData) throws JSONException {
		if (orderData == null) {
			return new ECommerceOrder("", new ArrayList<>());
		}

		String orderId = orderData.optString("id", "");
		java.util.List<ECommerceCartItem> items = new ArrayList<>();

		if (orderData.has("items")) {
			JSONArray itemsArray = orderData.optJSONArray("items");
			if (itemsArray != null) {
				for (int i = 0; i < itemsArray.length(); i++) {
					ECommerceCartItem item = parseCartItem(itemsArray.optJSONObject(i));
					if (item != null) {
						items.add(item);
					}
				}
			}
		}

		ECommerceOrder order = new ECommerceOrder(orderId, items);

		if (orderData.has("payload")) {
			order.setPayload(jsonObjectToMap(orderData.optJSONObject("payload")));
		}

		return order;
	}

	private java.util.List<String> jsonArrayToList(JSONArray input) {
		java.util.List<String> output = new ArrayList<>();
		if (input != null) {
			for (int i = 0; i < input.length(); i++) {
				if (!input.isNull(i)) {
					output.add(input.optString(i, ""));
				}
			}
		}
		return output;
	}

	private Map<String, String> jsonObjectToMap(JSONObject input) {
		Map<String, String> output = new HashMap<>();
		if (input != null) {
			JSONArray keys = input.names();
			if (keys != null) {
				for (int i = 0; i < keys.length(); i++) {
					String key = keys.optString(i);
					if (key != null && !input.isNull(key)) {
						output.put(key, input.optString(key, ""));
					}
				}
			}
		}
		return output;
	}

	///////////////////////////////////////////////////////////////////////////////////////////////////////////////
	// --> Report Revenue <--
	///////////////////////////////////////////////////////////////////////////////////////////////////////////////

	private Revenue buildRevenue(final JSONObject revenueJson, final Revenue.Receipt receipt) throws JSONException {
		long priceMicros;
		String currencyCode;

		// Same-shape decimal "price" object as iOS takes precedence when present, so JSON payloads are portable across platforms.
		JSONObject priceObject = revenueJson.optJSONObject("price");
		if (priceObject != null) {
			BigDecimal amount = parseBigDecimal(priceObject, "amount");
			if (amount == null) {
				throw new IllegalArgumentException("revenue.price.amount is required and must be a valid decimal number.");
			}

			currencyCode = priceObject.optString("currency", "");
			if (currencyCode.isEmpty()) {
				throw new IllegalArgumentException("revenue.price.currency is required.");
			}

			priceMicros = amount.multiply(new BigDecimal(1000000)).setScale(0, RoundingMode.HALF_UP).longValueExact();
		} else {
			priceMicros = revenueJson.optLong("priceMicros", revenueJson.optLong("amountMicros", -1L));
			if (priceMicros < 0L) {
				throw new IllegalArgumentException("revenue.priceMicros (or amountMicros, or price.amount) is required and must be >= 0.");
			}

			currencyCode = revenueJson.optString("currency", "");
			if (currencyCode.isEmpty()) {
				throw new IllegalArgumentException("revenue.currency is required.");
			}
		}

		Revenue.Builder builder = Revenue.newBuilder(priceMicros, Currency.getInstance(currencyCode));

		String productId = revenueJson.optString("productID", revenueJson.optString("productId", ""));
		if (!productId.isEmpty()) {
			builder.withProductID(productId);
		}

		if (revenueJson.has("quantity") && !revenueJson.isNull("quantity")) {
			builder.withQuantity(revenueJson.optInt("quantity", 1));
		}

		String payload = resolveRevenuePayload(revenueJson, "Google Play");
		if (payload != null && !payload.isEmpty()) {
			builder.withPayload(payload);
		}

		if (receipt != null) {
			builder.withReceipt(receipt);
		}

		return builder.build();
	}

	private void reportRevenueInternal(final Revenue revenue, final String apiKey) {
		if (apiKey != null && !apiKey.isEmpty()) {
			AppMetrica.getReporter(cordova.getActivity().getApplicationContext(), apiKey).reportRevenue(revenue);
		} else {
			AppMetrica.reportRevenue(revenue);
		}
	}

	private String resolveRevenuePayload(final JSONObject revenueJson, final String defaultSource) throws JSONException {
		JSONObject payloadObject = null;

		if (revenueJson.has("payload") && !revenueJson.isNull("payload")) {
			Object payload = revenueJson.opt("payload");

			if (payload instanceof JSONObject) {
				payloadObject = new JSONObject(payload.toString());
			} else if (payload instanceof JSONArray) {
				return payload.toString();
			} else if (payload instanceof String) {
				String payloadString = ((String) payload).trim();
				if (payloadString.isEmpty()) {
					payloadObject = new JSONObject();
				} else {
					try {
						Object parsed = new JSONTokener(payloadString).nextValue();
						if (parsed instanceof JSONObject) {
							payloadObject = (JSONObject) parsed;
						} else {
							return payloadString;
						}
					} catch (Exception ignored) {
						return payloadString;
					}
				}
			} else if (payload != null) {
				return String.valueOf(payload);
			}
		}

		if (payloadObject == null) {
			payloadObject = new JSONObject();
		}

		String sourceValue = payloadObject.optString("source", "");
		if (sourceValue == null || sourceValue.trim().isEmpty()) {
			payloadObject.put("source", defaultSource);
		}

		return payloadObject.toString();
	}

	///////////////////////////////////////////////////////////////////////////////////////////////////////////////
	// --> Report Ad Revenue <--
	///////////////////////////////////////////////////////////////////////////////////////////////////////////////

	private AdRevenue buildAdRevenue(final JSONObject adRevenueJson) throws JSONException {
		BigDecimal amount = parseBigDecimal(adRevenueJson, "amount", "revenue", "value");
		if (amount == null) {
			throw new IllegalArgumentException("adRevenue.amount (or revenue/value) is required.");
		}

		String currencyCode = adRevenueJson.optString("currency", "");
		if (currencyCode.isEmpty()) {
			throw new IllegalArgumentException("adRevenue.currency is required.");
		}

		AdRevenue.Builder builder = AdRevenue.newBuilder(amount, Currency.getInstance(currencyCode));

		String adNetwork = adRevenueJson.optString("adNetwork", "");
		if (!adNetwork.isEmpty()) {
			builder.withAdNetwork(adNetwork);
		}

		String adPlacementId = adRevenueJson.optString("adPlacementId", "");
		if (!adPlacementId.isEmpty()) {
			builder.withAdPlacementId(adPlacementId);
		}

		String adPlacementName = adRevenueJson.optString("adPlacementName", "");
		if (!adPlacementName.isEmpty()) {
			builder.withAdPlacementName(adPlacementName);
		}

		String adUnitId = adRevenueJson.optString("adUnitId", "");
		if (!adUnitId.isEmpty()) {
			builder.withAdUnitId(adUnitId);
		}

		String adUnitName = adRevenueJson.optString("adUnitName", "");
		if (!adUnitName.isEmpty()) {
			builder.withAdUnitName(adUnitName);
		}

		String precision = adRevenueJson.optString("precision", "");
		if (!precision.isEmpty()) {
			builder.withPrecision(precision);
		}

		String adTypeValue = adRevenueJson.optString("adType", "");
		if (!adTypeValue.isEmpty()) {
			builder.withAdType(parseAdType(adTypeValue));
		}

		JSONObject payloadJson = adRevenueJson.optJSONObject("payload");
		if (payloadJson != null) {
			builder.withPayload(jsonObjectToMap(payloadJson));
		}

		return builder.build();
	}

	private void reportAdRevenueInternal(final AdRevenue adRevenue, final String apiKey) {
		if (apiKey != null && !apiKey.isEmpty()) {
			AppMetrica.getReporter(cordova.getActivity().getApplicationContext(), apiKey).reportAdRevenue(adRevenue);
		} else {
			AppMetrica.reportAdRevenue(adRevenue);
		}
	}

	private BigDecimal parseBigDecimal(final JSONObject input, final String... keys) {
		for (String key : keys) {
			if (!input.has(key) || input.isNull(key)) {
				continue;
			}

			Object value = input.opt(key);
			if (value instanceof Number) {
				return new BigDecimal(String.valueOf(value));
			}

			String valueString = input.optString(key, "").trim();
			if (!valueString.isEmpty()) {
				return new BigDecimal(valueString);
			}
		}

		return null;
	}

	private AdType parseAdType(final String adTypeValue) {
		String normalized = adTypeValue.trim().toUpperCase(Locale.ROOT).replace("-", "_").replace(" ", "_");
		if ("APPOPEN".equals(normalized)) {
			normalized = "APP_OPEN";
		}
		try {
			return AdType.valueOf(normalized);
		} catch (IllegalArgumentException exception) {
			throw new IllegalArgumentException("Unsupported adRevenue.adType value: " + adTypeValue, exception);
		}
	}

	///////////////////////////////////////////////////////////////////////////////////////////////////////////////
	// --> Dynamic Proxy Helpers <--
	///////////////////////////////////////////////////////////////////////////////////////////////////////////////

	private static final Object PROXY_OBJECT_METHOD_UNHANDLED = new Object();

	// The JDK routes Object methods (hashCode/equals/toString) through a Proxy's InvocationHandler
	// too; SDK internals that hash or compare our proxies (e.g. a WeakHashMap) would otherwise crash
	// trying to unbox a null int from an unhandled hashCode() call. Check this first in every handler.
	private static Object handleProxyObjectMethod(final Object proxy, final Method method, final Object[] methodArgs) {
		switch (method.getName()) {
			case "hashCode":
				if (method.getParameterCount() == 0) {
					return System.identityHashCode(proxy);
				}
				break;
			case "equals":
				if (method.getParameterCount() == 1) {
					return proxy == methodArgs[0];
				}
				break;
			case "toString":
				if (method.getParameterCount() == 0) {
					return proxy.getClass().getName() + '@' + Integer.toHexString(System.identityHashCode(proxy));
				}
				break;
			default:
				break;
		}

		return PROXY_OBJECT_METHOD_UNHANDLED;
	}

	///////////////////////////////////////////////////////////////////////////////////////////////////////////////
	// --> Request Deferred Deeplink <--
	// (Supports both requestDeferredDeeplink and requestDeferredDeeplinkParameters)
	///////////////////////////////////////////////////////////////////////////////////////////////////////////////

	private Class<?> resolveClass(final String... classNames) {
		for (String className : classNames) {
			try {
				return Class.forName(className);
			} catch (ClassNotFoundException ignored) {
				// Try next candidate class name.
			}
		}

		return null;
	}

	private boolean hasMethod(final Class<?> targetClass, final String methodName, final Class<?>... parameterTypes) {
		if (targetClass == null || methodName == null || methodName.isEmpty()) {
			return false;
		}

		try {
			targetClass.getMethod(methodName, parameterTypes);
			return true;
		} catch (NoSuchMethodException ignored) {
			return false;
		}
	}

	private String extractErrorDescription(final Object errorObject) {
		if (errorObject == null) {
			return "Unknown error";
		}

		try {
			Method getDescriptionMethod = errorObject.getClass().getMethod("getDescription");
			Object description = getDescriptionMethod.invoke(errorObject);
			if (description != null) {
				return String.valueOf(description);
			}
		} catch (Exception ignored) {
			// Fall back to toString if getDescription is unavailable.
		}

		return String.valueOf(errorObject);
	}

	///////////////////////////////////////////////////////////////////////////////////////////////////////////////
	// --> Set Data Sending Enabled <--
	///////////////////////////////////////////////////////////////////////////////////////////////////////////////

	// No helpers required for setDataSendingEnabled

	///////////////////////////////////////////////////////////////////////////////////////////////////////////////
	// --> Get Startup Params <--
	///////////////////////////////////////////////////////////////////////////////////////////////////////////////

	private java.util.List<String> resolveStartupParamsKeys(
			final Class<?> startupParamsCallbackClass,
			final java.util.List<String> requestedKeys
	) {
		if (requestedKeys != null && !requestedKeys.isEmpty()) {
			return requestedKeys;
		}

		java.util.List<String> defaultKeys = new java.util.ArrayList<>();
		defaultKeys.add(resolveStartupParamsConstant(startupParamsCallbackClass, "APPMETRICA_UUID", "appmetrica_uuid"));
		defaultKeys.add(resolveStartupParamsConstant(startupParamsCallbackClass, "APPMETRICA_DEVICE_ID", "appmetrica_device_id"));
		defaultKeys.add(resolveStartupParamsConstant(startupParamsCallbackClass, "APPMETRICA_DEVICE_ID_HASH", "appmetrica_device_id_hash"));
		return defaultKeys;
	}

	private String resolveStartupParamsConstant(
			final Class<?> startupParamsCallbackClass,
			final String fieldName,
			final String fallback
	) {
		try {
			Field field = startupParamsCallbackClass.getField(fieldName);
			if (java.lang.reflect.Modifier.isStatic(field.getModifiers())) {
				Object value = field.get(null);
				if (value != null) {
					return String.valueOf(value);
				}
			}
		} catch (Exception ignored) {
			// Fall back to a known key string.
		}

		return fallback;
	}

	// AppMetrica's StartupParamsCallback.Result exposes uuid/deviceId/deviceIdHash/parameters as
	// PUBLIC FIELDS (not getters) - confirmed against the real SDK AAR via javap. Read those directly;
	// fall back to getter-reflection for any other/older SDK shape. Each StartupParamsItem inside the
	// parameters map does expose getId()/getStatus()/getErrorDetails(), so that part reuses the same
	// generic getter-based serializer.
	private JSONObject serializeStartupParamsResult(final Object resultObject) {
		JSONObject json = new JSONObject();
		if (resultObject == null) {
			return json;
		}

		try {
			boolean matchedKnownShape = false;

			Object uuid = readPublicField(resultObject, "uuid");
			if (uuid != null) {
				json.put("uuid", String.valueOf(uuid));
				matchedKnownShape = true;
			}

			Object deviceId = readPublicField(resultObject, "deviceId");
			if (deviceId != null) {
				json.put("deviceId", String.valueOf(deviceId));
				matchedKnownShape = true;
			}

			Object deviceIdHash = readPublicField(resultObject, "deviceIdHash");
			if (deviceIdHash != null) {
				json.put("deviceIdHash", String.valueOf(deviceIdHash));
				matchedKnownShape = true;
			}

			Object parameters = readPublicField(resultObject, "parameters");
			if (parameters instanceof Map) {
				JSONObject parametersJson = new JSONObject();
				for (Map.Entry<?, ?> entry : ((Map<?, ?>) parameters).entrySet()) {
					if (entry.getKey() == null) {
						continue;
					}
					parametersJson.put(String.valueOf(entry.getKey()), serializeObjectViaGetters(entry.getValue()));
				}
				json.put("parameters", parametersJson);
				matchedKnownShape = true;
			}

			if (!matchedKnownShape) {
				return serializeObjectViaGetters(resultObject);
			}
		} catch (Exception e) {
			Log.w(TAG, "serializeStartupParamsResult failed", e);
		}

		return json;
	}

	private Object readPublicField(final Object target, final String fieldName) {
		try {
			return target.getClass().getField(fieldName).get(target);
		} catch (Exception ignored) {
			return null;
		}
	}

	private String extractStartupParamsReason(final Object reasonObject) {
		if (reasonObject == null) {
			return "Unknown";
		}

		Object value = readPublicField(reasonObject, "value");
		return value != null ? String.valueOf(value) : String.valueOf(reasonObject);
	}

	// Generic zero-arg getter/is-prefixed reflection; used for objects that DO expose getters
	// (e.g. StartupParamsItem) or as a last-resort fallback for unrecognized result shapes.
	private JSONObject serializeObjectViaGetters(final Object valueObject) {
		JSONObject json = new JSONObject();
		if (valueObject == null) {
			return json;
		}

		try {
			Method[] methods = valueObject.getClass().getMethods();
			for (Method method : methods) {
				if (method.getParameterCount() != 0) {
					continue;
				}

				String methodName = method.getName();
				if ("getClass".equals(methodName)) {
					continue;
				}

				if (!(methodName.startsWith("get") || methodName.startsWith("is"))) {
					continue;
				}

				Object value;
				try {
					value = method.invoke(valueObject);
				} catch (Exception invokeError) {
					continue;
				}

				String key = methodName;
				if (methodName.startsWith("get") && methodName.length() > 3) {
					key = Character.toLowerCase(methodName.charAt(3)) + methodName.substring(4);
				} else if (methodName.startsWith("is") && methodName.length() > 2) {
					key = Character.toLowerCase(methodName.charAt(2)) + methodName.substring(3);
				}

				if (value == null || value instanceof Number || value instanceof Boolean || value instanceof String) {
					json.put(key, value);
				} else {
					json.put(key, String.valueOf(value));
				}
			}
		} catch (Exception e) {
			Log.w(TAG, "serializeObjectViaGetters fallback", e);
		}

		return json;
	}

	///////////////////////////////////////////////////////////////////////////////////////////////////////////////
	// Cordova Tools
	///////////////////////////////////////////////////////////////////////////////////////////////////////////////

	private void fireEventTrigger(final String event) {
		final CordovaWebView view = this.webview;
		cordova.getActivity().runOnUiThread(() -> {
			final String output = "javascript:" +
					"cordova.fireWindowEvent(" +
					"'%s'" +
					");";
			view.loadUrl(String.format(output, event));
		});
	}

	private void fireEventTrigger(final String event, final JSONObject data) {
		final CordovaWebView view = this.webview;
		cordova.getActivity().runOnUiThread(() -> {
			final String output = "javascript:" +
					"cordova.fireWindowEvent(" +
					"'%s'" +
					", " +
					"%s" +
					");";
			view.loadUrl(String.format(output, event, data.toString()));
		});
	}

	// New overloaded method to handle Map<?, ?>
	private void fireEventTrigger(final String event, final Map<String, ?> dataMap) {
		if (dataMap == null) {
			// Optionally, you could send an empty JSONObject or handle it differently
			fireEventTrigger(event, new JSONObject());
			return;
		}

		JSONObject jsonData = new JSONObject();
		for (Map.Entry<String, ?> entry : dataMap.entrySet()) {
			try {
				jsonData.put(entry.getKey(), entry.getValue());
			} catch (JSONException e) {
				Log.e(TAG, "Error converting Map to JSONObject for event: " + event, e);
				// Optionally, send an error event or a simplified JSON object
				try {
					JSONObject errorJson = new JSONObject();
					errorJson.put("error", "Failed to convert data for event: " + event);
					errorJson.put("exceptionMessage", e.getMessage());
					fireEventTrigger(event, errorJson); // Send a JSON object indicating the error
				} catch (JSONException je) {
					// Fallback if even creating the error JSON fails
					fireEventTrigger(event); // Send event without data
				}
				return; // Stop processing this event if a conversion error occurs
			}
		}
		fireEventTrigger(event, jsonData);
	}

	///////////////////////////////////////////////////////////////////////////////////////////////////////////////
}