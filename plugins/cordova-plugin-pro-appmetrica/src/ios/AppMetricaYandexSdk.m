#import "AppMetricaYandexSdk.h"
#import <objc/message.h>
#import <dlfcn.h>

#pragma mark - Constants

static NSString *const TAG = @"AppMetricaYandexSdk";
static NSString *const API_KEY = @"YOUR_APPMETRICA_API_KEY";

static NSString *const EVENT_ON_DEFERRED_DEEPLINK_LOADED = @"onAppMetricaDeferredDeeplinkLoaded";
static NSString *const EVENT_ON_DEFERRED_DEEPLINK_ERROR = @"onAppMetricaDeferredDeeplinkError";
static NSString *const EVENT_ON_DEFERRED_DEEPLINK_PARAMETERS_LOADED = @"onAppMetricaDeferredDeeplinkParametersLoaded";
static NSString *const EVENT_ON_DEFERRED_DEEPLINK_PARAMETERS_ERROR = @"onAppMetricaDeferredDeeplinkParametersError";

@interface AppMetricaYandexSdk ()

@property (nonatomic, assign) BOOL isDebug;

@end

@implementation AppMetricaYandexSdk

#pragma mark - Cordova Methods

- (void)init:(CDVInvokedUrlCommand *)command {
    [self debugLog:[NSString stringWithFormat:@"receive init args=%@", [self logStringFromObject:command.arguments]]];
    // ── 14-arg bridge contract (indices 0–13) ──────────────────────────────────
    //  0  apiKey                          → stringArg index:0
    //  1  isLocationTracking              → boolArg index:1  (config)
    //  2  sessionTimeoutInSecs            → intArg  index:2  (config)
    //  3  isActivityAutoTracking          → boolArg index:3  (config.sessionsAutoTracking)
    //  4  isLoggingEnabled                → boolArg index:4  (config.logs)
    //  5  isCrashReportingEnabled         → boolArg index:5  (post-activation opt-out)
    //  6  isAdvIdentifiersTracking        → boolArg index:6  (config)
    //  7  appVersion                      → stringArg index:7 (config)
    //  8  isToHandleFirstActivationUpdate → Android-only, ignored on iOS
    //  9  handleFirstActivationAsUpdate   → boolArg index:9  (config: treat launch as update)
    // 10  isWithDataSendingEnabled        → boolArg index:10 (config, applied at init)
    // 11  isNativeCrashReportingEnabled   → iOS doesn't expose separately, ignored
    // 12  isDebug                         → boolArg index:12 (self.isDebug)
    // 13  customLocation                  → dict  index:13 (config.customLocation, optional)
    // ───────────────────────────────────────────────────────────────────────────

    NSString *apiKey = [self stringArg:command index:0 fallback:API_KEY];
    self.isDebug = [self boolArg:command index:12 fallback:NO];
    BOOL isDataSendingEnabled = [self boolArg:command index:10 fallback:YES];

    [self debugLogSent:@"init" payload:@{
        @"apiKey": apiKey ?: @"",
        @"isDataSendingEnabled": @(isDataSendingEnabled)
    }];

    if ([apiKey isEqualToString:API_KEY]) {
        [self debugLog:@"init is using the placeholder AppMetrica API key. Set a real apiKey in JS options to avoid misconfiguration."];
    }

    Class appMetricaClass = [self appMetricaClass];
    if (appMetricaClass == Nil) {
        [self sendError:@"AppMetrica iOS class is not available." callbackId:command.callbackId];
        [self debugLogRejected:@"init" reason:@"AppMetrica iOS class is not available."];
        return;
    }

    @try {
        // Send to AppMetrica the configuration object built from the JS args. 
        // If the iOS SDK version is too old to support configuration, it will be nil and we will fall back to the legacy activateWithApiKey: call.
        id configuration = [self buildAppMetricaConfiguration:command apiKey:apiKey];

        // Log the full resolved config sent to AppMetrica (parity with Android).
        if (configuration != nil) {
            [self debugLog:[NSString stringWithFormat:@"init config built: %@", configuration]];
        }

        BOOL activated = NO;

        if (configuration != nil) { // Prefer the newer configuration-based activation if available.
            activated = [self invokeClassSelector:@"activateWithConfiguration:" onClass:appMetricaClass args:@[configuration] returnValue:nil];
            if (!activated) { // Fallback to the older activateWithConfig: selector if the newer activateWithConfiguration: is unavailable.
        activated = [self invokeClassSelector:@"activateWithConfig:" onClass:appMetricaClass args:@[configuration] returnValue:nil];
            }
        }

        if (!activated) { // Fallback to legacy activateWithApiKey: if configuration-based activation is unavailable.
            activated = [self invokeClassSelector:@"activateWithApiKey:" onClass:appMetricaClass args:@[apiKey] returnValue:nil];
        }

        if (!activated) { // SDK 5.x selector spelling: activateWithAPIKey:.
            activated = [self invokeClassSelector:@"activateWithAPIKey:" onClass:appMetricaClass args:@[apiKey] returnValue:nil];
        }

        if (!activated) { // If all activation attempts failed, report an error.
        [self sendError:@"AppMetrica activation API is unavailable on this iOS SDK version." callbackId:command.callbackId];

        [self debugLogRejected:@"init" reason:@"AppMetrica activation API is unavailable on this iOS SDK version."];
            return;
        }

        BOOL dataSendingApplied = [self setDataSendingEnabledInternal:isDataSendingEnabled];
        [self debugLog:[NSString stringWithFormat:@"init dataSending requested=%@, applied=%@", isDataSendingEnabled ? @"true" : @"false", dataSendingApplied ? @"true" : @"false"]];
        if (!dataSendingApplied) { // If the data sending setting could not be applied, log a warning but do not fail the init call.
            [self debugLog:[NSString stringWithFormat:@"init activated AppMetrica, but failed to apply setDataSendingEnabled(%@). You can retry using setDataSendingEnabled later.", isDataSendingEnabled ? @"true" : @"false"]];
        }

        // ── Crash reporting opt-out (documented API) ──────────────────────────
        // Crashes are ON by default. If isCrashReportingEnabled is explicitly NO,
        // use the separate AMAAppMetricaCrashes module to disable auto tracking.
        BOOL isCrashReportingEnabled = [self boolArg:command index:5 fallback:YES];
        if (!isCrashReportingEnabled) {
            [self debugLog:@"init disabling crash auto-tracking via AMAAppMetricaCrashesConfiguration."];
            BOOL crashOptOutApplied = [self setCrashReportingEnabledInternal:NO];
            [self debugLog:[NSString stringWithFormat:@"init crashReporting opt-out applied=%@", crashOptOutApplied ? @"true" : @"false"]];
        }

        [self sendOK:@"AppMetricaYandexSdk initialized successfully." callbackId:command.callbackId];
    } @catch (NSException *exception) {
        NSString *message = [NSString stringWithFormat:@"AppMetricaYandexSdk init failed: %@", exception.reason ?: @"Unknown error"];
        [self sendError:message callbackId:command.callbackId];

        [self debugLog:[NSString stringWithFormat:@"init exception reason=%@", exception.reason ?: @"Unknown error"]];
    }
}

- (void)reportEvent:(CDVInvokedUrlCommand *)command {
    [self debugLog:[NSString stringWithFormat:@"receive reportEvent args=%@", [self logStringFromObject:command.arguments]]];
    NSString *eventName = [self stringArg:command index:0 fallback:@""];
    if (eventName.length == 0) {
        [self sendError:@"reportEvent requires eventName at args[0]." callbackId:command.callbackId];

        [self debugLogRejected:@"reportEvent" reason:@"eventName is empty."];
        return;
    }

    id eventValues = [command argumentAtIndex:1 withDefault:nil];
    BOOL ok = NO;

    // If eventValues is a dictionary or array, send it directly. 
    // If it's a single value, wrap it in a dictionary with key "value". 
    // If it's nil or NSNull, send nil parameters.
    if ([eventValues isKindOfClass:[NSDictionary class]] || [eventValues isKindOfClass:[NSArray class]]) {
        ok = [self reportEventInternal:eventName parameters:eventValues];
    } else if (eventValues != nil && ![eventValues isKindOfClass:[NSNull class]]) {
        ok = [self reportEventInternal:eventName parameters:@{ @"value": eventValues }];
    } else {
        ok = [self reportEventInternal:eventName parameters:nil];
    }

    [self debugLogSent:@"reportEvent" payload:@{
        @"eventName": eventName,
        @"eventValues": eventValues ?: [NSNull null]
    }];

    if (ok) {
        [self sendOK:command.callbackId];
        [self debugLog:@"reportEvent succeeded"];
    } else {
        [self sendError:@"reportEvent failed: AppMetrica API unavailable." callbackId:command.callbackId];
        [self debugLogRejected:@"reportEvent" reason:@"AppMetrica API unavailable."];
    }
}

- (void)reportError:(CDVInvokedUrlCommand *)command {
    [self debugLog:[NSString stringWithFormat:@"receive reportError args=%@", [self logStringFromObject:command.arguments]]];
    NSString *message = [self stringArg:command index:0 fallback:@""];
    NSDictionary *payload = [command argumentAtIndex:1 withDefault:nil andClass:[NSDictionary class]];

    NSString *groupIdentifier = [self firstNonEmptyString:payload keys:@[@"groupIdentifier", @"groupId", @"group"]];
    if (message.length == 0) {
        message = [self firstNonEmptyString:payload keys:@[@"message", @"eventName"]];
    }

    if (message.length == 0) {
        [self sendError:@"reportError requires message at args[0] or payload.message." callbackId:command.callbackId];

        [self debugLogRejected:@"reportError" reason:@"message is empty and payload.message is missing."];
        return;
    }

    // AMAError construction + native reporting can take ~100ms on first use;
    // resolve off the main thread (sendPluginResult is thread-safe).
    NSString *callbackId = command.callbackId;
    dispatch_async(dispatch_get_global_queue(QOS_CLASS_DEFAULT, 0), ^{
        // Attempt to report the error using the native AppMetrica API. If unavailable, fall back to reporting a compatibility event.
        NSString *errorMessage = @"";
        BOOL ok = [self reportErrorNativeWithMessage:message groupIdentifier:groupIdentifier payload:payload errorMessage:&errorMessage];

        // If the native error reporting API is unavailable, fall back to reporting a compatibility event with the error details.
        if (!ok) {
            // Compatibility fallback for older SDKs with no native error API exposed.
            NSMutableDictionary *errorPayload = [NSMutableDictionary dictionary];
            errorPayload[@"message"] = message;
            if (groupIdentifier.length > 0) {
                errorPayload[@"groupIdentifier"] = groupIdentifier;
            }
            if (payload != nil) {
                errorPayload[@"payload"] = payload;
            }
            [self debugLog:@"reportError native path unavailable, attempting compatibility fallback event appmetrica_error."];
            ok = [self reportEventInternal:@"appmetrica_error" parameters:errorPayload];
        }

        [self debugLogSent:@"reportError" payload:@{
            @"message": message,
            @"groupIdentifier": groupIdentifier ?: @"",
            @"payload": payload ?: [NSNull null]
        }];

        if (ok) {
            [self sendOK:callbackId];
            [self debugLog:@"reportError succeeded"];
        } else {
            [self sendError:[NSString stringWithFormat:@"reportError failed: %@", errorMessage.length > 0 ? errorMessage : @"AppMetrica API unavailable."] callbackId:callbackId];

            [self debugLogRejected:@"reportError" reason:errorMessage.length > 0 ? errorMessage : @"AppMetrica API unavailable."];
        }
    });
}

- (void)sendEventsBuffer:(CDVInvokedUrlCommand *)command {
    [self debugLog:[NSString stringWithFormat:@"receive sendEventsBuffer args=%@", [self logStringFromObject:command.arguments]]];
    Class appMetricaClass = [self appMetricaClass];
    BOOL ok = [self invokeClassSelector:@"sendEventsBuffer" onClass:appMetricaClass args:@[] returnValue:nil];
    [self debugLogSent:@"sendEventsBuffer" payload:@{}];

    if (ok) {
        [self sendOK:command.callbackId];
        [self debugLog:@"sendEventsBuffer succeeded"];
    } else {
        [self sendError:@"sendEventsBuffer is unavailable on this AppMetrica iOS SDK version." callbackId:command.callbackId];
        [self debugLogRejected:@"sendEventsBuffer" reason:@"API unavailable on current iOS SDK version."];
    }
}

- (void)setUserProfileID:(CDVInvokedUrlCommand *)command {
    [self debugLog:[NSString stringWithFormat:@"receive setUserProfileID args=%@", [self logStringFromObject:command.arguments]]];
    NSString *userProfileID = [self stringArg:command index:0 fallback:@""];
    if (userProfileID.length == 0) {
        [self sendError:@"setUserProfileID requires a non-empty value at args[0]." callbackId:command.callbackId];

        [self debugLogRejected:@"setUserProfileID" reason:@"userProfileID is empty."];
        return;
    }

    Class appMetricaClass = [self appMetricaClass];
    BOOL ok = [self invokeClassSelector:@"setUserProfileID:" onClass:appMetricaClass args:@[userProfileID] returnValue:nil];
    [self debugLogSent:@"setUserProfileID" payload:@{ @"userProfileID": userProfileID }];

    if (ok) {
        [self sendOK:command.callbackId];
        [self debugLog:@"setUserProfileID succeeded"];
    } else {
        [self sendError:@"setUserProfileID failed: AppMetrica API unavailable." callbackId:command.callbackId];
        [self debugLogRejected:@"setUserProfileID" reason:@"AppMetrica API unavailable."];
    }
}

- (void)reportUserProfile:(CDVInvokedUrlCommand *)command {
    [self debugLog:[NSString stringWithFormat:@"receive reportUserProfile args=%@", [self logStringFromObject:command.arguments]]];
    NSDictionary *payload = [command argumentAtIndex:0 withDefault:nil andClass:[NSDictionary class]];
    if (payload == nil) {
        [self sendError:@"reportUserProfile requires a JSON object at args[0]." callbackId:command.callbackId];

        [self debugLogRejected:@"reportUserProfile" reason:@"payload is not a JSON object."];
        return;
    }

    NSString *errorMessage = @"";
    BOOL ok = [self reportUserProfileNativeFromPayload:payload apiKey:@"" errorMessage:&errorMessage];

    if (!ok) {
        // Compatibility fallback to preserve existing behavior if native profile APIs are unavailable.
        [self debugLog:@"reportUserProfile native path unavailable, attempting compatibility fallback event appmetrica_user_profile."];
        ok = [self reportEventInternal:@"appmetrica_user_profile" parameters:payload];
    }

    [self debugLogSent:@"reportUserProfile" payload:payload];

    if (ok) {
        [self sendOK:command.callbackId];
        [self debugLog:@"reportUserProfile succeeded"];
    } else {
        [self sendError:[NSString stringWithFormat:@"reportUserProfile failed: %@", errorMessage.length > 0 ? errorMessage : @"AppMetrica API unavailable."] callbackId:command.callbackId];

        [self debugLogRejected:@"reportUserProfile" reason:errorMessage.length > 0 ? errorMessage : @"AppMetrica API unavailable."];
    }
}

- (void)reportEcommerce:(CDVInvokedUrlCommand *)command {
    [self debugLog:[NSString stringWithFormat:@"receive reportEcommerce args=%@", [self logStringFromObject:command.arguments]]];
    NSDictionary *ecommerceData = [command argumentAtIndex:0 withDefault:nil andClass:[NSDictionary class]];
    if (ecommerceData == nil) {
        [self sendError:@"reportEcommerce requires a JSON object at args[0]." callbackId:command.callbackId];

        [self debugLogRejected:@"reportEcommerce" reason:@"ecommerceData is not a JSON object."];
        return;
    }

    NSString *eventType = [[ecommerceData[@"eventType"] description] lowercaseString];
    if (eventType.length == 0) {
        [self sendError:@"reportEcommerce requires an eventType field (showProductDetails, showProductCard, addCartItem, removeCartItem, beginCheckout, purchase, showScreen)." callbackId:command.callbackId];
        [self debugLogRejected:@"reportEcommerce" reason:@"eventType is missing."];
        return;
    }

    NSString *shapeError = @"";
    if (![self validateEcommercePayloadShape:ecommerceData eventType:eventType errorMessage:&shapeError]) {
        [self sendError:[NSString stringWithFormat:@"reportEcommerce failed: %@", shapeError.length > 0 ? shapeError : @"Invalid ecommerce JSON shape."] callbackId:command.callbackId];

        [self debugLogRejected:@"reportEcommerce" reason:shapeError.length > 0 ? shapeError : @"Invalid ecommerce JSON shape."];
        return;
    }

    NSString *apiKey = [self stringArg:command index:1 fallback:@""];
    NSString *errorMessage = @"";
    BOOL ok = [self reportEcommerceNativeFromPayload:ecommerceData apiKey:apiKey errorMessage:&errorMessage];

    if (!ok) {
        // Compatibility fallback to preserve existing behavior if native e-commerce APIs are unavailable.
        NSMutableDictionary *params = [NSMutableDictionary dictionaryWithDictionary:ecommerceData];
        params[@"_eventType"] = eventType;
        [self debugLog:@"reportEcommerce native path unavailable, attempting compatibility fallback event appmetrica_ecommerce."];
        ok = [self reportEventInternal:@"appmetrica_ecommerce" parameters:params];
    }

    [self debugLogSent:@"reportEcommerce" payload:@{
        @"eventType": eventType,
        @"event": ecommerceData,
        @"withReporter": @(apiKey.length > 0)
    }];

    if (ok) {
        [self sendOK:command.callbackId];
        [self debugLog:@"reportEcommerce succeeded"];
    } else {
        [self sendError:[NSString stringWithFormat:@"reportEcommerce failed: %@", errorMessage.length > 0 ? errorMessage : @"AppMetrica API unavailable."] callbackId:command.callbackId];

        [self debugLogRejected:@"reportEcommerce" reason:errorMessage.length > 0 ? errorMessage : @"AppMetrica API unavailable."];
    }
}

- (void)reportRevenue:(CDVInvokedUrlCommand *)command {
    [self debugLog:[NSString stringWithFormat:@"receive reportRevenue args=%@", [self logStringFromObject:command.arguments]]];
    NSDictionary *revenue = [command argumentAtIndex:0 withDefault:nil andClass:[NSDictionary class]];
    if (revenue == nil) {
        [self sendError:@"reportRevenue requires a JSON object at args[0]." callbackId:command.callbackId];

        [self debugLogRejected:@"reportRevenue" reason:@"revenue is not a JSON object."];
        return;
    }

    NSString *apiKey = [self stringArg:command index:1 fallback:@""];
    NSString *errorMessage = @"";
    BOOL ok = [self reportRevenueNativeWithRevenue:revenue receipt:nil apiKey:apiKey errorMessage:&errorMessage];

    [self debugLogSent:@"reportRevenue" payload:@{
        @"revenue": revenue,
        @"withReporter": @(apiKey.length > 0)
    }];

    if (ok) {
        [self sendOK:command.callbackId];
        [self debugLog:@"reportRevenue succeeded"];
    } else {
        [self sendError:[NSString stringWithFormat:@"reportRevenue failed: %@", errorMessage.length > 0 ? errorMessage : @"AppMetrica API unavailable."] callbackId:command.callbackId];

        [self debugLogRejected:@"reportRevenue" reason:errorMessage.length > 0 ? errorMessage : @"AppMetrica API unavailable."];
    }
}

- (void)reportRevenueWithValidation:(CDVInvokedUrlCommand *)command {
    [self debugLog:[NSString stringWithFormat:@"receive reportRevenueWithValidation args=%@", [self logStringFromObject:command.arguments]]];
    NSDictionary *revenue = [command argumentAtIndex:0 withDefault:nil andClass:[NSDictionary class]];
    NSDictionary *receipt = [command argumentAtIndex:1 withDefault:nil andClass:[NSDictionary class]];

    if (revenue == nil) {
        [self sendError:@"reportRevenueWithValidation requires revenue JSON at args[0]." callbackId:command.callbackId];

        [self debugLogRejected:@"reportRevenueWithValidation" reason:@"revenue is not a JSON object."];
        return;
    }

    if (receipt == nil) {
        [self sendError:@"reportRevenueWithValidation requires receipt JSON at args[1]." callbackId:command.callbackId];

        [self debugLogRejected:@"reportRevenueWithValidation" reason:@"receipt is not a JSON object."];
        return;
    }

    NSString *apiKey = [self stringArg:command index:2 fallback:@""];
    NSString *errorMessage = @"";
    BOOL ok = [self reportRevenueNativeWithRevenue:revenue receipt:receipt apiKey:apiKey errorMessage:&errorMessage];

    [self debugLogSent:@"reportRevenueWithValidation" payload:@{
        @"revenue": revenue,
        @"receipt": receipt,
        @"withReporter": @(apiKey.length > 0)
    }];

    if (ok) {
        [self sendOK:command.callbackId];
        [self debugLog:@"reportRevenueWithValidation succeeded"];
    } else {
        [self sendError:[NSString stringWithFormat:@"reportRevenueWithValidation failed: %@", errorMessage.length > 0 ? errorMessage : @"AppMetrica API unavailable."] callbackId:command.callbackId];

        [self debugLogRejected:@"reportRevenueWithValidation" reason:errorMessage.length > 0 ? errorMessage : @"AppMetrica API unavailable."];
    }
}

- (void)reportAdRevenue:(CDVInvokedUrlCommand *)command {
    [self debugLog:[NSString stringWithFormat:@"receive reportAdRevenue args=%@", [self logStringFromObject:command.arguments]]];
    NSDictionary *adRevenue = [command argumentAtIndex:0 withDefault:nil andClass:[NSDictionary class]];
    if (adRevenue == nil) {
        [self sendError:@"reportAdRevenue requires a JSON object at args[0]." callbackId:command.callbackId];

        [self debugLogRejected:@"reportAdRevenue" reason:@"adRevenue is not a JSON object."];
        return;
    }

    NSString *apiKey = [self stringArg:command index:1 fallback:@""];
    NSString *errorMessage = @"";
    BOOL ok = [self reportAdRevenueNativeFromPayload:adRevenue apiKey:apiKey errorMessage:&errorMessage];

    if (!ok) {
        // Compatibility fallback to preserve existing behavior if native ad-revenue APIs are unavailable.
        [self debugLog:@"reportAdRevenue native path unavailable, attempting compatibility fallback event appmetrica_ad_revenue."];
        ok = [self reportEventInternal:@"appmetrica_ad_revenue" parameters:adRevenue];
    }

    [self debugLogSent:@"reportAdRevenue" payload:@{
        @"adRevenue": adRevenue,
        @"withReporter": @(apiKey.length > 0)
    }];

    if (ok) {
        [self sendOK:command.callbackId];
        [self debugLog:@"reportAdRevenue succeeded"];
    } else {
        [self sendError:[NSString stringWithFormat:@"reportAdRevenue failed: %@", errorMessage.length > 0 ? errorMessage : @"AppMetrica API unavailable."] callbackId:command.callbackId];

        [self debugLogRejected:@"reportAdRevenue" reason:errorMessage.length > 0 ? errorMessage : @"AppMetrica API unavailable."];
    }
}

- (void)requestDeferredDeeplink:(CDVInvokedUrlCommand *)command {
    [self debugLog:[NSString stringWithFormat:@"receive requestDeferredDeeplink args=%@", [self logStringFromObject:command.arguments]]];
    [self debugLogSent:@"requestDeferredDeeplink" payload:@{ @"registered": @YES }];
    [self requestDeferredDeeplinkInternal];
    [self sendOK:command.callbackId];
    [self debugLog:@"requestDeferredDeeplink succeeded"];
}

- (void)requestDeferredDeeplinkParameters:(CDVInvokedUrlCommand *)command {
    [self debugLog:[NSString stringWithFormat:@"receive requestDeferredDeeplinkParameters args=%@", [self logStringFromObject:command.arguments]]];
    [self debugLogSent:@"requestDeferredDeeplinkParameters" payload:@{ @"registered": @YES }];
    [self requestDeferredDeeplinkParametersInternal];
    [self sendOK:command.callbackId];
    [self debugLog:@"requestDeferredDeeplinkParameters succeeded"];
}

- (void)setDataSendingEnabled:(CDVInvokedUrlCommand *)command {
    [self debugLog:[NSString stringWithFormat:@"receive setDataSendingEnabled args=%@", [self logStringFromObject:command.arguments]]];
    BOOL isEnabled = [self boolArg:command index:0 fallback:YES];
    BOOL ok = [self setDataSendingEnabledInternal:isEnabled];
    [self debugLogSent:@"setDataSendingEnabled" payload:@{ @"isEnabled": @(isEnabled) }];
    

    if (ok) {
        [self sendOK:command.callbackId];
        [self debugLog:@"setDataSendingEnabled succeeded"];
    } else {
        [self sendError:@"setDataSendingEnabled failed: AppMetrica API unavailable." callbackId:command.callbackId];
        [self debugLogRejected:@"setDataSendingEnabled" reason:@"AppMetrica API unavailable."];
    }
}

- (void)setLocationTrackingEnabled:(CDVInvokedUrlCommand *)command {
    [self debugLog:[NSString stringWithFormat:@"receive setLocationTrackingEnabled args=%@", [self logStringFromObject:command.arguments]]];
    BOOL isEnabled = [self boolArg:command index:0 fallback:YES];
    Class appMetricaClass = [self appMetricaClass];

    // Docs: AMAAppMetrica.locationTrackingEnabled = NO / setLocationTrackingEnabled:
    BOOL ok = [self invokeClassSelector:@"setLocationTrackingEnabled:" onClass:appMetricaClass args:@[@(isEnabled)] returnValue:nil];
    [self debugLogSent:@"setLocationTrackingEnabled" payload:@{ @"isEnabled": @(isEnabled) }];

    if (ok) {
        [self sendOK:command.callbackId];
        [self debugLog:@"setLocationTrackingEnabled succeeded"];
    } else {
        [self sendError:@"setLocationTrackingEnabled failed: AppMetrica API unavailable." callbackId:command.callbackId];
        [self debugLogRejected:@"setLocationTrackingEnabled" reason:@"AppMetrica API unavailable."];
    }
}

- (void)setCustomLocation:(CDVInvokedUrlCommand *)command {
    [self debugLog:[NSString stringWithFormat:@"receive setCustomLocation args=%@", [self logStringFromObject:command.arguments]]];

    // Bridge contract: args[0] = latitude, args[1] = longitude, args[2] = isReset (bool).
    // Legacy payloads of [latitude, longitude] (no flag) are still supported.
    BOOL isReset = [self boolArg:command index:2 fallback:NO];

    // isReset (or too few args) means reset to auto-detection.
    if (isReset || command.arguments.count < 2) {
        Class appMetricaClass = [self appMetricaClass];
        // Docs: pass nil to reset.
        BOOL ok = [self invokeClassSelector:@"setCustomLocation:" onClass:appMetricaClass args:@[[NSNull null]] returnValue:nil];
        [self debugLogSent:@"setCustomLocation" payload:@{ @"reset": @YES }];
        if (ok) {
            [self sendOK:command.callbackId];
            [self debugLog:@"setCustomLocation reset to auto succeeded"];
        } else {
            [self sendError:@"setCustomLocation reset failed: AppMetrica API unavailable." callbackId:command.callbackId];
            [self debugLogRejected:@"setCustomLocation" reason:@"AppMetrica API unavailable for reset."];
        }
        return;
    }

    id latValue = [command argumentAtIndex:0 withDefault:nil andClass:[NSNumber class]];
    id lonValue = [command argumentAtIndex:1 withDefault:nil andClass:[NSNumber class]];
    double lat = [latValue respondsToSelector:@selector(doubleValue)] ? [latValue doubleValue] : 0.0;
    double lon = [lonValue respondsToSelector:@selector(doubleValue)] ? [lonValue doubleValue] : 0.0;

    // Docs: AMAAppMetrica.customLocation = [[CLLocation alloc] initWithLatitude:lat longitude:lon];
    Class clLocationClass = NSClassFromString(@"CLLocation");
    if (clLocationClass == Nil) {
        [self sendError:@"setCustomLocation failed: CLLocation class not available." callbackId:command.callbackId];
        [self debugLogRejected:@"setCustomLocation" reason:@"CLLocation class not available."];
        return;
    }

    id location = [[clLocationClass alloc] init];
    id initialized = [self invokeInstanceSelectorReturningObject:@"initWithLatitude:longitude:" target:location args:@[@(lat), @(lon)]];
    if (initialized == nil) {
        [self sendError:@"setCustomLocation failed: could not create CLLocation." callbackId:command.callbackId];
        [self debugLogRejected:@"setCustomLocation" reason:@"initWithLatitude:longitude: returned nil."];
        return;
    }

    Class appMetricaClass = [self appMetricaClass];
    BOOL ok = [self invokeClassSelector:@"setCustomLocation:" onClass:appMetricaClass args:@[initialized] returnValue:nil];
    [self debugLogSent:@"setCustomLocation" payload:@{ @"latitude": @(lat), @"longitude": @(lon) }];

    if (ok) {
        [self sendOK:command.callbackId];
        [self debugLog:@"setCustomLocation succeeded"];
    } else {
        [self sendError:@"setCustomLocation failed: AppMetrica API unavailable." callbackId:command.callbackId];
        [self debugLogRejected:@"setCustomLocation" reason:@"AppMetrica API unavailable."];
    }
}

- (void)resumeSession:(CDVInvokedUrlCommand *)command {
    [self debugLog:[NSString stringWithFormat:@"receive resumeSession args=%@", [self logStringFromObject:command.arguments]]];
    // Docs: [AMAAppMetrica resumeSession]
    Class appMetricaClass = [self appMetricaClass];
    BOOL ok = [self invokeClassSelector:@"resumeSession" onClass:appMetricaClass args:@[] returnValue:nil];
    if (ok) {
        [self sendOK:command.callbackId];
    } else {
        [self sendError:@"resumeSession failed: AppMetrica API unavailable." callbackId:command.callbackId];
    }
}

- (void)pauseSession:(CDVInvokedUrlCommand *)command {
    [self debugLog:[NSString stringWithFormat:@"receive pauseSession args=%@", [self logStringFromObject:command.arguments]]];
    // Docs: [AMAAppMetrica pauseSession]
    Class appMetricaClass = [self appMetricaClass];
    BOOL ok = [self invokeClassSelector:@"pauseSession" onClass:appMetricaClass args:@[] returnValue:nil];
    if (ok) {
        [self sendOK:command.callbackId];
    } else {
        [self sendError:@"pauseSession failed: AppMetrica API unavailable." callbackId:command.callbackId];
    }
}

- (void)getStartupParams:(CDVInvokedUrlCommand *)command {
    [self debugLog:[NSString stringWithFormat:@"receive getStartupParams args=%@", [self logStringFromObject:command.arguments]]];
    NSArray *requestedKeys = [command argumentAtIndex:0 withDefault:nil andClass:[NSArray class]];
    if (requestedKeys == nil) {
        requestedKeys = @[ @"appmetrica_uuid", @"appmetrica_device_id", @"appmetrica_device_id_hash" ];
    }

    [self debugLogSent:@"getStartupParams" payload:@{ @"requestedKeys": requestedKeys }];

    // Resolve off the main thread: the async startup-identifiers fallback can
    // wait up to 2s on a semaphore, which must not block the UI thread.
    // sendPluginResult is thread-safe (CordovaLib dispatches to the main thread).
    NSString *callbackId = command.callbackId;
    dispatch_async(dispatch_get_global_queue(QOS_CLASS_DEFAULT, 0), ^{
        NSDictionary *result = [self startupParamsForRequestedKeys:requestedKeys];
        [self debugLog:[NSString stringWithFormat:@"getStartupParams callback success data=%@", [self logStringFromObject:result]]];

        CDVPluginResult *pluginResult = [CDVPluginResult resultWithStatus:CDVCommandStatus_OK messageAsDictionary:result];
        [self.commandDelegate sendPluginResult:pluginResult callbackId:callbackId];
    });
}

- (void)getNativeAvailabilityReport:(CDVInvokedUrlCommand *)command {
    [self debugLog:[NSString stringWithFormat:@"receive getNativeAvailabilityReport args=%@", [self logStringFromObject:command.arguments]]];
    Class appMetricaClass = [self appMetricaClass];

    BOOL hasReportEvent = [appMetricaClass respondsToSelector:NSSelectorFromString(@"reportEvent:")] || [appMetricaClass respondsToSelector:NSSelectorFromString(@"reportEvent:parameters:")] || [appMetricaClass respondsToSelector:NSSelectorFromString(@"reportEvent:onFailure:")] || [appMetricaClass respondsToSelector:NSSelectorFromString(@"reportEvent:parameters:onFailure:")];
    // SDK 6.x moved error reporting to the AMAAppMetricaCrashes module.
    BOOL hasReportError = [appMetricaClass respondsToSelector:NSSelectorFromString(@"reportError:")] ||
                 [appMetricaClass respondsToSelector:NSSelectorFromString(@"reportError:message:")] ||
                 [appMetricaClass respondsToSelector:NSSelectorFromString(@"reportErrorWithGroupIdentifier:error:")] ||
                 [appMetricaClass respondsToSelector:NSSelectorFromString(@"reportErrorWithGroupIdentifier:message:error:")];
    Class crashesClass = NSClassFromString(@"AMAAppMetricaCrashes");
    if (crashesClass == Nil) {
        crashesClass = NSClassFromString(@"AppMetricaCrashes");
    }
    if (crashesClass != Nil) {
        if ([crashesClass instancesRespondToSelector:NSSelectorFromString(@"reportError:onFailure:")] ||
            [crashesClass instancesRespondToSelector:NSSelectorFromString(@"reportNSError:onFailure:")]) {
            hasReportError = YES;
        }
    }
    BOOL hasReportUserProfile = [appMetricaClass respondsToSelector:NSSelectorFromString(@"reportUserProfile:")] ||
                       [appMetricaClass respondsToSelector:NSSelectorFromString(@"reportUserProfile:onFailure:")];
    BOOL hasReportEcommerce = [appMetricaClass respondsToSelector:NSSelectorFromString(@"reportECommerce:")] ||
                      [appMetricaClass respondsToSelector:NSSelectorFromString(@"reportECommerce:onFailure:")];
    BOOL hasReportRevenue = [appMetricaClass respondsToSelector:NSSelectorFromString(@"reportRevenue:")] ||
                    [appMetricaClass respondsToSelector:NSSelectorFromString(@"reportRevenue:onFailure:")];
    BOOL hasReportAdRevenue = [appMetricaClass respondsToSelector:NSSelectorFromString(@"reportAdRevenue:")] ||
                      [appMetricaClass respondsToSelector:NSSelectorFromString(@"reportAdRevenue:onFailure:")];

    BOOL hasRequestDeferredDeeplink = [appMetricaClass respondsToSelector:NSSelectorFromString(@"requestDeferredDeeplink")] ||
                              [appMetricaClass respondsToSelector:NSSelectorFromString(@"requestDeferredDeeplinkWithCompletion:")] ||
                              [appMetricaClass respondsToSelector:NSSelectorFromString(@"requestDeferredDeeplinkWithCompletionHandler:")];
    BOOL hasRequestDeferredDeeplinkParameters = [appMetricaClass respondsToSelector:NSSelectorFromString(@"requestDeferredDeeplinkParameters")] ||
                                        [appMetricaClass respondsToSelector:NSSelectorFromString(@"requestDeferredDeeplinkParametersWithCompletion:")] ||
                                        [appMetricaClass respondsToSelector:NSSelectorFromString(@"requestDeferredDeeplinkParametersWithCompletionHandler:")];

    BOOL hasReporterResolver = [appMetricaClass respondsToSelector:NSSelectorFromString(@"reporterForAPIKey:")] ||
                      [appMetricaClass respondsToSelector:NSSelectorFromString(@"reporterForApiKey:")];

    BOOL hasRevenueInfoClass = NSClassFromString(@"AMAMutableRevenueInfo") != Nil || NSClassFromString(@"AppMetricaMutableRevenueInfo") != Nil;
    BOOL hasAdRevenueInfoClass = NSClassFromString(@"AMAMutableAdRevenueInfo") != Nil || NSClassFromString(@"AppMetricaMutableAdRevenueInfo") != Nil;
    BOOL hasUserProfileClass = NSClassFromString(@"AMAUserProfile") != Nil || NSClassFromString(@"AppMetricaUserProfile") != Nil;
    BOOL hasUserProfileUpdateClass = NSClassFromString(@"AMAUserProfileUpdate") != Nil || NSClassFromString(@"AppMetricaUserProfileUpdate") != Nil;
    // The SDK exposes e-commerce events through the AMAECommerce factory class
    // (the docs' "AMAECommerceEvent protocol" is not present as a runtime type
    // in SDK 6.2.x).
    BOOL hasEcommerceEventClass = NSClassFromString(@"AMAECommerceEvent") != Nil || NSClassFromString(@"AppMetricaECommerceEvent") != Nil ||
                                  NSProtocolFromString(@"AMAECommerceEvent") != nil || NSProtocolFromString(@"AppMetricaECommerceEvent") != nil ||
                                  NSClassFromString(@"AMAECommerce") != Nil || NSClassFromString(@"AppMetricaECommerce") != Nil;
    BOOL hasCrashesClass = NSClassFromString(@"AMAAppMetricaCrashes") != Nil || NSClassFromString(@"AppMetricaCrashes") != Nil;
    BOOL hasErrorClass = NSClassFromString(@"AMAError") != Nil || NSClassFromString(@"AppMetricaError") != Nil;

    // Check for the documented async startup-identifiers API
    BOOL hasRequestStartupIdentifiers = [appMetricaClass respondsToSelector:NSSelectorFromString(@"requestStartupIdentifiersWithKeys:completionQueue:completionBlock:")] ||
                                [appMetricaClass respondsToSelector:NSSelectorFromString(@"requestStartupIdentifiersWithCompletion:")];

    NSDictionary *report = @{
        @"platform": @"ios",
        @"appMetricaClassAvailable": @(appMetricaClass != Nil),
        @"reportEvent": @(hasReportEvent),
        @"reportError": @(hasReportError),
        @"reportUserProfile": @(hasReportUserProfile),
        @"reportECommerce": @(hasReportEcommerce),
        @"reportRevenue": @(hasReportRevenue),
        @"reportAdRevenue": @(hasReportAdRevenue),
        @"requestDeferredDeeplink": @(hasRequestDeferredDeeplink),
        @"requestDeferredDeeplinkParameters": @(hasRequestDeferredDeeplinkParameters),
        @"reporterResolver": @(hasReporterResolver),
        @"revenueInfoClass": @(hasRevenueInfoClass),
        @"adRevenueInfoClass": @(hasAdRevenueInfoClass),
        @"userProfileClass": @(hasUserProfileClass),
        @"userProfileUpdateClass": @(hasUserProfileUpdateClass),
        @"ecommerceEventClass": @(hasEcommerceEventClass),
        @"crashesClass": @(hasCrashesClass),
        @"errorClass": @(hasErrorClass),
        @"requestStartupIdentifiers": @(hasRequestStartupIdentifiers)
    };

    CDVPluginResult *pluginResult = [CDVPluginResult resultWithStatus:CDVCommandStatus_OK messageAsDictionary:report];
    [self.commandDelegate sendPluginResult:pluginResult callbackId:command.callbackId];
}

#pragma mark - AppMetrica Helpers

- (Class)appMetricaClass {
    Class appMetricaClass = NSClassFromString(@"AppMetrica");
    if (appMetricaClass == Nil) {
        appMetricaClass = NSClassFromString(@"AMAAppMetrica");
    }
    return appMetricaClass;
}

- (id)resolvePointerConstant:(NSString *)constantName {
    // Resolve a named constant (e.g. "kAMADeviceIDHashKey") from the AppMetrica SDK.
    // Searches both the AMAAppMetrica class and the AppMetrica class for a selector
    // or class property matching the constant name.
    if (constantName.length == 0) {
        return nil;
    }

    Class appMetricaClass = [self appMetricaClass];
    if (appMetricaClass == Nil) {
        return nil;
    }

    // Try the constant as a class method/getter
    SEL constSel = NSSelectorFromString(constantName);
    if ([appMetricaClass respondsToSelector:constSel]) {
        NSMethodSignature *sig = [appMetricaClass methodSignatureForSelector:constSel];
        if (sig != nil && sig.numberOfArguments == 2 && sig.methodReturnLength > 0) {
            NSInvocation *inv = [NSInvocation invocationWithMethodSignature:sig];
            inv.target = appMetricaClass;
            inv.selector = constSel;
            [inv invoke];
            __unsafe_unretained id value = nil;
            [inv getReturnValue:&value];
            if (value != nil) {
                return value;
            }
        }
    }

    // Fallback: try to get the constant via pointer lookup from the class object itself.
    // Some SDKs store these as exported NSString* constants accessible via dlsym.
    // We use NSInvocation with a getter-style name.
    NSString *getterName = [constantName stringByReplacingOccurrencesOfString:@"kAMA" withString:@"ama"];
    getterName = [getterName stringByReplacingOccurrencesOfString:@"Key" withString:@""];
    getterName = [getterName lowercaseString];
    SEL getterSel = NSSelectorFromString(getterName);
    if ([appMetricaClass respondsToSelector:getterSel]) {
        __unsafe_unretained id value = nil;
        if ([self invokeClassSelector:getterName onClass:appMetricaClass args:@[] returnValue:&value] && value != nil) {
            return value;
        }
    }

    // Fallback: exported C-level NSString* constants accessible via dlsym (e.g. kAMAUUIDKey).
    void *symbol = dlsym(RTLD_DEFAULT, constantName.UTF8String);
    if (symbol != NULL) {
        __unsafe_unretained id value = *((__unsafe_unretained id *)symbol);
        if (value != nil) {
            return value;
        }
    }

    return nil;
}

- (id)buildAppMetricaConfiguration:(CDVInvokedUrlCommand *)command apiKey:(NSString *)apiKey {
    Class configClass = NSClassFromString(@"AppMetricaConfiguration");
    if (configClass == Nil) {
        configClass = NSClassFromString(@"AMAAppMetricaConfiguration");
    }

    if (configClass == Nil || apiKey.length == 0) {
        return nil;
    }

    id config = nil;

    @try {
        // Try class convenience method first
        SEL configSel = NSSelectorFromString(@"configurationWithAPIKey:");
        if ([configClass respondsToSelector:configSel]) {
            config = ((id (*)(id, SEL, id))[configClass methodForSelector:configSel])(configClass, configSel, apiKey);
        } else {
            // Fall back to alloc/init pattern using NSInvocation (exception-safe)
            SEL initSel = NSSelectorFromString(@"initWithAPIKey:");
            if ([configClass instancesRespondToSelector:initSel]) {
                id instance = [configClass alloc];
                NSMethodSignature *sig = [instance methodSignatureForSelector:initSel];
                if (sig != nil) {
                    NSInvocation *inv = [NSInvocation invocationWithMethodSignature:sig];
                    inv.target = instance;
                    inv.selector = initSel;
                    [inv setArgument:&apiKey atIndex:2];
                    [inv invoke];
                    // getReturnValue copies raw bytes — must use __unsafe_unretained
                    // to avoid ARC double-release (init methods return +1 retained).
                    __unsafe_unretained id rawValue = nil;
                    [inv getReturnValue:&rawValue];
                    config = rawValue; // ARC retains here, balancing the +1 from init
                }
            }
        }
    } @catch (NSException *exception) {
        [self debugLog:[NSString stringWithFormat:@"init config creation exception: %@", exception.reason]];
        config = nil;
    }

    if (config == nil) {
        return nil;
    }

    [self setValueSafely:@([self boolArg:command index:1 fallback:NO]) key:@"locationTracking" target:config];
    [self setValueSafely:@([self intArg:command index:2 fallback:10]) key:@"sessionTimeout" target:config];
    // Docs: configuration.sessionsAutoTracking = YES by default;  (index 3, cross-platform)
    [self setValueSafely:@([self boolArg:command index:3 fallback:YES]) key:@"sessionsAutoTracking" target:config];
    [self setValueSafely:@([self boolArg:command index:4 fallback:NO]) key:@"logsEnabled" target:config];
    [self setValueSafely:@([self boolArg:command index:5 fallback:YES]) key:@"crashReporting" target:config];
    [self setValueSafely:@([self boolArg:command index:6 fallback:YES]) key:@"advertisingIdentifierTrackingEnabled" target:config];

    // handleFirstActivationAsUpdate: treat existing users as updates (not new).
    // index 8 gates the behavior; index 9 provides the boolean value (YES = current launch is an update, not first).
    BOOL isToHandleFirstActivationUpdate = [self boolArg:command index:8 fallback:NO];
    if (isToHandleFirstActivationUpdate) {
        BOOL handleFirstActivationAsUpdate = [self boolArg:command index:9 fallback:NO];
        [self setValueSafely:@(handleFirstActivationAsUpdate) key:@"handleFirstActivationAsUpdate" target:config];
    }

    // dataSendingEnabled: set in config so the SDK starts in the correct state.
    BOOL dataSendingEnabled = [self boolArg:command index:10 fallback:YES];
    [self setValueSafely:@(dataSendingEnabled) key:@"dataSendingEnabled" target:config];

    NSString *appVersion = [self stringArg:command index:7 fallback:@""];
    if (appVersion.length > 0) {
        [self setValueSafely:appVersion key:@"appVersion" target:config];
    }

    // customLocation: optional dict at index 13 with latitude/longitude keys.
    NSDictionary *customLocDict = [command argumentAtIndex:13 withDefault:nil andClass:[NSDictionary class]];
    if (customLocDict != nil) {
        id latValue = customLocDict[@"latitude"];
        id lonValue = customLocDict[@"longitude"];
        double lat = [latValue respondsToSelector:@selector(doubleValue)] ? [latValue doubleValue] : 0;
        double lon = [lonValue respondsToSelector:@selector(doubleValue)] ? [lonValue doubleValue] : 0;
        Class clLocationClass = NSClassFromString(@"CLLocation");
        if (clLocationClass != Nil) {
            id location = [[clLocationClass alloc] init];
            id initialized = [self invokeInstanceSelectorReturningObject:@"initWithLatitude:longitude:" target:location args:@[@(lat), @(lon)]];
            if (initialized != nil) {
                [self setValueSafely:initialized key:@"customLocation" target:config];
            }
        }
    }

    return config;
}

- (BOOL)setDataSendingEnabledInternal:(BOOL)isEnabled {
    Class appMetricaClass = [self appMetricaClass];
    return [self invokeClassSelector:@"setDataSendingEnabled:" onClass:appMetricaClass args:@[@(isEnabled)] returnValue:nil];
}

- (BOOL)setCrashReportingEnabledInternal:(BOOL)isEnabled {
    // Uses the documented AMAAppMetricaCrashes module (separate from AMAAppMetricaConfiguration).
    // If isEnabled is NO, disables auto crash tracking. If YES, re-enables it.
    Class crashesClass = NSClassFromString(@"AMAAppMetricaCrashes");
    if (crashesClass == Nil) {
        crashesClass = NSClassFromString(@"AppMetricaCrashes");
    }
    if (crashesClass == Nil) {
        return NO;
    }

    __unsafe_unretained id crashes = nil;
    if (![self invokeClassSelector:@"crashes" onClass:crashesClass args:@[] returnValue:&crashes] || crashes == nil) {
        return NO;
    }

    Class crashesConfigClass = NSClassFromString(@"AMAAppMetricaCrashesConfiguration");
    if (crashesConfigClass == Nil) {
        crashesConfigClass = NSClassFromString(@"AppMetricaCrashesConfiguration");
    }
    if (crashesConfigClass == Nil) {
        return NO;
    }

    id configuration = [[crashesConfigClass alloc] init];
    // autoCrashTracking: NO to disable, YES to enable (the documented property).
    [self setValueSafely:@(isEnabled) key:@"autoCrashTracking" target:configuration];

    return [self invokeInstanceSelector:@"setConfiguration:" target:crashes args:@[configuration]];
}

- (BOOL)reportEventInternal:(NSString *)eventName parameters:(id)parameters {
    Class appMetricaClass = [self appMetricaClass];

    if (parameters != nil) {
        // SDK 6.x: reportEvent:parameters:onFailure:
        if ([self invokeClassSelector:@"reportEvent:parameters:onFailure:" onClass:appMetricaClass args:@[eventName, parameters, [NSNull null]] returnValue:nil]) {
            return YES;
        }
        // Older SDKs: reportEvent:parameters:
        if ([self invokeClassSelector:@"reportEvent:parameters:" onClass:appMetricaClass args:@[eventName, parameters] returnValue:nil]) {
            return YES;
        }

        // Legacy compatibility path: report a serialized payload as a plain event value.
        NSString *json = [self jsonStringFromObject:parameters fallback:@"{}"];
        if ([self invokeClassSelector:@"reportEvent:value:" onClass:appMetricaClass args:@[eventName, json] returnValue:nil]) {
            return YES;
        }
    }

    // SDK 6.x: reportEvent:onFailure:
    if ([self invokeClassSelector:@"reportEvent:onFailure:" onClass:appMetricaClass args:@[eventName, [NSNull null]] returnValue:nil]) {
        return YES;
    }
    // Older SDKs: reportEvent:
    return [self invokeClassSelector:@"reportEvent:" onClass:appMetricaClass args:@[eventName] returnValue:nil];
}

- (NSError *)errorFromPayload:(NSDictionary *)payload fallbackMessage:(NSString *)fallbackMessage {
    NSString *errorDomain = [self firstNonEmptyString:payload keys:@[@"domain", @"errorDomain"]];
    if (errorDomain.length == 0) {
        errorDomain = @"AppMetricaYandexSdk";
    }

    NSInteger errorCode = [self intArgValue:payload[@"code"] fallback:1];
    NSString *errorDescription = [self firstNonEmptyString:payload keys:@[@"description", @"localizedDescription", @"message"]];
    if (errorDescription.length == 0) {
        errorDescription = fallbackMessage.length > 0 ? fallbackMessage : @"Unknown error";
    }

    NSMutableDictionary *userInfo = [NSMutableDictionary dictionary];
    userInfo[NSLocalizedDescriptionKey] = errorDescription;
    if (payload != nil) {
        userInfo[@"payload"] = payload;
    }

    return [NSError errorWithDomain:errorDomain code:errorCode userInfo:userInfo];
}

- (BOOL)reportErrorNativeWithMessage:(NSString *)message groupIdentifier:(NSString *)groupIdentifier payload:(NSDictionary *)payload errorMessage:(NSString **)errorMessage {
    // ── SDK 6.x path: AMAAppMetricaCrashes module (documented API) ────────
    // Uses separate AppMetricaCrashes module with AMAError / NSError reporting.
    Class crashesClass = NSClassFromString(@"AMAAppMetricaCrashes");
    if (crashesClass == Nil) {
        crashesClass = NSClassFromString(@"AppMetricaCrashes");
    }

    if (crashesClass != Nil) {
        __unsafe_unretained id crashes = nil;
        if ([self invokeClassSelector:@"crashes" onClass:crashesClass args:@[] returnValue:&crashes] && crashes != nil) {
            // Try reportError:onFailure: with an AMAError (grouped by identifier).
            NSString *effectiveIdentifier = groupIdentifier.length > 0 ? groupIdentifier : @"AppMetricaYandexSdk";
            Class amaErrorClass = NSClassFromString(@"AMAError");
            if (amaErrorClass == Nil) {
                amaErrorClass = NSClassFromString(@"AppMetricaError");
            }
            if (amaErrorClass != Nil) {
                NSDictionary *params = [payload isKindOfClass:[NSDictionary class]] ? payload : nil;
                // AMAError +errorWithIdentifier:message:parameters:backtrace:underlyingError: is a class method.
                // The SDK declares backtrace as NSArray<NSNumber *>; only forward
                // arrays whose elements are numeric (NSNumber or numeric NSString)
                // to avoid passing hostile shapes into the SDK.
                id stackValue = params[@"stack"];
                NSArray *backtrace = nil;
                if ([stackValue isKindOfClass:[NSArray class]]) {
                    BOOL allNumeric = YES;
                    for (id frameValue in (NSArray *)stackValue) {
                        if (![frameValue respondsToSelector:@selector(integerValue)]) {
                            allNumeric = NO;
                            break;
                        }
                    }
                    if (allNumeric) {
                        backtrace = (NSArray *)stackValue;
                    }
                }
                // NOTE: underlyingError must conform to AMAErrorRepresentable (i.e. be an
                // AMAError), NOT an NSError — the SDK calls -identifier on nested errors,
                // so passing an NSError here crashes with
                // "-[NSError identifier]: unrecognized selector".
                // We omit it here; the NSError path below reports via reportNSError:onFailure:.
                __unsafe_unretained id amaError = nil;
                if ([self invokeClassSelector:@"errorWithIdentifier:message:parameters:backtrace:underlyingError:"
                                     onClass:amaErrorClass
                                        args:@[effectiveIdentifier, message, params ?: @{}, backtrace ?: [NSNull null], [NSNull null]]
                                 returnValue:&amaError] && amaError != nil) {
                    if ([self invokeInstanceSelector:@"reportError:onFailure:" target:crashes args:@[amaError, [NSNull null]]]) {
                        return YES;
                    }
                }
            }

            // NSError path: reportNSError:onFailure: groups errors by domain + code.
            // Never pass an NSError to reportError:onFailure: — that selector expects an
            // AMAError and would raise "-[NSError identifier]: unrecognized selector".
            NSError *nsError = [self errorFromPayload:payload fallbackMessage:message];
            if ([self invokeInstanceSelector:@"reportNSError:onFailure:" target:crashes args:@[nsError, [NSNull null]]]) {
                return YES;
            }
        }
    }

    // ── Legacy fallback: AMAAppMetrica class selectors (pre-SDK-6.x) ────────
    Class appMetricaClass = [self appMetricaClass];
    NSError *error = [self errorFromPayload:payload fallbackMessage:message];

    if (groupIdentifier.length > 0) {
        if ([self invokeClassSelector:@"reportErrorWithGroupIdentifier:message:error:" onClass:appMetricaClass args:@[groupIdentifier, message, error] returnValue:nil]) {
            return YES;
        }
        if ([self invokeClassSelector:@"reportErrorWithGroupIdentifier:error:" onClass:appMetricaClass args:@[groupIdentifier, error] returnValue:nil]) {
            return YES;
        }
        if ([self invokeClassSelector:@"reportError:groupIdentifier:" onClass:appMetricaClass args:@[error, groupIdentifier] returnValue:nil]) {
            return YES;
        }
    }

    if ([self invokeClassSelector:@"reportError:message:" onClass:appMetricaClass args:@[error, message] returnValue:nil]) {
        return YES;
    }
    if ([self invokeClassSelector:@"reportError:" onClass:appMetricaClass args:@[error] returnValue:nil]) {
        return YES;
    }

    if (errorMessage != nil) {
        *errorMessage = @"Native reportError selectors are unavailable in this AppMetrica iOS SDK version.";
    }
    return NO;
}

- (id)buildUserProfileFromPayload:(NSDictionary *)payload errorMessage:(NSString **)errorMessage {
    Class userProfileClass = NSClassFromString(@"AMAUserProfile");
    if (userProfileClass == Nil) {
        userProfileClass = NSClassFromString(@"AppMetricaUserProfile");
    }

    if (userProfileClass == Nil) {
        if (errorMessage != nil) {
            *errorMessage = @"AMAUserProfile class is unavailable.";
        }
        return nil;
    }

    NSMutableArray *updates = [NSMutableArray array];

    // ── SDK 6.x path: AMAProfileAttribute ──────────────────────────────────
    Class profileAttrClass = NSClassFromString(@"AMAProfileAttribute");
    if (profileAttrClass == Nil) {
        profileAttrClass = NSClassFromString(@"AppMetricaProfileAttribute");
    }

    if (profileAttrClass != Nil) {
        // Name
        NSString *name = [self stringFrom:payload[@"name"] fallback:@""];
        if (name.length > 0) {
            id nameAttr = ((id (*)(id, SEL))objc_msgSend)(profileAttrClass, NSSelectorFromString(@"name"));
            if (nameAttr != nil) {
                id update = [self invokeInstanceSelectorReturningObject:@"withValue:" target:nameAttr args:@[name]];
                if (update != nil) { [updates addObject:update]; }
            }
        }

        // Gender (string → enum mapping)
        NSString *gender = [[self stringFrom:payload[@"gender"] fallback:@""] lowercaseString];
        if (gender.length > 0) {
            id genderAttr = ((id (*)(id, SEL))objc_msgSend)(profileAttrClass, NSSelectorFromString(@"gender"));
            if (genderAttr != nil) {
                NSUInteger genderType = 2; // AMAGenderTypeOther
                if ([gender isEqualToString:@"male"])   { genderType = 0; }
                if ([gender isEqualToString:@"female"]) { genderType = 1; }
                NSMethodSignature *sig = [genderAttr methodSignatureForSelector:NSSelectorFromString(@"withValue:")];
                if (sig != nil) {
                    NSInvocation *inv = [NSInvocation invocationWithMethodSignature:sig];
                    inv.target = genderAttr;
                    inv.selector = NSSelectorFromString(@"withValue:");
                    [inv setArgument:&genderType atIndex:2];
                    [inv invoke];
                    __unsafe_unretained id update = nil;
                    [inv getReturnValue:&update];
                    if (update != nil) { [updates addObject:update]; }
                }
            }
        }

        // Birth date (age): top-level birthDateAge or nested birthDate{age}.
        id birthDateAge = payload[@"birthDateAge"];
        if (birthDateAge == nil || [birthDateAge isKindOfClass:[NSNull class]]) {
            NSDictionary *birthDateDict = [payload objectForKey:@"birthDate"];
            if ([birthDateDict isKindOfClass:[NSDictionary class]]) {
                birthDateAge = birthDateDict[@"age"];
            }
        }
        if (birthDateAge != nil && ![birthDateAge isKindOfClass:[NSNull class]]) {
            NSInteger age = [self intArgValue:birthDateAge fallback:-1];
            if (age >= 0) {
                id bdAttr = ((id (*)(id, SEL))objc_msgSend)(profileAttrClass, NSSelectorFromString(@"birthDate"));
                if (bdAttr != nil) {
                    NSUInteger ageVal = (NSUInteger)age;
                    NSMethodSignature *sig = [bdAttr methodSignatureForSelector:NSSelectorFromString(@"withAge:")];
                    if (sig != nil) {
                        NSInvocation *inv = [NSInvocation invocationWithMethodSignature:sig];
                        inv.target = bdAttr;
                        inv.selector = NSSelectorFromString(@"withAge:");
                        [inv setArgument:&ageVal atIndex:2];
                        [inv invoke];
                        __unsafe_unretained id update = nil;
                        [inv getReturnValue:&update];
                        if (update != nil) { [updates addObject:update]; }
                    }
                }
            }
        }

        // Notifications enabled
        id notificationsEnabled = payload[@"notificationsEnabled"];
        if ([notificationsEnabled isKindOfClass:[NSNumber class]]) {
            id neAttr = ((id (*)(id, SEL))objc_msgSend)(profileAttrClass, NSSelectorFromString(@"notificationsEnabled"));
            if (neAttr != nil) {
                BOOL neVal = [notificationsEnabled boolValue];
                NSMethodSignature *sig = [neAttr methodSignatureForSelector:NSSelectorFromString(@"withValue:")];
                if (sig != nil) {
                    NSInvocation *inv = [NSInvocation invocationWithMethodSignature:sig];
                    inv.target = neAttr;
                    inv.selector = NSSelectorFromString(@"withValue:");
                    [inv setArgument:&neVal atIndex:2];
                    [inv invoke];
                    __unsafe_unretained id update = nil;
                    [inv getReturnValue:&update];
                    if (update != nil) { [updates addObject:update]; }
                }
            }
        }

        // Custom string attributes
        NSDictionary *customString = [payload objectForKey:@"customString"];
        if ([customString isKindOfClass:[NSDictionary class]]) {
            for (id key in customString) {
                NSString *keyString = [self stringFrom:key fallback:@""];
                NSString *valueString = [self stringFrom:customString[key] fallback:@""];
                if (keyString.length == 0) { continue; }
                id csAttr = ((id (*)(id, SEL, id))objc_msgSend)(profileAttrClass, NSSelectorFromString(@"customString:"), keyString);
                if (csAttr != nil) {
                    id update = [self invokeInstanceSelectorReturningObject:@"withValue:" target:csAttr args:@[valueString]];
                    if (update != nil) { [updates addObject:update]; }
                }
            }
        }

        // Custom number attributes
        NSDictionary *customNumber = [payload objectForKey:@"customNumber"];
        if ([customNumber isKindOfClass:[NSDictionary class]]) {
            for (id key in customNumber) {
                NSString *keyString = [self stringFrom:key fallback:@""];
                id value = customNumber[key];
                if (keyString.length == 0 || ![value isKindOfClass:[NSNumber class]]) { continue; }
                id cnAttr = ((id (*)(id, SEL, id))objc_msgSend)(profileAttrClass, NSSelectorFromString(@"customNumber:"), keyString);
                if (cnAttr != nil) {
                    double numVal = [value doubleValue];
                    NSMethodSignature *sig = [cnAttr methodSignatureForSelector:NSSelectorFromString(@"withValue:")];
                    if (sig != nil) {
                        NSInvocation *inv = [NSInvocation invocationWithMethodSignature:sig];
                        inv.target = cnAttr;
                        inv.selector = NSSelectorFromString(@"withValue:");
                        [inv setArgument:&numVal atIndex:2];
                        [inv invoke];
                        __unsafe_unretained id update = nil;
                        [inv getReturnValue:&update];
                        if (update != nil) { [updates addObject:update]; }
                    }
                }
            }
        }

        // Custom counter attributes
        NSDictionary *customCounter = [payload objectForKey:@"customCounter"];
        if ([customCounter isKindOfClass:[NSDictionary class]]) {
            for (id key in customCounter) {
                NSString *keyString = [self stringFrom:key fallback:@""];
                id value = customCounter[key];
                if (keyString.length == 0 || ![value isKindOfClass:[NSNumber class]]) { continue; }
                id ccAttr = ((id (*)(id, SEL, id))objc_msgSend)(profileAttrClass, NSSelectorFromString(@"customCounter:"), keyString);
                if (ccAttr != nil) {
                    double deltaVal = [value doubleValue];
                    NSMethodSignature *sig = [ccAttr methodSignatureForSelector:NSSelectorFromString(@"withDelta:")];
                    if (sig != nil) {
                        NSInvocation *inv = [NSInvocation invocationWithMethodSignature:sig];
                        inv.target = ccAttr;
                        inv.selector = NSSelectorFromString(@"withDelta:");
                        [inv setArgument:&deltaVal atIndex:2];
                        [inv invoke];
                        __unsafe_unretained id update = nil;
                        [inv getReturnValue:&update];
                        if (update != nil) { [updates addObject:update]; }
                    }
                }
            }
        }

        // Custom bool attributes
        NSDictionary *customBool = [payload objectForKey:@"customBool"];
        if ([customBool isKindOfClass:[NSDictionary class]]) {
            for (id key in customBool) {
                NSString *keyString = [self stringFrom:key fallback:@""];
                id value = customBool[key];
                if (keyString.length == 0 || ![value isKindOfClass:[NSNumber class]]) { continue; }
                id cbAttr = ((id (*)(id, SEL, id))objc_msgSend)(profileAttrClass, NSSelectorFromString(@"customBool:"), keyString);
                if (cbAttr != nil) {
                    BOOL boolVal = [value boolValue];
                    NSMethodSignature *sig = [cbAttr methodSignatureForSelector:NSSelectorFromString(@"withValue:")];
                    if (sig != nil) {
                        NSInvocation *inv = [NSInvocation invocationWithMethodSignature:sig];
                        inv.target = cbAttr;
                        inv.selector = NSSelectorFromString(@"withValue:");
                        [inv setArgument:&boolVal atIndex:2];
                        [inv invoke];
                        __unsafe_unretained id update = nil;
                        [inv getReturnValue:&update];
                        if (update != nil) { [updates addObject:update]; }
                    }
                }
            }
        }

        // Custom string with conditional set (withValueIfUndefined / withValueReset)
        NSDictionary *customStringIfUndefined = [payload objectForKey:@"customStringIfUndefined"];
        if ([customStringIfUndefined isKindOfClass:[NSDictionary class]]) {
            for (id key in customStringIfUndefined) {
                NSString *keyString = [self stringFrom:key fallback:@""];
                NSString *valueString = [self stringFrom:customStringIfUndefined[key] fallback:@""];
                if (keyString.length == 0) { continue; }
                id csAttr = ((id (*)(id, SEL, id))objc_msgSend)(profileAttrClass, NSSelectorFromString(@"customString:"), keyString);
                if (csAttr != nil) {
                    id update = [self invokeInstanceSelectorReturningObject:@"withValueIfUndefined:" target:csAttr args:@[valueString]];
                    if (update != nil) { [updates addObject:update]; }
                }
            }
        }

        NSArray *customStringReset = [payload objectForKey:@"customStringReset"];
        if ([customStringReset isKindOfClass:[NSArray class]]) {
            for (id key in customStringReset) {
                NSString *keyString = [self stringFrom:key fallback:@""];
                if (keyString.length == 0) { continue; }
                id csAttr = ((id (*)(id, SEL, id))objc_msgSend)(profileAttrClass, NSSelectorFromString(@"customString:"), keyString);
                if (csAttr != nil) {
                    id update = [self invokeInstanceSelectorReturningObject:@"withValueReset" target:csAttr args:@[]];
                    if (update != nil) { [updates addObject:update]; }
                }
            }
        }

        // Custom number with conditional set (withValueIfUndefined / withValueReset)
        NSDictionary *customNumberIfUndefined = [payload objectForKey:@"customNumberIfUndefined"];
        if ([customNumberIfUndefined isKindOfClass:[NSDictionary class]]) {
            for (id key in customNumberIfUndefined) {
                NSString *keyString = [self stringFrom:key fallback:@""];
                id value = customNumberIfUndefined[key];
                if (keyString.length == 0 || ![value isKindOfClass:[NSNumber class]]) { continue; }
                id cnAttr = ((id (*)(id, SEL, id))objc_msgSend)(profileAttrClass, NSSelectorFromString(@"customNumber:"), keyString);
                if (cnAttr != nil) {
                    double numVal = [value doubleValue];
                    NSMethodSignature *sig = [cnAttr methodSignatureForSelector:NSSelectorFromString(@"withValueIfUndefined:")];
                    if (sig != nil) {
                        NSInvocation *inv = [NSInvocation invocationWithMethodSignature:sig];
                        inv.target = cnAttr;
                        inv.selector = NSSelectorFromString(@"withValueIfUndefined:");
                        [inv setArgument:&numVal atIndex:2];
                        [inv invoke];
                        __unsafe_unretained id update = nil;
                        [inv getReturnValue:&update];
                        if (update != nil) { [updates addObject:update]; }
                    }
                }
            }
        }

        // Custom bool with conditional set (withValueIfUndefined / withValueReset)
        NSDictionary *customBoolIfUndefined = [payload objectForKey:@"customBoolIfUndefined"];
        if ([customBoolIfUndefined isKindOfClass:[NSDictionary class]]) {
            for (id key in customBoolIfUndefined) {
                NSString *keyString = [self stringFrom:key fallback:@""];
                id value = customBoolIfUndefined[key];
                if (keyString.length == 0 || ![value isKindOfClass:[NSNumber class]]) { continue; }
                id cbAttr = ((id (*)(id, SEL, id))objc_msgSend)(profileAttrClass, NSSelectorFromString(@"customBool:"), keyString);
                if (cbAttr != nil) {
                    BOOL boolVal = [value boolValue];
                    NSMethodSignature *sig = [cbAttr methodSignatureForSelector:NSSelectorFromString(@"withValueIfUndefined:")];
                    if (sig != nil) {
                        NSInvocation *inv = [NSInvocation invocationWithMethodSignature:sig];
                        inv.target = cbAttr;
                        inv.selector = NSSelectorFromString(@"withValueIfUndefined:");
                        [inv setArgument:&boolVal atIndex:2];
                        [inv invoke];
                        __unsafe_unretained id update = nil;
                        [inv getReturnValue:&update];
                        if (update != nil) { [updates addObject:update]; }
                    }
                }
            }
        }

        NSArray *customNumberReset = [payload objectForKey:@"customNumberReset"];
        if ([customNumberReset isKindOfClass:[NSArray class]]) {
            for (id key in customNumberReset) {
                NSString *keyString = [self stringFrom:key fallback:@""];
                if (keyString.length == 0) { continue; }
                id cnAttr = ((id (*)(id, SEL, id))objc_msgSend)(profileAttrClass, NSSelectorFromString(@"customNumber:"), keyString);
                if (cnAttr != nil) {
                    id update = [self invokeInstanceSelectorReturningObject:@"withValueReset" target:cnAttr args:@[]];
                    if (update != nil) { [updates addObject:update]; }
                }
            }
        }

        NSArray *customBoolReset = [payload objectForKey:@"customBoolReset"];
        if ([customBoolReset isKindOfClass:[NSArray class]]) {
            for (id key in customBoolReset) {
                NSString *keyString = [self stringFrom:key fallback:@""];
                if (keyString.length == 0) { continue; }
                id cbAttr = ((id (*)(id, SEL, id))objc_msgSend)(profileAttrClass, NSSelectorFromString(@"customBool:"), keyString);
                if (cbAttr != nil) {
                    id update = [self invokeInstanceSelectorReturningObject:@"withValueReset" target:cbAttr args:@[]];
                    if (update != nil) { [updates addObject:update]; }
                }
            }
        }

        // First-party data: phoneHash
        NSArray *phoneHashValues = [payload objectForKey:@"phoneHash"];
        if ([phoneHashValues isKindOfClass:[NSArray class]] && phoneHashValues.count > 0) {
            id phAttr = nil;
            SEL phSel = NSSelectorFromString(@"phoneHash");
            if ([profileAttrClass respondsToSelector:phSel]) {
                phAttr = ((id (*)(id, SEL))objc_msgSend)(profileAttrClass, phSel);
            }
            if (phAttr != nil) {
                id update = [self invokeInstanceSelectorReturningObject:@"withPhoneValues:" target:phAttr args:@[phoneHashValues]];
                if (update != nil) { [updates addObject:update]; }
            }
        }

        // First-party data: emailHash
        NSArray *emailHashValues = [payload objectForKey:@"emailHash"];
        if ([emailHashValues isKindOfClass:[NSArray class]] && emailHashValues.count > 0) {
            id ehAttr = nil;
            SEL ehSel = NSSelectorFromString(@"emailHash");
            if ([profileAttrClass respondsToSelector:ehSel]) {
                ehAttr = ((id (*)(id, SEL))objc_msgSend)(profileAttrClass, ehSel);
            }
            if (ehAttr != nil) {
                id update = [self invokeInstanceSelectorReturningObject:@"withEmailValues:" target:ehAttr args:@[emailHashValues]];
                if (update != nil) { [updates addObject:update]; }
            }
        }

        // First-party data: telegramLoginHash
        NSArray *telegramHashValues = [payload objectForKey:@"telegramLoginHash"];
        if ([telegramHashValues isKindOfClass:[NSArray class]] && telegramHashValues.count > 0) {
            id tlhAttr = nil;
            SEL tlhSel = NSSelectorFromString(@"telegramLoginHash");
            if ([profileAttrClass respondsToSelector:tlhSel]) {
                tlhAttr = ((id (*)(id, SEL))objc_msgSend)(profileAttrClass, tlhSel);
            }
            if (tlhAttr != nil) {
                id update = [self invokeInstanceSelectorReturningObject:@"withTelegramLoginValues:" target:tlhAttr args:@[telegramHashValues]];
                if (update != nil) { [updates addObject:update]; }
            }
        }

        // Build profile with initWithUpdates:
        if (updates.count > 0) {
            id instance = [userProfileClass alloc];
            id profile = [self invokeInstanceSelectorReturningObject:@"initWithUpdates:" target:instance args:@[updates]];
            if (profile != nil) { return profile; }
        }

        return nil;
    }

    // ── Legacy SDK path: AMAUserProfileUpdate class methods ───────────────
    Class userProfileUpdateClass = NSClassFromString(@"AMAUserProfileUpdate");
    if (userProfileUpdateClass == Nil) {
        userProfileUpdateClass = NSClassFromString(@"AppMetricaUserProfileUpdate");
    }

    if (userProfileUpdateClass == Nil) {
        if (errorMessage != nil) {
            *errorMessage = @"AMAUserProfileUpdate class is unavailable.";
        }
        return nil;
    }

    NSString *name = [self stringFrom:payload[@"name"] fallback:@""];
    if (name.length > 0) {
        __unsafe_unretained id update = nil;
        if ([self invokeClassSelector:@"nameUpdateWithValue:" onClass:userProfileUpdateClass args:@[name] returnValue:&update] && update != nil) {
            [updates addObject:update];
        }
    }

    NSString *gender = [[self stringFrom:payload[@"gender"] fallback:@""] lowercaseString];
    if (gender.length > 0) {
        // AMAGenderType: Male = 0, Female = 1, Other = 2.
        NSUInteger genderType = 2;
        if ([gender isEqualToString:@"male"])   { genderType = 0; }
        if ([gender isEqualToString:@"female"]) { genderType = 1; }
        __unsafe_unretained id update = nil;
        if ([self invokeClassSelector:@"genderUpdateWithValue:" onClass:userProfileUpdateClass args:@[@(genderType)] returnValue:&update] && update != nil) {
            [updates addObject:update];
        }
    }

    id birthDateAge = payload[@"birthDateAge"];
    if (birthDateAge == nil || [birthDateAge isKindOfClass:[NSNull class]]) {
        NSDictionary *birthDateDict = [payload objectForKey:@"birthDate"];
        if ([birthDateDict isKindOfClass:[NSDictionary class]]) {
            birthDateAge = birthDateDict[@"age"];
        }
    }
    if (birthDateAge != nil && ![birthDateAge isKindOfClass:[NSNull class]]) {
        NSInteger age = [self intArgValue:birthDateAge fallback:-1];
        if (age >= 0) {
            __unsafe_unretained id update = nil;
            if ([self invokeClassSelector:@"birthDateUpdateWithAge:" onClass:userProfileUpdateClass args:@[@(age)] returnValue:&update] && update != nil) {
        [updates addObject:update];
            }
        }
    }

    id notificationsEnabled = payload[@"notificationsEnabled"];
    if ([notificationsEnabled isKindOfClass:[NSNumber class]]) {
        __unsafe_unretained id update = nil;
        if ([self invokeClassSelector:@"notificationsEnabledUpdateWithValue:" onClass:userProfileUpdateClass args:@[@([notificationsEnabled boolValue])] returnValue:&update] && update != nil) {
            [updates addObject:update];
        }
    }

    NSDictionary *customString = [payload objectForKey:@"customString"];
    if ([customString isKindOfClass:[NSDictionary class]]) {
        for (id key in customString) {
            NSString *keyString = [self stringFrom:key fallback:@""];
            NSString *valueString = [self stringFrom:customString[key] fallback:@""];
            if (keyString.length == 0) { continue; }
            __unsafe_unretained id update = nil;
            if ([self invokeClassSelector:@"customStringUpdateWithKey:value:" onClass:userProfileUpdateClass args:@[keyString, valueString] returnValue:&update] && update != nil) {
                [updates addObject:update];
            }
        }
    }

    NSDictionary *customNumber = [payload objectForKey:@"customNumber"];
    if ([customNumber isKindOfClass:[NSDictionary class]]) {
        for (id key in customNumber) {
            NSString *keyString = [self stringFrom:key fallback:@""];
            id value = customNumber[key];
            if (keyString.length == 0 || ![value isKindOfClass:[NSNumber class]]) { continue; }
            __unsafe_unretained id update = nil;
            if ([self invokeClassSelector:@"customNumberUpdateWithKey:value:" onClass:userProfileUpdateClass args:@[keyString, value] returnValue:&update] && update != nil) {
                [updates addObject:update];
            }
        }
    }

    NSDictionary *customCounter = [payload objectForKey:@"customCounter"];
    if ([customCounter isKindOfClass:[NSDictionary class]]) {
        for (id key in customCounter) {
            NSString *keyString = [self stringFrom:key fallback:@""];
            id value = customCounter[key];
            if (keyString.length == 0 || ![value isKindOfClass:[NSNumber class]]) { continue; }
            __unsafe_unretained id update = nil;
            if ([self invokeClassSelector:@"customCounterUpdateWithKey:delta:" onClass:userProfileUpdateClass args:@[keyString, value] returnValue:&update] && update != nil) {
                [updates addObject:update];
            }
        }
    }

    __unsafe_unretained id userProfile = nil;
    if ([self invokeClassSelector:@"profileWithUpdates:" onClass:userProfileClass args:@[updates] returnValue:&userProfile] && userProfile != nil) {
        return userProfile;
    }
    if ([self invokeClassSelector:@"userProfileWithUpdates:" onClass:userProfileClass args:@[updates] returnValue:&userProfile] && userProfile != nil) {
        return userProfile;
    }

    id instance = [[userProfileClass alloc] init];
    userProfile = [self invokeInstanceSelectorReturningObject:@"initWithUpdates:" target:instance args:@[updates]];
    if (userProfile != nil) {
        return userProfile;
    }

    if (errorMessage != nil) {
        *errorMessage = @"Unable to build native user profile object for this AppMetrica iOS SDK version.";
    }
    return nil;
}

- (BOOL)reportUserProfileNativeFromPayload:(NSDictionary *)payload apiKey:(NSString *)apiKey errorMessage:(NSString **)errorMessage {
    id userProfile = [self buildUserProfileFromPayload:payload errorMessage:errorMessage];
    if (userProfile == nil) {
        return NO;
    }

    Class appMetricaClass = [self appMetricaClass];
    void (^onFailure)(NSError *) = ^(NSError *error) {
        [self debugLog:[NSString stringWithFormat:@"reportUserProfile failure: %@", error]];
    };

    if ([self invokeClassSelector:@"reportUserProfile:onFailure:" onClass:appMetricaClass args:@[userProfile, onFailure] returnValue:nil]) {
        return YES;
    }
    if ([self invokeClassSelector:@"reportUserProfile:" onClass:appMetricaClass args:@[userProfile] returnValue:nil]) {
        return YES;
    }

    id reporter = [self appMetricaReporterForApiKey:apiKey];
    if (reporter != nil) {
        if ([self invokeInstanceSelector:@"reportUserProfile:onFailure:" target:reporter args:@[userProfile, onFailure]]) {
            return YES;
        }
        if ([self invokeInstanceSelector:@"reportUserProfile:" target:reporter args:@[userProfile]]) {
            return YES;
        }
    }

    if (errorMessage != nil) {
        *errorMessage = @"reportUserProfile API is unavailable on this AppMetrica iOS SDK version.";
    }
    return NO;
}

- (BOOL)validateEcommercePayloadShape:(NSDictionary *)payload eventType:(NSString *)eventType errorMessage:(NSString **)errorMessage {
    if (![payload isKindOfClass:[NSDictionary class]]) {
        if (errorMessage != nil) {
            *errorMessage = @"Ecommerce payload must be a JSON object.";
        }
        return NO;
    }

    id screen = payload[@"screen"];
    id product = payload[@"product"];
    id referrer = payload[@"referrer"];
    id order = payload[@"order"];
    id price = payload[@"price"];

    if (screen != nil && ![screen isKindOfClass:[NSNull class]] && ![screen isKindOfClass:[NSDictionary class]]) {
        if (errorMessage != nil) {
            *errorMessage = @"ecommerce.screen must be a JSON object when provided.";
        }
        return NO;
    }
    if (product != nil && ![product isKindOfClass:[NSNull class]] && ![product isKindOfClass:[NSDictionary class]]) {
        if (errorMessage != nil) {
            *errorMessage = @"ecommerce.product must be a JSON object when provided.";
        }
        return NO;
    }
    if (referrer != nil && ![referrer isKindOfClass:[NSNull class]] && ![referrer isKindOfClass:[NSDictionary class]]) {
        if (errorMessage != nil) {
            *errorMessage = @"ecommerce.referrer must be a JSON object when provided.";
        }
        return NO;
    }
    if (order != nil && ![order isKindOfClass:[NSNull class]] && ![order isKindOfClass:[NSDictionary class]]) {
        if (errorMessage != nil) {
            *errorMessage = @"ecommerce.order must be a JSON object when provided.";
        }
        return NO;
    }
    if (price != nil && ![price isKindOfClass:[NSNull class]] && ![price isKindOfClass:[NSDictionary class]]) {
        if (errorMessage != nil) {
            *errorMessage = @"ecommerce.price must be a JSON object when provided.";
        }
        return NO;
    }

    if ([price isKindOfClass:[NSDictionary class]]) {
        id amount = ((NSDictionary *)price)[@"amount"];
        id internalComponents = ((NSDictionary *)price)[@"internalComponents"];
        if (amount != nil && ![amount isKindOfClass:[NSNull class]] && ![amount isKindOfClass:[NSDictionary class]]) {
            if (errorMessage != nil) {
        *errorMessage = @"ecommerce.price.amount must be a JSON object when provided.";
            }
            return NO;
        }
        if (internalComponents != nil && ![internalComponents isKindOfClass:[NSNull class]] && ![internalComponents isKindOfClass:[NSArray class]]) {
            if (errorMessage != nil) {
        *errorMessage = @"ecommerce.price.internalComponents must be an array when provided.";
            }
            return NO;
        }
    }

    if ([order isKindOfClass:[NSDictionary class]]) {
        id items = ((NSDictionary *)order)[@"items"];
        if (items != nil && ![items isKindOfClass:[NSNull class]] && ![items isKindOfClass:[NSArray class]]) {
            if (errorMessage != nil) {
        *errorMessage = @"ecommerce.order.items must be an array when provided.";
            }
            return NO;
        }
        if ([items isKindOfClass:[NSArray class]]) {
            for (id item in (NSArray *)items) {
        if (![item isKindOfClass:[NSDictionary class]]) {
            if (errorMessage != nil) {
                *errorMessage = @"ecommerce.order.items entries must be JSON objects.";
            }
            return NO;
        }
            }
        }
    }

    if ([eventType isEqualToString:@"showscreen"]) {
        if (![screen isKindOfClass:[NSDictionary class]]) {
            if (errorMessage != nil) {
        *errorMessage = @"showScreen requires ecommerce.screen as a JSON object.";
            }
            return NO;
        }
    } else if ([eventType isEqualToString:@"showproductcard"]) {
        if (![product isKindOfClass:[NSDictionary class]] || ![screen isKindOfClass:[NSDictionary class]]) {
            if (errorMessage != nil) {
        *errorMessage = @"showProductCard requires ecommerce.product and ecommerce.screen as JSON objects.";
            }
            return NO;
        }
    } else if ([eventType isEqualToString:@"showproductdetails"]) {
        if (![product isKindOfClass:[NSDictionary class]] || ![referrer isKindOfClass:[NSDictionary class]]) {
            if (errorMessage != nil) {
        *errorMessage = @"showProductDetails requires ecommerce.product and ecommerce.referrer as JSON objects.";
            }
            return NO;
        }
    } else if ([eventType isEqualToString:@"addcartitem"] || [eventType isEqualToString:@"removecartitem"]) {
        if (![product isKindOfClass:[NSDictionary class]] || ![price isKindOfClass:[NSDictionary class]]) {
            if (errorMessage != nil) {
        *errorMessage = @"addCartItem/removeCartItem require ecommerce.product and ecommerce.price as JSON objects.";
            }
            return NO;
        }
    } else if ([eventType isEqualToString:@"begincheckout"] || [eventType isEqualToString:@"purchase"]) {
        if (![order isKindOfClass:[NSDictionary class]]) {
            if (errorMessage != nil) {
        *errorMessage = @"beginCheckout/purchase require ecommerce.order as a JSON object.";
            }
            return NO;
        }
    }

    return YES;
}

- (id)buildEcommerceEventFromPayload:(NSDictionary *)payload eventType:(NSString *)eventType errorMessage:(NSString **)errorMessage {
    Class ecomEventClass = NSClassFromString(@"AMAECommerceEvent");
    if (ecomEventClass == Nil) {
        ecomEventClass = NSClassFromString(@"AppMetricaECommerceEvent");
    }

    if (ecomEventClass == Nil) {
        // SDK 6.x has no AMAECommerceEvent runtime type; events are created
        // through the AMAECommerce factory class methods.
        [self debugLog:@"buildEcommerceEventFromPayload: no e-commerce event class, using explicit factory builders."];
        id explicitEvent = [self buildEcommerceEventExplicitly:payload eventType:eventType errorMessage:errorMessage];
        if (explicitEvent != nil) {
            return explicitEvent;
        }
        if (errorMessage != nil) {
            *errorMessage = @"AMAECommerceEvent/AppMetricaECommerceEvent class is unavailable and explicit builders failed.";
        }
        return nil;
    }

    __unsafe_unretained id event = nil;
    if ([self invokeClassSelector:@"eventWithDictionary:" onClass:ecomEventClass args:@[payload] returnValue:&event] && event != nil) {
        return event;
    }
    if ([self invokeClassSelector:@"eventWithJSON:" onClass:ecomEventClass args:@[payload] returnValue:&event] && event != nil) {
        return event;
    }
    if ([self invokeClassSelector:@"eventFromJSON:" onClass:ecomEventClass args:@[payload] returnValue:&event] && event != nil) {
        return event;
    }

    NSMutableDictionary *normalized = [NSMutableDictionary dictionaryWithDictionary:payload ?: @{}];
    if (eventType.length > 0) {
        normalized[@"eventType"] = eventType;
    }

    if ([self invokeClassSelector:@"eventWithPayload:" onClass:ecomEventClass args:@[normalized] returnValue:&event] && event != nil) {
        return event;
    }

    // Fallback: explicit construction for all known e-commerce event types.
    event = [self buildEcommerceEventExplicitly:payload eventType:eventType errorMessage:errorMessage];
    if (event != nil) {
        return event;
    }

    if (errorMessage != nil) {
        *errorMessage = @"Unable to build native e-commerce event object for this AppMetrica iOS SDK version.";
    }
    return nil;
}

- (id)buildEcommerceEventExplicitly:(NSDictionary *)payload eventType:(NSString *)eventType errorMessage:(NSString **)errorMessage {
    Class ecomFactoryClass = [self ecommerceFactoryClass];
    if (ecomFactoryClass == Nil) {
        return nil;
    }

    if ([eventType isEqualToString:@"showscreen"]) {
        id screen = [self buildEcommerceScreenFromJSON:payload[@"screen"]];
        if (screen == nil) {
            return nil;
        }

        __unsafe_unretained id event = nil;
        if ([self invokeClassSelector:@"showScreenEventWithScreen:" onClass:ecomFactoryClass args:@[screen] returnValue:&event] && event != nil) {
            return event;
        }
        return nil;
    }

    if ([eventType isEqualToString:@"showproductcard"]) {
        id product = [self buildEcommerceProductFromJSON:payload[@"product"]];
        id screen = [self buildEcommerceScreenFromJSON:payload[@"screen"]];

        __unsafe_unretained id event = nil;
        if ([self invokeClassSelector:@"showProductCardEventWithProduct:screen:" onClass:ecomFactoryClass args:@[product ?: [NSNull null], screen ?: [NSNull null]] returnValue:&event] && event != nil) {
            return event;
        }
        return nil;
    }

    if ([eventType isEqualToString:@"showproductdetails"]) {
        id product = [self buildEcommerceProductFromJSON:payload[@"product"]];
        id referrer = [self buildEcommerceReferrerFromJSON:payload[@"referrer"]];

        __unsafe_unretained id event = nil;
        if ([self invokeClassSelector:@"showProductDetailsEventWithProduct:referrer:" onClass:ecomFactoryClass args:@[product ?: [NSNull null], referrer ?: [NSNull null]] returnValue:&event] && event != nil) {
            return event;
        }
        return nil;
    }

    if ([eventType isEqualToString:@"addcartitem"]) {
        id cartItem = [self buildEcommerceCartItemFromJSON:payload];
        if (cartItem == nil) {
            return nil;
        }

        __unsafe_unretained id event = nil;
        if ([self invokeClassSelector:@"addCartItemEventWithCartItem:" onClass:ecomFactoryClass args:@[cartItem] returnValue:&event] && event != nil) {
            return event;
        }
        if ([self invokeClassSelector:@"addCartItemEventWithItem:" onClass:ecomFactoryClass args:@[cartItem] returnValue:&event] && event != nil) {
            return event;
        }
        return nil;
    }

    if ([eventType isEqualToString:@"removecartitem"]) {
        id cartItem = [self buildEcommerceCartItemFromJSON:payload];
        if (cartItem == nil) {
            return nil;
        }

        __unsafe_unretained id event = nil;
        if ([self invokeClassSelector:@"removeCartItemEventWithCartItem:" onClass:ecomFactoryClass args:@[cartItem] returnValue:&event] && event != nil) {
            return event;
        }
        if ([self invokeClassSelector:@"removeCartItemEventWithItem:" onClass:ecomFactoryClass args:@[cartItem] returnValue:&event] && event != nil) {
            return event;
        }
        return nil;
    }

    if ([eventType isEqualToString:@"begincheckout"]) {
        id order = [self buildEcommerceOrderFromJSON:payload[@"order"]];
        if (order == nil) {
            return nil;
        }

        __unsafe_unretained id event = nil;
        if ([self invokeClassSelector:@"beginCheckoutEventWithOrder:" onClass:ecomFactoryClass args:@[order] returnValue:&event] && event != nil) {
            return event;
        }
        return nil;
    }

    if ([eventType isEqualToString:@"purchase"]) {
        id order = [self buildEcommerceOrderFromJSON:payload[@"order"]];
        if (order == nil) {
            return nil;
        }

        __unsafe_unretained id event = nil;
        if ([self invokeClassSelector:@"purchaseEventWithOrder:" onClass:ecomFactoryClass args:@[order] returnValue:&event] && event != nil) {
            return event;
        }
        return nil;
    }

    return nil;
}

#pragma mark - Ecommerce Object Builders

- (Class)ecommerceFactoryClass {
    Class klass = NSClassFromString(@"AMAECommerce");
    if (klass == Nil) {
        klass = NSClassFromString(@"AppMetricaECommerce");
    }
    return klass;
}

- (Class)ecommerceScreenClass {
    Class klass = NSClassFromString(@"AMAECommerceScreen");
    if (klass == Nil) {
        klass = NSClassFromString(@"AppMetricaECommerceScreen");
    }
    return klass;
}

- (Class)ecommerceProductClass {
    Class klass = NSClassFromString(@"AMAECommerceProduct");
    if (klass == Nil) {
        klass = NSClassFromString(@"AppMetricaECommerceProduct");
    }
    return klass;
}

- (Class)ecommerceCartItemClass {
    Class klass = NSClassFromString(@"AMAECommerceCartItem");
    if (klass == Nil) {
        klass = NSClassFromString(@"AppMetricaECommerceCartItem");
    }
    return klass;
}

- (Class)ecommerceOrderClass {
    Class klass = NSClassFromString(@"AMAECommerceOrder");
    if (klass == Nil) {
        klass = NSClassFromString(@"AppMetricaECommerceOrder");
    }
    return klass;
}

- (Class)ecommercePriceClass {
    Class klass = NSClassFromString(@"AMAECommercePrice");
    if (klass == Nil) {
        klass = NSClassFromString(@"AppMetricaECommercePrice");
    }
    return klass;
}

- (Class)ecommerceAmountClass {
    Class klass = NSClassFromString(@"AMAECommerceAmount");
    if (klass == Nil) {
        klass = NSClassFromString(@"AppMetricaECommerceAmount");
    }
    return klass;
}

- (Class)ecommerceReferrerClass {
    Class klass = NSClassFromString(@"AMAECommerceReferrer");
    if (klass == Nil) {
        klass = NSClassFromString(@"AppMetricaECommerceReferrer");
    }
    return klass;
}

- (id)buildEcommerceScreenFromJSON:(NSDictionary *)json {
    NSDictionary *jsonDict = [self dictionaryFromObject:json];
    if (jsonDict == nil) {
        return nil;
    }

    Class screenClass = [self ecommerceScreenClass];
    if (screenClass == Nil) {
        return nil;
    }

    id screen = [[screenClass alloc] init];

    NSString *name = [self stringFrom:jsonDict[@"name"] fallback:@""];
    NSArray *categories = nil;
    if ([jsonDict[@"categoriesPath"] isKindOfClass:[NSArray class]]) {
        categories = jsonDict[@"categoriesPath"];
    }
    NSString *searchQuery = [self stringFrom:jsonDict[@"searchQuery"] fallback:@""];
    NSDictionary *payload = [jsonDict[@"payload"] isKindOfClass:[NSDictionary class]] ? jsonDict[@"payload"] : nil;

    // Try initWithName:categoryComponents:searchQuery:payload:
    NSMutableArray *initArgs = [NSMutableArray array];
    [initArgs addObject:name.length > 0 ? name : @""];
    [initArgs addObject:categories ?: @[]];
    [initArgs addObject:searchQuery.length > 0 ? searchQuery : @""];
    [initArgs addObject:payload ?: @{}];

    id inited = [self invokeInstanceSelectorReturningObject:@"initWithName:categoryComponents:searchQuery:payload:" target:screen args:initArgs];
    if (inited != nil) {
        screen = inited;
    } else {
        // Fallback: set properties individually via setValueSafely.
        if (name.length > 0) {
            [self setValueSafely:name key:@"name" target:screen];
        }
        if (categories != nil) {
            [self setValueSafely:categories key:@"categoriesPath" target:screen];
            [self setValueSafely:categories key:@"categoryComponents" target:screen];
        }
        if (searchQuery.length > 0) {
            [self setValueSafely:searchQuery key:@"searchQuery" target:screen];
        }
        if (payload != nil) {
            [self setValueSafely:payload key:@"payload" target:screen];
        }
    }

    return screen;
}

- (id)buildEcommerceProductFromJSON:(NSDictionary *)json {
    NSDictionary *jsonDict = [self dictionaryFromObject:json];
    if (jsonDict == nil) {
        return nil;
    }

    Class productClass = [self ecommerceProductClass];
    if (productClass == Nil) {
        return nil;
    }

    NSString *productId = [self stringFrom:jsonDict[@"id"] fallback:@""];
    NSString *name = [self stringFrom:jsonDict[@"name"] fallback:@""];
    NSArray *categories = [jsonDict[@"categoriesPath"] isKindOfClass:[NSArray class]] ? jsonDict[@"categoriesPath"] : nil;
    NSDictionary *payload = [jsonDict[@"payload"] isKindOfClass:[NSDictionary class]] ? jsonDict[@"payload"] : nil;
    id actualPrice = jsonDict[@"actualPrice"] != nil ? [self buildEcommercePriceFromJSON:jsonDict[@"actualPrice"]] : nil;
    id originalPrice = jsonDict[@"originalPrice"] != nil ? [self buildEcommercePriceFromJSON:jsonDict[@"originalPrice"]] : nil;
    NSArray *promoCodes = [jsonDict[@"promocodes"] isKindOfClass:[NSArray class]] ? jsonDict[@"promocodes"] : nil;

    id product = [[productClass alloc] init];

    // SDK 6.x: all product properties are readonly — the only way to populate
    // them is the full initializer.
    product = [self invokeInstanceSelectorReturningObject:@"initWithSKU:name:categoryComponents:payload:actualPrice:originalPrice:promoCodes:"
                                                   target:product
                                                     args:@[productId,
                                                            name ?: [NSNull null],
                                                            categories ?: @[],
                                                            payload ?: @{},
                                                            actualPrice ?: [NSNull null],
                                                            originalPrice ?: [NSNull null],
                                                            promoCodes ?: @[]]];
    if (product != nil) {
        return product;
    }

    // Legacy fallbacks for older SDKs.
    product = [[productClass alloc] init];
    product = [self invokeInstanceSelectorReturningObject:@"initWithSKU:" target:product args:@[productId]];
    if (product == nil) {
        product = [[productClass alloc] init];
        product = [self invokeInstanceSelectorReturningObject:@"initWithId:" target:product args:@[productId]];
    }
    if (product == nil) {
        product = [[productClass alloc] init];
    }

    if ([jsonDict[@"name"] isKindOfClass:[NSString class]]) {
        [self setValueSafely:jsonDict[@"name"] key:@"name" target:product];
    }
    if ([jsonDict[@"categoriesPath"] isKindOfClass:[NSArray class]]) {
        [self setValueSafely:jsonDict[@"categoriesPath"] key:@"categoriesPath" target:product];
        [self setValueSafely:jsonDict[@"categoriesPath"] key:@"categoryComponents" target:product];
    }
    if ([jsonDict[@"payload"] isKindOfClass:[NSDictionary class]]) {
        [self setValueSafely:jsonDict[@"payload"] key:@"payload" target:product];
    }
    if (jsonDict[@"actualPrice"] != nil) {
        id price = [self buildEcommercePriceFromJSON:jsonDict[@"actualPrice"]];
        if (price != nil) {
            [self setValueSafely:price key:@"actualPrice" target:product];
        }
    }
    if (jsonDict[@"originalPrice"] != nil) {
        id price = [self buildEcommercePriceFromJSON:jsonDict[@"originalPrice"]];
        if (price != nil) {
            [self setValueSafely:price key:@"originalPrice" target:product];
        }
    }
    if ([jsonDict[@"promocodes"] isKindOfClass:[NSArray class]]) {
        // SDK 6.x spells the property "promoCodes".
        [self setValueSafely:jsonDict[@"promocodes"] key:@"promoCodes" target:product];
        [self setValueSafely:jsonDict[@"promocodes"] key:@"promocodes" target:product];
    }

    return product;
}

- (id)buildEcommercePriceFromJSON:(NSDictionary *)json {
    NSDictionary *jsonDict = [self dictionaryFromObject:json];
    if (jsonDict == nil) {
        return nil;
    }

    Class priceClass = [self ecommercePriceClass];
    if (priceClass == Nil) {
        return nil;
    }

    id amount = [self buildEcommerceAmountFromJSON:jsonDict[@"amount"]];

    NSArray *components = nil;
    if ([jsonDict[@"internalComponents"] isKindOfClass:[NSArray class]]) {
        NSMutableArray *builtComponents = [NSMutableArray array];
        for (id componentJson in jsonDict[@"internalComponents"]) {
            id component = [self buildEcommerceAmountFromJSON:componentJson];
            if (component != nil) {
                [builtComponents addObject:component];
            }
        }
        components = builtComponents;
    }

    id price = [[priceClass alloc] init];
    // SDK 6.x: initWithFiat: / initWithFiat:internalComponents: (property "fiat"
    // is readonly — no KVC setter exists).
    if (amount != nil && components.count > 0) {
        price = [self invokeInstanceSelectorReturningObject:@"initWithFiat:internalComponents:" target:price args:@[amount, components]];
    }
    if (price == nil && amount != nil) {
        price = [[priceClass alloc] init];
        price = [self invokeInstanceSelectorReturningObject:@"initWithFiat:" target:price args:@[amount]];
    }
    if (price == nil && amount != nil) {
        // Legacy SDKs: amount-backed initializer/property.
        price = [[priceClass alloc] init];
        price = [self invokeInstanceSelectorReturningObject:@"initWithAmount:" target:price args:@[amount]];
    }
    if (price == nil) {
        price = [[priceClass alloc] init];
        if (amount != nil) {
            [self setValueSafely:amount key:@"amount" target:price];
        }
    }

    if (price != nil && components.count > 0) {
        [self setValueSafely:components key:@"internalComponents" target:price];
    }

    return price;
}

- (id)buildEcommerceAmountFromJSON:(NSDictionary *)json {
    NSDictionary *jsonDict = [self dictionaryFromObject:json];
    if (jsonDict == nil) {
        return nil;
    }

    Class amountClass = [self ecommerceAmountClass];
    if (amountClass == Nil) {
        return nil;
    }

    double value = 0;
    id amountValue = jsonDict[@"amount"];
    if ([amountValue isKindOfClass:[NSNumber class]]) {
        value = [amountValue doubleValue];
    } else if ([amountValue isKindOfClass:[NSString class]]) {
        value = [(NSString *)amountValue doubleValue];
    }

    NSString *unit = [self stringFrom:jsonDict[@"currency"] fallback:@""];
    if (unit.length == 0) {
        unit = [self stringFrom:jsonDict[@"unit"] fallback:@""];
    }

    id amount = [[amountClass alloc] init];
    amount = [self invokeInstanceSelectorReturningObject:@"initWithAmount:unit:" target:amount args:@[@(value), unit]];
    if (amount == nil) {
        amount = [[amountClass alloc] init];
        amount = [self invokeInstanceSelectorReturningObject:@"initWithUnit:value:" target:amount args:@[unit, [[NSDecimalNumber alloc] initWithDouble:value]]];
    }
    if (amount == nil) {
        amount = [[amountClass alloc] init];
        [self setValueSafely:@(value) key:@"amount" target:amount];
        if (unit.length > 0) {
            [self setValueSafely:unit key:@"unit" target:amount];
        }
    }

    return amount;
}

- (id)buildEcommerceReferrerFromJSON:(NSDictionary *)json {
    NSDictionary *jsonDict = [self dictionaryFromObject:json];
    if (jsonDict == nil) {
        return nil;
    }

    Class referrerClass = [self ecommerceReferrerClass];
    if (referrerClass == Nil) {
        return nil;
    }

    id referrer = [[referrerClass alloc] init];

    NSString *type = [self stringFrom:jsonDict[@"type"] fallback:@""];
    NSString *identifier = [self stringFrom:jsonDict[@"identifier"] fallback:@""];
    id screen = jsonDict[@"screen"] != nil ? [self buildEcommerceScreenFromJSON:jsonDict[@"screen"]] : nil;

    // SDK 6.x: readonly properties — use the full initializer.
    id initialized = [self invokeInstanceSelectorReturningObject:@"initWithType:identifier:screen:"
                                                          target:referrer
                                                            args:@[type.length > 0 ? type : [NSNull null],
                                                                   identifier.length > 0 ? identifier : [NSNull null],
                                                                   screen ?: [NSNull null]]];
    if (initialized != nil) {
        return initialized;
    }

    // Legacy fallbacks: KVC setters.
    if (type.length > 0) {
        [self setValueSafely:type key:@"type" target:referrer];
    }

    if (identifier.length > 0) {
        [self setValueSafely:identifier key:@"identifier" target:referrer];
    }

    if (screen != nil) {
        [self setValueSafely:screen key:@"screen" target:referrer];
    }

    return referrer;
}

- (id)buildEcommerceCartItemFromJSON:(NSDictionary *)json {
    NSDictionary *jsonDict = [self dictionaryFromObject:json];
    if (jsonDict == nil) {
        return nil;
    }

    Class cartItemClass = [self ecommerceCartItemClass];
    if (cartItemClass == Nil) {
        return nil;
    }

    id product = [self buildEcommerceProductFromJSON:jsonDict[@"product"]];
    id price = [self buildEcommercePriceFromJSON:jsonDict[@"price"]];

    double quantity = 1.0;
    id qtyValue = jsonDict[@"quantity"];
    if ([qtyValue isKindOfClass:[NSNumber class]]) {
        quantity = [qtyValue doubleValue];
    }

    id cartItem = [[cartItemClass alloc] init];
    if (product != nil && price != nil) {
        cartItem = [self invokeInstanceSelectorReturningObject:@"initWithProduct:price:quantity:" target:cartItem args:@[product, price, @(quantity)]];
    }
    if (cartItem == nil && product != nil && price != nil) {
        cartItem = [[cartItemClass alloc] init];
        NSDecimalNumber *qtyDecimal = [[NSDecimalNumber alloc] initWithDouble:quantity];
        id referrer = jsonDict[@"referrer"] != nil ? [self buildEcommerceReferrerFromJSON:jsonDict[@"referrer"]] : nil;
        cartItem = [self invokeInstanceSelectorReturningObject:@"initWithProduct:quantity:revenue:referrer:" target:cartItem args:@[product, qtyDecimal, price, referrer ?: [NSNull null]]];
    }
    if (cartItem == nil && product != nil) {
        cartItem = [self invokeInstanceSelectorReturningObject:@"initWithProduct:quantity:" target:[[cartItemClass alloc] init] args:@[product, @(quantity)]];
    }
    if (cartItem == nil) {
        cartItem = [[cartItemClass alloc] init];
        if (product != nil) {
            [self setValueSafely:product key:@"product" target:cartItem];
        }
        if (price != nil) {
            [self setValueSafely:price key:@"price" target:cartItem];
        }
        [self setValueSafely:@(quantity) key:@"quantity" target:cartItem];
    }

    if (jsonDict[@"referrer"] != nil) {
        id referrer = [self buildEcommerceReferrerFromJSON:jsonDict[@"referrer"]];
        if (referrer != nil) {
            [self setValueSafely:referrer key:@"referrer" target:cartItem];
        }
    }

    return cartItem;
}

- (id)buildEcommerceOrderFromJSON:(NSDictionary *)json {
    NSDictionary *jsonDict = [self dictionaryFromObject:json];
    if (jsonDict == nil) {
        return nil;
    }

    Class orderClass = [self ecommerceOrderClass];
    if (orderClass == Nil) {
        return nil;
    }

    NSString *orderId = [self stringFrom:jsonDict[@"id"] fallback:@""];
    NSMutableArray *items = [NSMutableArray array];

    if ([jsonDict[@"items"] isKindOfClass:[NSArray class]]) {
        for (id itemJson in jsonDict[@"items"]) {
            id item = [self buildEcommerceCartItemFromJSON:itemJson];
            if (item != nil) {
        [items addObject:item];
            }
        }
    }

    id order = [[orderClass alloc] init];
    order = [self invokeInstanceSelectorReturningObject:@"initWithIdentifier:items:" target:order args:@[orderId, items]];
    if (order == nil) {
        order = [[orderClass alloc] init];
        NSDictionary *orderPayload = [jsonDict[@"payload"] isKindOfClass:[NSDictionary class]] ? jsonDict[@"payload"] : @{};
        order = [self invokeInstanceSelectorReturningObject:@"initWithIdentifier:cartItems:payload:" target:order args:@[orderId, items, orderPayload]];
    }
    if (order == nil) {
        order = [self invokeInstanceSelectorReturningObject:@"initWithOrderId:items:" target:[[orderClass alloc] init] args:@[orderId, items]];
    }
    if (order == nil) {
        order = [[orderClass alloc] init];
        [self setValueSafely:orderId key:@"identifier" target:order];
        if (items.count > 0) {
            [self setValueSafely:items key:@"items" target:order];
        }
    }

    if ([jsonDict[@"payload"] isKindOfClass:[NSDictionary class]]) {
        [self setValueSafely:jsonDict[@"payload"] key:@"payload" target:order];
    }

    return order;
}

- (BOOL)reportEcommerceNativeFromPayload:(NSDictionary *)payload apiKey:(NSString *)apiKey errorMessage:(NSString **)errorMessage {
    NSString *eventType = [[self stringFrom:payload[@"eventType"] fallback:@""] lowercaseString];
    id ecomEvent = [self buildEcommerceEventFromPayload:payload eventType:eventType errorMessage:errorMessage];
    if (ecomEvent == nil) {
        return NO;
    }

    Class appMetricaClass = [self appMetricaClass];
    void (^onFailure)(NSError *) = ^(NSError *error) {
        [self debugLog:[NSString stringWithFormat:@"reportEcommerce failure: %@", error]];
    };

    if ([self invokeClassSelector:@"reportECommerce:onFailure:" onClass:appMetricaClass args:@[ecomEvent, onFailure] returnValue:nil]) {
        return YES;
    }
    if ([self invokeClassSelector:@"reportECommerce:" onClass:appMetricaClass args:@[ecomEvent] returnValue:nil]) {
        return YES;
    }

    id reporter = [self appMetricaReporterForApiKey:apiKey];
    if (reporter != nil) {
        if ([self invokeInstanceSelector:@"reportECommerce:onFailure:" target:reporter args:@[ecomEvent, onFailure]]) {
            return YES;
        }
        if ([self invokeInstanceSelector:@"reportECommerce:" target:reporter args:@[ecomEvent]]) {
            return YES;
        }
    }

    if (errorMessage != nil) {
        *errorMessage = @"reportECommerce API is unavailable on this AppMetrica iOS SDK version.";
    }
    return NO;
}

- (NSDecimalNumber *)decimalValueFromObject:(id)value fallback:(NSDecimalNumber *)fallback {
    if ([value isKindOfClass:[NSNumber class]]) {
        return [NSDecimalNumber decimalNumberWithString:[(NSNumber *)value stringValue]];
    }
    if ([value isKindOfClass:[NSString class]]) {
        NSDecimalNumber *decimal = [NSDecimalNumber decimalNumberWithString:(NSString *)value];
        if (![decimal isEqualToNumber:[NSDecimalNumber notANumber]]) {
            return decimal;
        }
    }
    return fallback;
}

- (id)buildAdRevenueInfoFromPayload:(NSDictionary *)payload errorMessage:(NSString **)errorMessage {
    NSDecimalNumber *amount = [self decimalValueFromObject:payload[@"amount"] fallback:nil];
    if (amount == nil) {
        amount = [self decimalValueFromObject:payload[@"revenue"] fallback:nil];
    }
    if (amount == nil) {
        amount = [self decimalValueFromObject:payload[@"value"] fallback:nil];
    }

    NSString *currency = [self stringFrom:payload[@"currency"] fallback:@""];
    if (amount == nil || currency.length == 0) {
        if (errorMessage != nil) {
            *errorMessage = @"adRevenue.amount (or revenue/value) and adRevenue.currency are required.";
        }
        return nil;
    }

    Class mutableAdRevenueInfoClass = NSClassFromString(@"AMAMutableAdRevenueInfo");
    if (mutableAdRevenueInfoClass == Nil) {
        mutableAdRevenueInfoClass = NSClassFromString(@"AppMetricaMutableAdRevenueInfo");
    }

    if (mutableAdRevenueInfoClass == Nil) {
        if (errorMessage != nil) {
            *errorMessage = @"AMAMutableAdRevenueInfo/AppMetricaMutableAdRevenueInfo class is unavailable.";
        }
        return nil;
    }

    id mutableAdRevenueInfo = [[mutableAdRevenueInfoClass alloc] init];
    id initialized = [self invokeInstanceSelectorReturningObject:@"initWithAdRevenue:currency:" target:mutableAdRevenueInfo args:@[amount, currency]];
    if (initialized != nil) {
        mutableAdRevenueInfo = initialized;
    } else {
        initialized = [self invokeInstanceSelectorReturningObject:@"initWithAmount:currency:" target:mutableAdRevenueInfo args:@[amount, currency]];
        if (initialized != nil) {
            mutableAdRevenueInfo = initialized;
        }
    }

    NSString *adTypeString = [self stringFrom:payload[@"adType"] fallback:@""];
    if (adTypeString.length > 0) {
        // Try the string first (older SDKs declare adType as NSString); the
        // 6.x SDK declares it as AMAAdType (NS_ENUM(NSUInteger)) and rejects
        // NSString values via KVC — fall back to the raw enum number so the
        // ad type is NOT silently dropped on iOS.
        if ([self trySetValueSafely:adTypeString key:@"adType" target:mutableAdRevenueInfo]) {
            [self debugLog:[NSString stringWithFormat:@"reportAdRevenue: adType applied as string: %@", adTypeString]];
        } else {
            NSNumber *adTypeRaw = [self adTypeRawValueFromString:adTypeString];
            if (adTypeRaw != nil) {
                if ([self trySetValueSafely:adTypeRaw key:@"adType" target:mutableAdRevenueInfo]) {
                    [self debugLog:[NSString stringWithFormat:@"reportAdRevenue: adType applied as raw enum %@ (%@)", adTypeRaw, adTypeString]];
                } else {
                    [self debugLog:[NSString stringWithFormat:@"reportAdRevenue: adType property unavailable, value ignored: %@", adTypeString]];
                }
            } else {
                [self debugLog:[NSString stringWithFormat:@"reportAdRevenue: unknown adType value ignored: %@", adTypeString]];
            }
        }
    }
    [self setValueSafely:[self stringFrom:payload[@"adNetwork"] fallback:@""] key:@"adNetwork" target:mutableAdRevenueInfo];
    [self setValueSafely:[self stringFrom:payload[@"adUnitId"] fallback:@""] key:@"adUnitID" target:mutableAdRevenueInfo];
    [self setValueSafely:[self stringFrom:payload[@"adUnitName"] fallback:@""] key:@"adUnitName" target:mutableAdRevenueInfo];
    [self setValueSafely:[self stringFrom:payload[@"adPlacementId"] fallback:@""] key:@"adPlacementID" target:mutableAdRevenueInfo];
    [self setValueSafely:[self stringFrom:payload[@"adPlacementName"] fallback:@""] key:@"adPlacementName" target:mutableAdRevenueInfo];
    [self setValueSafely:[self stringFrom:payload[@"precision"] fallback:@""] key:@"precision" target:mutableAdRevenueInfo];

    id payloadObject = payload[@"payload"];
    if ([payloadObject isKindOfClass:[NSDictionary class]]) {
        [self setValueSafely:payloadObject key:@"payload" target:mutableAdRevenueInfo];
    }

    id copied = [self invokeInstanceSelectorReturningObject:@"copy" target:mutableAdRevenueInfo args:@[]];
    return copied != nil ? copied : mutableAdRevenueInfo;
}

- (BOOL)reportAdRevenueNativeFromPayload:(NSDictionary *)payload apiKey:(NSString *)apiKey errorMessage:(NSString **)errorMessage {
    id adRevenueInfo = [self buildAdRevenueInfoFromPayload:payload errorMessage:errorMessage];
    if (adRevenueInfo == nil) {
        return NO;
    }

    Class appMetricaClass = [self appMetricaClass];
    void (^onFailure)(NSError *) = ^(NSError *error) {
        [self debugLog:[NSString stringWithFormat:@"reportAdRevenue failure: %@", error]];
    };

    if ([self invokeClassSelector:@"reportAdRevenue:onFailure:" onClass:appMetricaClass args:@[adRevenueInfo, onFailure] returnValue:nil]) {
        return YES;
    }
    if ([self invokeClassSelector:@"reportAdRevenue:" onClass:appMetricaClass args:@[adRevenueInfo] returnValue:nil]) {
        return YES;
    }

    id reporter = [self appMetricaReporterForApiKey:apiKey];
    if (reporter != nil) {
        if ([self invokeInstanceSelector:@"reportAdRevenue:onFailure:" target:reporter args:@[adRevenueInfo, onFailure]]) {
            return YES;
        }
        if ([self invokeInstanceSelector:@"reportAdRevenue:" target:reporter args:@[adRevenueInfo]]) {
            return YES;
        }
    }

    if (errorMessage != nil) {
        *errorMessage = @"reportAdRevenue API is unavailable on this AppMetrica iOS SDK version.";
    }
    return NO;
}

- (NSDictionary *)startupParamsForRequestedKeys:(NSArray *)requestedKeys {
    NSMutableDictionary *result = [NSMutableDictionary dictionary];
    Class appMetricaClass = [self appMetricaClass];

    NSDictionary *selectorCandidates = @{
        // SDK 6.x exposes UUID as a class property (getter "UUID"); older
        // SDKs used the lowercase selectors below.
        @"appmetrica_uuid": @[ @"UUID", @"uuid", @"appMetricaUUID", @"appmetricaUUID" ],
        @"appmetrica_device_id": @[ @"deviceID", @"deviceId", @"appMetricaDeviceID" ],
        @"appmetrica_device_id_hash": @[ @"deviceIDHash", @"deviceIdHash", @"appMetricaDeviceIDHash" ]
    };

    // ── Synchronous path: direct property/selector access ──────────────────
    for (id keyValue in requestedKeys) {
        NSString *key = [self stringFrom:keyValue fallback:@""];
        if (key.length == 0) {
            continue;
        }

        id resolvedValue = @"";
        NSArray *candidates = selectorCandidates[key];
        if ([candidates isKindOfClass:[NSArray class]]) {
            for (NSString *selectorName in candidates) {
                __unsafe_unretained id value = nil;
                if ([self invokeClassSelector:selectorName onClass:appMetricaClass args:@[] returnValue:&value] && value != nil) {
                    NSString *stringValue = [self stringFrom:value fallback:@""];
                    if (stringValue.length > 0) {
                        resolvedValue = stringValue;
                        break;
                    }
                }
            }
        }

        result[key] = resolvedValue;
    }

    // ── Async fallback: requestStartupIdentifiersWithKeys (SDK 6.x) ────────
    // If we got empty results from the sync path, try the documented async API
    // using a dispatch semaphore to make it synchronous for the Cordova bridge.
    BOOL needAsync = YES;
    for (NSString *key in result.allKeys) {
        id val = result[key];
        if ([val isKindOfClass:[NSString class]] && [(NSString *)val length] > 0) {
            needAsync = NO;
            break;
        }
    }

    if (needAsync) {
        NSMutableArray *apiKeys = [NSMutableArray array];
        NSDictionary *keyToConstant = @{
            @"appmetrica_uuid": @"kAMAUUIDKey",
            @"appmetrica_device_id": @"kAMADeviceIDKey",
            @"appmetrica_device_id_hash": @"kAMADeviceIDHashKey"
        };

        for (id keyValue in requestedKeys) {
            NSString *key = [self stringFrom:keyValue fallback:@""];
            NSString *constantName = keyToConstant[key];
            if (constantName.length > 0) {
                // Resolve the constant value from the SDK
                id constPtr = [self resolvePointerConstant:constantName];
                if (constPtr != nil) {
                    [apiKeys addObject:constPtr];
                }
            }
        }

        if (apiKeys.count > 0) {
            dispatch_semaphore_t semaphore = dispatch_semaphore_create(0);
            __block NSDictionary *asyncResult = nil;

            SEL requestSel = NSSelectorFromString(@"requestStartupIdentifiersWithKeys:completionQueue:completionBlock:");
            if ([appMetricaClass respondsToSelector:requestSel]) {
                void (^completionBlock)(NSDictionary *, NSError *) = ^(NSDictionary *identifiers, NSError *error) {
                    asyncResult = identifiers;
                    dispatch_semaphore_signal(semaphore);
                };

                NSMethodSignature *sig = [appMetricaClass methodSignatureForSelector:requestSel];
                if (sig != nil && sig.numberOfArguments == 5) {
                    NSInvocation *inv = [NSInvocation invocationWithMethodSignature:sig];
                    inv.target = appMetricaClass;
                    inv.selector = requestSel;
                    [inv setArgument:&apiKeys atIndex:2];
                    // completionQueue: nil (use default)
                    id nilQueue = nil;
                    [inv setArgument:&nilQueue atIndex:3];
                    [inv setArgument:&completionBlock atIndex:4];
                    [inv invoke];

                    // Wait up to 2 seconds for the async callback
                    dispatch_time_t timeout = dispatch_time(DISPATCH_TIME_NOW, 2 * NSEC_PER_SEC);
                    if (dispatch_semaphore_wait(semaphore, timeout) == 0 && asyncResult != nil) {
                        // Map the returned StartupKey constants back to our string keys
                        NSDictionary *resultKeyToConstant = @{
                            @"kAMAUUIDKey": @"appmetrica_uuid",
                            @"kAMADeviceIDKey": @"appmetrica_device_id",
                            @"kAMADeviceIDHashKey": @"appmetrica_device_id_hash"
                        };
                        for (NSString *constName in resultKeyToConstant) {
                            NSString *outKey = resultKeyToConstant[constName];
                            id constPtr2 = [self resolvePointerConstant:constName];
                            if (constPtr2 != nil) {
                                id asyncValue = asyncResult[constPtr2];
                                if (asyncValue != nil) {
                                    result[outKey] = [self stringFrom:asyncValue fallback:@""];
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    return result;
}

- (void)requestDeferredDeeplinkInternal {
    Class appMetricaClass = [self appMetricaClass];

    [self debugLog:@"requestDeferredDeeplinkInternal registering native callback."];

    void (^completionOneArg)(id) = ^(id first) {
        [self debugLog:[NSString stringWithFormat:@"requestDeferredDeeplink callback(oneArg) first=%@", [self logStringFromObject:first]]];
        if ([first isKindOfClass:[NSString class]]) {
            [self fireEventWithName:EVENT_ON_DEFERRED_DEEPLINK_LOADED withData:@{ @"deeplink": (NSString *)first }];
            return;
        }

        NSDictionary *errorData = @{ @"description": @"requestDeferredDeeplink returned unsupported result format." };
        [self fireEventWithName:EVENT_ON_DEFERRED_DEEPLINK_ERROR withData:errorData];
    };

    void (^completionTwoArgs)(id, id) = ^(id first, id second) {
        [self debugLog:[NSString stringWithFormat:@"requestDeferredDeeplink callback(twoArgs) first=%@, second=%@", [self logStringFromObject:first], [self logStringFromObject:second]]];
        if ([first isKindOfClass:[NSString class]] && (second == nil || [second isKindOfClass:[NSNull class]])) {
            [self fireEventWithName:EVENT_ON_DEFERRED_DEEPLINK_LOADED withData:@{ @"deeplink": (NSString *)first }];
            return;
        }

        NSString *description = @"requestDeferredDeeplink failed.";
        NSString *referrer = @"";

        if ([first isKindOfClass:[NSError class]]) {
            description = [(NSError *)first localizedDescription] ?: description;
            referrer = [self stringFrom:second fallback:@""];
        } else if ([second isKindOfClass:[NSError class]]) {
            description = [(NSError *)second localizedDescription] ?: description;
            referrer = [self stringFrom:first fallback:@""];
        }

        NSMutableDictionary *errorData = [NSMutableDictionary dictionaryWithObject:description forKey:@"description"];
        if (referrer.length > 0) {
            errorData[@"referrer"] = referrer;
        }
        [self fireEventWithName:EVENT_ON_DEFERRED_DEEPLINK_ERROR withData:errorData];
    };

    if ([self invokeClassSelector:@"requestDeferredDeeplinkWithCompletion:" onClass:appMetricaClass args:@[completionTwoArgs] returnValue:nil]) {
        return;
    }
    if ([self invokeClassSelector:@"requestDeferredDeeplinkWithCompletion:" onClass:appMetricaClass args:@[completionOneArg] returnValue:nil]) {
        return;
    }
    // SDK 5.x selector: requestDeferredDeeplinkWithCompletionHandler:.
    if ([self invokeClassSelector:@"requestDeferredDeeplinkWithCompletionHandler:" onClass:appMetricaClass args:@[completionTwoArgs] returnValue:nil]) {
        return;
    }
    if ([self invokeClassSelector:@"requestDeferredDeeplink" onClass:appMetricaClass args:@[] returnValue:nil]) {
        return;
    }

    NSDictionary *errorData = @{ @"description": @"requestDeferredDeeplink is not available in this AppMetrica iOS SDK version." };
    [self fireEventWithName:EVENT_ON_DEFERRED_DEEPLINK_ERROR withData:errorData];
}

- (void)requestDeferredDeeplinkParametersInternal {
    Class appMetricaClass = [self appMetricaClass];

    [self debugLog:@"requestDeferredDeeplinkParametersInternal registering native callback."];

    void (^completionOneArg)(id) = ^(id first) {
        [self debugLog:[NSString stringWithFormat:@"requestDeferredDeeplinkParameters callback(oneArg) first=%@", [self logStringFromObject:first]]];
        if ([first isKindOfClass:[NSDictionary class]]) {
            [self fireEventWithName:EVENT_ON_DEFERRED_DEEPLINK_PARAMETERS_LOADED withData:@{ @"parameters": first }];
            return;
        }

        NSDictionary *errorData = @{ @"description": @"requestDeferredDeeplinkParameters returned unsupported result format." };
        [self fireEventWithName:EVENT_ON_DEFERRED_DEEPLINK_PARAMETERS_ERROR withData:errorData];
    };

    void (^completionTwoArgs)(id, id) = ^(id first, id second) {
        [self debugLog:[NSString stringWithFormat:@"requestDeferredDeeplinkParameters callback(twoArgs) first=%@, second=%@", [self logStringFromObject:first], [self logStringFromObject:second]]];
        if ([first isKindOfClass:[NSDictionary class]] && (second == nil || [second isKindOfClass:[NSNull class]])) {
            [self fireEventWithName:EVENT_ON_DEFERRED_DEEPLINK_PARAMETERS_LOADED withData:@{ @"parameters": first }];
            return;
        }

        NSString *description = @"requestDeferredDeeplinkParameters failed.";
        NSString *referrer = @"";

        if ([first isKindOfClass:[NSError class]]) {
            description = [(NSError *)first localizedDescription] ?: description;
            referrer = [self stringFrom:second fallback:@""];
        } else if ([second isKindOfClass:[NSError class]]) {
            description = [(NSError *)second localizedDescription] ?: description;
            referrer = [self stringFrom:first fallback:@""];
        }

        NSMutableDictionary *errorData = [NSMutableDictionary dictionaryWithObject:description forKey:@"description"];
        if (referrer.length > 0) {
            errorData[@"referrer"] = referrer;
        }
        [self fireEventWithName:EVENT_ON_DEFERRED_DEEPLINK_PARAMETERS_ERROR withData:errorData];
    };

    if ([self invokeClassSelector:@"requestDeferredDeeplinkParametersWithCompletion:" onClass:appMetricaClass args:@[completionTwoArgs] returnValue:nil]) {
        return;
    }
    if ([self invokeClassSelector:@"requestDeferredDeeplinkParametersWithCompletion:" onClass:appMetricaClass args:@[completionOneArg] returnValue:nil]) {
        return;
    }
    // SDK 5.x selector: requestDeferredDeeplinkParametersWithCompletionHandler:.
    if ([self invokeClassSelector:@"requestDeferredDeeplinkParametersWithCompletionHandler:" onClass:appMetricaClass args:@[completionTwoArgs] returnValue:nil]) {
        return;
    }
    if ([self invokeClassSelector:@"requestDeferredDeeplinkParameters" onClass:appMetricaClass args:@[] returnValue:nil]) {
        return;
    }

    NSDictionary *errorData = @{ @"description": @"requestDeferredDeeplinkParameters is not available in this AppMetrica iOS SDK version." };
    [self fireEventWithName:EVENT_ON_DEFERRED_DEEPLINK_PARAMETERS_ERROR withData:errorData];
}

- (id)appMetricaReporterForApiKey:(NSString *)apiKey {
    Class appMetricaClass = [self appMetricaClass];
    NSString *effectiveApiKey = apiKey.length > 0 ? apiKey : @"";

    if (effectiveApiKey.length == 0) {
        return nil;
    }

    __unsafe_unretained id reporter = nil;
    if ([self invokeClassSelector:@"reporterForAPIKey:" onClass:appMetricaClass args:@[effectiveApiKey] returnValue:&reporter]) {
        return reporter;
    }

    if ([self invokeClassSelector:@"reporterForApiKey:" onClass:appMetricaClass args:@[effectiveApiKey] returnValue:&reporter]) {
        return reporter;
    }

    return nil;
}

- (NSDecimalNumber *)decimalPriceFromRevenue:(NSDictionary *)revenue currencyOut:(NSString **)currencyOut errorMessage:(NSString **)errorMessage {
    NSDictionary *priceJson = [revenue objectForKey:@"price"];
    if ([priceJson isKindOfClass:[NSDictionary class]]) {
        id amountValue = [priceJson objectForKey:@"amount"];
        NSString *currency = [self stringFrom:[priceJson objectForKey:@"currency"] fallback:@""];
        if (currency.length == 0) {
            if (errorMessage != nil) {
        *errorMessage = @"revenue.price.currency is required.";
            }
            return nil;
        }

        NSString *amountString = [self stringFrom:amountValue fallback:@""];
        NSDecimalNumber *amountDecimal = [NSDecimalNumber decimalNumberWithString:amountString];
        if ([amountDecimal isEqualToNumber:[NSDecimalNumber notANumber]]) {
            if (errorMessage != nil) {
        *errorMessage = @"revenue.price.amount must be a valid decimal number.";
            }
            return nil;
        }

        if (currencyOut != nil) {
            *currencyOut = currency;
        }
        return amountDecimal;
    }

    long long priceMicros = 0;
    BOOL hasPriceMicros = NO;
    id priceMicrosValue = [revenue objectForKey:@"priceMicros"];
    if (priceMicrosValue != nil && ![priceMicrosValue isKindOfClass:[NSNull class]]) {
        priceMicros = [[self stringFrom:priceMicrosValue fallback:@"0"] longLongValue];
        hasPriceMicros = YES;
    }

    if (!hasPriceMicros) {
        id amountMicrosValue = [revenue objectForKey:@"amountMicros"];
        if (amountMicrosValue != nil && ![amountMicrosValue isKindOfClass:[NSNull class]]) {
            priceMicros = [[self stringFrom:amountMicrosValue fallback:@"0"] longLongValue];
            hasPriceMicros = YES;
        }
    }

    if (!hasPriceMicros) {
        if (errorMessage != nil) {
            *errorMessage = @"revenue.price.amount (or revenue.priceMicros/amountMicros) is required.";
        }
        return nil;
    }

    NSString *currency = [self stringFrom:[revenue objectForKey:@"currency"] fallback:@""];
    if (currency.length == 0) {
        if (errorMessage != nil) {
            *errorMessage = @"revenue.currency is required.";
        }
        return nil;
    }

    NSDecimalNumber *micros = [NSDecimalNumber decimalNumberWithString:[NSString stringWithFormat:@"%lld", priceMicros]];
    NSDecimalNumber *price = [micros decimalNumberByDividingBy:[NSDecimalNumber decimalNumberWithString:@"1000000"]];

    if (currencyOut != nil) {
        *currencyOut = currency;
    }
    return price;
}

- (NSData *)receiptDataFromReceipt:(NSDictionary *)receipt {
    NSString *receiptDataString = [self stringFrom:[receipt objectForKey:@"data"] fallback:@""];
    if (receiptDataString.length == 0) {
        return nil;
    }

    NSData *base64Data = [[NSData alloc] initWithBase64EncodedString:receiptDataString options:0];
    if (base64Data != nil && base64Data.length > 0) {
        return base64Data;
    }

    return [receiptDataString dataUsingEncoding:NSUTF8StringEncoding];
}

- (id)buildRevenueInfoFromRevenue:(NSDictionary *)revenue receipt:(NSDictionary *)receipt errorMessage:(NSString **)errorMessage {
    NSDictionary *normalizedRevenue = [self revenueByInjectingDefaultSource:revenue source:@"AppStore"];

    NSString *currency = @"";
    NSDecimalNumber *price = [self decimalPriceFromRevenue:normalizedRevenue currencyOut:&currency errorMessage:errorMessage];
    if (price == nil) {
        return nil;
    }

    Class mutableRevenueInfoClass = NSClassFromString(@"AMAMutableRevenueInfo");
    if (mutableRevenueInfoClass == Nil) {
        mutableRevenueInfoClass = NSClassFromString(@"AppMetricaMutableRevenueInfo");
    }

    if (mutableRevenueInfoClass == Nil) {
        if (errorMessage != nil) {
            *errorMessage = @"AMAMutableRevenueInfo/AppMetricaMutableRevenueInfo class is unavailable.";
        }
        return nil;
    }

    id mutableRevenueInfo = [[mutableRevenueInfoClass alloc] init];
    mutableRevenueInfo = [self invokeInstanceSelectorReturningObject:@"initWithPriceDecimal:currency:" target:mutableRevenueInfo args:@[price, currency]];
    if (mutableRevenueInfo == nil) {
        if (errorMessage != nil) {
            *errorMessage = @"initWithPriceDecimal:currency: is unavailable in this AppMetrica iOS SDK version.";
        }
        return nil;
    }

    NSString *productID = [self firstNonEmptyString:normalizedRevenue keys:@[@"productID", @"productId"]];
    if (productID.length > 0) {
        [self setValueSafely:productID key:@"productID" target:mutableRevenueInfo];
    }

    NSInteger quantity = [self intArgValue:[normalizedRevenue objectForKey:@"quantity"] fallback:1];
    if (quantity > 0) {
        [self setValueSafely:@(quantity) key:@"quantity" target:mutableRevenueInfo];
    }

    id payload = [normalizedRevenue objectForKey:@"payload"];
    if ([payload isKindOfClass:[NSDictionary class]]) {
        [self setValueSafely:payload key:@"payload" target:mutableRevenueInfo];
    }

    if (receipt != nil) {
        NSString *transactionID = [self firstNonEmptyString:normalizedRevenue keys:@[@"transactionID", @"transactionId"]];
        if (transactionID.length == 0) {
            if (errorMessage != nil) {
        *errorMessage = @"revenue.transactionID is required for reportRevenueWithValidation on iOS.";
            }
            return nil;
        }
        [self setValueSafely:transactionID key:@"transactionID" target:mutableRevenueInfo];

        NSData *receiptData = [self receiptDataFromReceipt:receipt];
        if (receiptData == nil || receiptData.length == 0) {
            if (errorMessage != nil) {
        *errorMessage = @"receipt.data is required for reportRevenueWithValidation.";
            }
            return nil;
        }
        [self setValueSafely:receiptData key:@"receiptData" target:mutableRevenueInfo];
    }

    id copiedRevenue = [self invokeInstanceSelectorReturningObject:@"copy" target:mutableRevenueInfo args:@[]];
    return copiedRevenue != nil ? copiedRevenue : mutableRevenueInfo;
}

- (BOOL)reportRevenueNativeWithRevenue:(NSDictionary *)revenue receipt:(NSDictionary *)receipt apiKey:(NSString *)apiKey errorMessage:(NSString **)errorMessage {
    id revenueInfo = [self buildRevenueInfoFromRevenue:revenue receipt:receipt errorMessage:errorMessage];
    if (revenueInfo == nil) {
        return NO;
    }

    Class appMetricaClass = [self appMetricaClass];

    void (^onFailure)(NSError *) = ^(NSError *error) {
        [self debugLog:[NSString stringWithFormat:@"reportRevenue failure: %@", error]];
    };

    if ([self invokeClassSelector:@"reportRevenue:onFailure:" onClass:appMetricaClass args:@[revenueInfo, onFailure] returnValue:nil]) {
        return YES;
    }

    if ([self invokeClassSelector:@"reportRevenue:" onClass:appMetricaClass args:@[revenueInfo] returnValue:nil]) {
        return YES;
    }

    id reporter = [self appMetricaReporterForApiKey:apiKey];
    if (reporter == nil) {
        if (errorMessage != nil) {
            *errorMessage = @"Unable to resolve AppMetrica reporter for API key and class-level reportRevenue is unavailable.";
        }
        return NO;
    }

    if ([self invokeInstanceSelector:@"reportRevenue:onFailure:" target:reporter args:@[revenueInfo, onFailure]]) {
        return YES;
    }

    if ([self invokeInstanceSelector:@"reportRevenue:" target:reporter args:@[revenueInfo]]) {
        return YES;
    }

    if (errorMessage != nil) {
        *errorMessage = @"reportRevenue API is unavailable on this AppMetrica iOS SDK version.";
    }
    return NO;
}

#pragma mark - Runtime Invocation Helpers

- (void)setInvocationArgument:(NSInvocation *)invocation atIndex:(NSUInteger)index fromArg:(id)arg withType:(const char *)argType {
    if (strcmp(argType, @encode(BOOL)) == 0 || strcmp(argType, @encode(bool)) == 0) {
        BOOL value = [arg respondsToSelector:@selector(boolValue)] ? [arg boolValue] : NO;
        [invocation setArgument:&value atIndex:index];
    } else if (strcmp(argType, @encode(int)) == 0) {
        int value = [arg respondsToSelector:@selector(intValue)] ? [arg intValue] : 0;
        [invocation setArgument:&value atIndex:index];
    } else if (strcmp(argType, @encode(unsigned int)) == 0) {
        unsigned int value = [arg respondsToSelector:@selector(unsignedIntValue)] ? [arg unsignedIntValue] : 0;
        [invocation setArgument:&value atIndex:index];
    } else if (strcmp(argType, @encode(double)) == 0) {
        double value = [arg respondsToSelector:@selector(doubleValue)] ? [arg doubleValue] : 0.0;
        [invocation setArgument:&value atIndex:index];
    } else if (strcmp(argType, @encode(float)) == 0) {
        float value = [arg respondsToSelector:@selector(floatValue)] ? [arg floatValue] : 0.0f;
        [invocation setArgument:&value atIndex:index];
    } else if (strcmp(argType, @encode(long)) == 0) {
        long value = [arg respondsToSelector:@selector(longValue)] ? [arg longValue] : 0;
        [invocation setArgument:&value atIndex:index];
    } else if (strcmp(argType, @encode(unsigned long)) == 0) {
        unsigned long value = [arg respondsToSelector:@selector(unsignedLongValue)] ? [arg unsignedLongValue] : 0;
        [invocation setArgument:&value atIndex:index];
    } else if (strcmp(argType, @encode(long long)) == 0) {
        long long value = [arg respondsToSelector:@selector(longLongValue)] ? [arg longLongValue] : 0;
        [invocation setArgument:&value atIndex:index];
    } else if (strcmp(argType, @encode(unsigned long long)) == 0) {
        unsigned long long value = [arg respondsToSelector:@selector(unsignedLongLongValue)] ? [arg unsignedLongLongValue] : 0;
        [invocation setArgument:&value atIndex:index];
    } else if (strcmp(argType, @encode(short)) == 0) {
        short value = [arg respondsToSelector:@selector(shortValue)] ? [arg shortValue] : 0;
        [invocation setArgument:&value atIndex:index];
    } else {
        id value = ([arg isKindOfClass:[NSNull class]] ? nil : arg);
        [invocation setArgument:&value atIndex:index];
    }
}

- (BOOL)invokeClassSelector:(NSString *)selectorName onClass:(Class)klass args:(NSArray *)args returnValue:(id __unsafe_unretained *)returnValue {
    if (klass == Nil) {
        return NO;
    }

    SEL selector = NSSelectorFromString(selectorName);
    if (![klass respondsToSelector:selector]) {
        return NO;
    }

    NSMethodSignature *signature = [klass methodSignatureForSelector:selector];
    if (signature == nil || signature.numberOfArguments != (NSUInteger)(2 + args.count)) {
        return NO;
    }

    NSInvocation *invocation = [NSInvocation invocationWithMethodSignature:signature];
    invocation.target = klass;
    invocation.selector = selector;

    for (NSUInteger i = 0; i < args.count; i++) {
        [self setInvocationArgument:invocation atIndex:i + 2 fromArg:args[i] withType:[signature getArgumentTypeAtIndex:i + 2]];
    }

    @try {
        [invocation invoke];
    } @catch (NSException *exception) {
        [self debugLog:[NSString stringWithFormat:@"invokeClassSelector %@ exception: %@", selectorName, exception.reason]];
        return NO;
    }

    if (returnValue != nil && signature.methodReturnLength > 0) {
        __unsafe_unretained id value = nil;
        [invocation getReturnValue:&value];
        *returnValue = value;
    }

    return YES;
}

- (id)invokeInstanceSelectorReturningObject:(NSString *)selectorName target:(id)target args:(NSArray *)args {
    if (target == nil) {
        return nil;
    }

    SEL selector = NSSelectorFromString(selectorName);
    if (![target respondsToSelector:selector]) {
        return nil;
    }

    NSMethodSignature *signature = [target methodSignatureForSelector:selector];
    if (signature == nil || signature.numberOfArguments != (NSUInteger)(2 + args.count)) {
        return nil;
    }

    NSInvocation *invocation = [NSInvocation invocationWithMethodSignature:signature];
    invocation.target = target;
    invocation.selector = selector;

    for (NSUInteger i = 0; i < args.count; i++) {
        [self setInvocationArgument:invocation atIndex:i + 2 fromArg:args[i] withType:[signature getArgumentTypeAtIndex:i + 2]];
    }

    @try {
        [invocation invoke];
    } @catch (NSException *exception) {
        [self debugLog:[NSString stringWithFormat:@"invokeInstanceSelectorReturningObject %@ exception: %@", selectorName, exception.reason]];
        return nil;
    }

    if (signature.methodReturnLength == 0) {
        return nil;
    }

    __unsafe_unretained id returnValue = nil;
    [invocation getReturnValue:&returnValue];
    return returnValue;
}

- (BOOL)invokeInstanceSelector:(NSString *)selectorName target:(id)target args:(NSArray *)args {
    if (target == nil) {
        return NO;
    }

    SEL selector = NSSelectorFromString(selectorName);
    if (![target respondsToSelector:selector]) {
        return NO;
    }

    NSMethodSignature *signature = [target methodSignatureForSelector:selector];
    if (signature == nil || signature.numberOfArguments != (NSUInteger)(2 + args.count)) {
        return NO;
    }

    NSInvocation *invocation = [NSInvocation invocationWithMethodSignature:signature];
    invocation.target = target;
    invocation.selector = selector;

    for (NSUInteger i = 0; i < args.count; i++) {
        [self setInvocationArgument:invocation atIndex:i + 2 fromArg:args[i] withType:[signature getArgumentTypeAtIndex:i + 2]];
    }

    @try {
        [invocation invoke];
    } @catch (NSException *exception) {
        [self debugLog:[NSString stringWithFormat:@"invokeInstanceSelector %@ exception: %@", selectorName, exception.reason]];
        return NO;
    }
    return YES;
}

#pragma mark - Value Helpers

- (NSString *)stringArg:(CDVInvokedUrlCommand *)command index:(NSUInteger)index fallback:(NSString *)fallback {
    id value = [command argumentAtIndex:index withDefault:fallback];
    return [self stringFrom:value fallback:fallback ?: @""];
}

- (void)debugLog:(NSString *)message {
    if (!self.isDebug || message.length == 0) {
        return;
    }
    NSLog(@"[%@] %@", TAG, message);
}

- (void)debugLogSent:(NSString *)operation payload:(id)payload {
    [self debugLog:[NSString stringWithFormat:@"sent %@ payload=%@", operation ?: @"(unknown)", [self logStringFromObject:payload]]];
}

- (void)debugLogRejected:(NSString *)operation reason:(NSString *)reason {
    [self debugLog:[NSString stringWithFormat:@"rejected %@ reason=%@", operation ?: @"(unknown)", reason ?: @"Unknown reason"]];
}

- (NSString *)logStringFromObject:(id)object {
    if (object == nil || [object isKindOfClass:[NSNull class]]) {
        return @"null";
    }

    if ([NSJSONSerialization isValidJSONObject:object]) {
        NSError *error = nil;
        NSData *jsonData = [NSJSONSerialization dataWithJSONObject:object options:0 error:&error];
        if (error == nil && jsonData != nil) {
            NSString *json = [[NSString alloc] initWithData:jsonData encoding:NSUTF8StringEncoding];
            if (json != nil) {
        return json;
            }
        }
    }

    if ([object isKindOfClass:[NSString class]]) {
        return (NSString *)object;
    }

    return [object description] ?: @"(unprintable)";
}

- (BOOL)boolArg:(CDVInvokedUrlCommand *)command index:(NSUInteger)index fallback:(BOOL)fallback {
    id value = [command argumentAtIndex:index withDefault:@(fallback)];
    if ([value isKindOfClass:[NSNumber class]]) {
        return [value boolValue];
    }
    if ([value isKindOfClass:[NSString class]]) {
        NSString *lower = [(NSString *)value lowercaseString];
        return [@[@"1", @"true", @"yes"] containsObject:lower];
    }
    return fallback;
}

- (NSInteger)intArg:(CDVInvokedUrlCommand *)command index:(NSUInteger)index fallback:(NSInteger)fallback {
    id value = [command argumentAtIndex:index withDefault:@(fallback)];
    if ([value isKindOfClass:[NSNumber class]]) {
        return [value integerValue];
    }
    if ([value isKindOfClass:[NSString class]]) {
        return [(NSString *)value integerValue];
    }
    return fallback;
}

- (NSInteger)intArgValue:(id)value fallback:(NSInteger)fallback {
    if ([value isKindOfClass:[NSNumber class]]) {
        return [value integerValue];
    }
    if ([value isKindOfClass:[NSString class]]) {
        return [(NSString *)value integerValue];
    }
    return fallback;
}

- (NSDictionary *)dictionaryFromObject:(id)value {
    if ([value isKindOfClass:[NSDictionary class]]) {
        return (NSDictionary *)value;
    }
    return nil;
}

- (NSString *)stringFrom:(id)value fallback:(NSString *)fallback {
    if (value == nil || [value isKindOfClass:[NSNull class]]) {
        return fallback ?: @"";
    }

    if ([value isKindOfClass:[NSString class]]) {
        NSString *stringValue = (NSString *)value;
        return stringValue.length > 0 ? stringValue : (fallback ?: @"");
    }

    NSString *stringValue = [value description];
    return stringValue.length > 0 ? stringValue : (fallback ?: @"");
}

- (NSString *)firstNonEmptyString:(NSDictionary *)json keys:(NSArray<NSString *> *)keys {
    if (json == nil || keys == nil) {
        return @"";
    }

    for (NSString *key in keys) {
        id value = json[key];
        NSString *normalized = [self stringFrom:value fallback:@""];
        if (normalized.length > 0) {
            return normalized;
        }
    }

    return @"";
}

- (void)setValueSafely:(id)value key:(NSString *)key target:(id)target {
    if (target == nil || key.length == 0 || value == nil) {
        return;
    }

    @try {
        [target setValue:value forKey:key];
    } @catch (NSException *exception) {
        [self debugLog:[NSString stringWithFormat:@"Ignored unavailable config key %@", key]];
    }
}

- (BOOL)trySetValueSafely:(id)value key:(NSString *)key target:(id)target {
    if (target == nil || key.length == 0 || value == nil) {
        return NO;
    }

    @try {
        [target setValue:value forKey:key];
        return YES;
    } @catch (NSException *exception) {
        return NO;
    }
}

// The 6.x SDK declares AMAAdRevenueInfo.adType as an NS_ENUM(NSUInteger)
// (older SDKs used a plain string), so KVC rejects NSString values for it.
// Official raw values — verified against AppMetricaAnalytics 6.2.1
// (AMAAdRevenueInfo.h + AdRevenue.pb-c.h):
//   AMAAdTypeUnknown = 0, Native = 1, Banner = 2, Rewarded = 3,
//   Interstitial = 4, Mrec = 5, Other = 6, AppOpen = 7
- (NSNumber *)adTypeRawValueFromString:(NSString *)adType {
    if (adType.length == 0) {
        return nil;
    }

    NSString *key = [adType lowercaseString];
    if ([key isEqualToString:@"native"]) {
        return @(1);
    }
    if ([key isEqualToString:@"banner"]) {
        return @(2);
    }
    if ([key isEqualToString:@"rewarded"]) {
        return @(3);
    }
    if ([key isEqualToString:@"interstitial"]) {
        return @(4);
    }
    if ([key isEqualToString:@"mrec"]) {
        return @(5);
    }
    if ([key isEqualToString:@"other"]) {
        return @(6);
    }
    if ([key isEqualToString:@"app_open"]) {
        return @(7);
    }
    return nil; // unknown ad type — leave the property unset
}

- (NSString *)jsonStringFromObject:(id)object fallback:(NSString *)fallback {
    if (object == nil || [object isKindOfClass:[NSNull class]]) {
        return fallback ?: @"{}";
    }

    if (![NSJSONSerialization isValidJSONObject:object]) {
        return fallback ?: @"{}";
    }

    NSError *error = nil;
    NSData *jsonData = [NSJSONSerialization dataWithJSONObject:object options:0 error:&error];
    if (error != nil || jsonData == nil) {
        return fallback ?: @"{}";
    }

    NSString *json = [[NSString alloc] initWithData:jsonData encoding:NSUTF8StringEncoding];
    return json ?: (fallback ?: @"{}");
}

- (NSDictionary *)revenueByInjectingDefaultSource:(NSDictionary *)revenue source:(NSString *)source {
    if (revenue == nil) {
        return @{};
    }

    NSMutableDictionary *normalizedRevenue = [NSMutableDictionary dictionaryWithDictionary:revenue];
    id payloadValue = normalizedRevenue[@"payload"];

    NSMutableDictionary *payload = [NSMutableDictionary dictionary];

    if ([payloadValue isKindOfClass:[NSDictionary class]]) {
        [payload addEntriesFromDictionary:(NSDictionary *)payloadValue];
    } else if ([payloadValue isKindOfClass:[NSString class]]) {
        NSData *payloadData = [(NSString *)payloadValue dataUsingEncoding:NSUTF8StringEncoding];
        if (payloadData != nil) {
            id parsed = [NSJSONSerialization JSONObjectWithData:payloadData options:0 error:nil];
            if ([parsed isKindOfClass:[NSDictionary class]]) {
        [payload addEntriesFromDictionary:(NSDictionary *)parsed];
            }
        }
    }

    NSString *existingSource = [self stringFrom:payload[@"source"] fallback:@""];
    if (existingSource.length == 0 && source.length > 0) {
        payload[@"source"] = source;
    }

    normalizedRevenue[@"payload"] = payload;
    return normalizedRevenue;
}

#pragma mark - Cordova Helpers

- (void)sendOK:(NSString *)callbackId {
    CDVPluginResult *result = [CDVPluginResult resultWithStatus:CDVCommandStatus_OK];
    [self.commandDelegate sendPluginResult:result callbackId:callbackId];
}

- (void)sendOK:(NSString *)message callbackId:(NSString *)callbackId {
    CDVPluginResult *result = [CDVPluginResult resultWithStatus:CDVCommandStatus_OK messageAsString:message ?: @""];
    [self.commandDelegate sendPluginResult:result callbackId:callbackId];
}

- (void)sendError:(NSString *)message callbackId:(NSString *)callbackId {
    [self debugLog:[NSString stringWithFormat:@"callback error message=%@", message ?: @"Unknown error"]];
    CDVPluginResult *result = [CDVPluginResult resultWithStatus:CDVCommandStatus_ERROR messageAsString:message ?: @"Unknown error"];
    [self.commandDelegate sendPluginResult:result callbackId:callbackId];
}

- (void)fireEventWithName:(NSString *)eventName withData:(NSDictionary *)data {
    if (eventName.length == 0) {
        return;
    }

    [self debugLog:[NSString stringWithFormat:@"event fired name=%@, data=%@", eventName, [self logStringFromObject:(data ?: @{})]]];

    NSString *jsonString = [self jsonStringFromObject:(data ?: @{}) fallback:@"{}"];
    NSString *js = [NSString stringWithFormat:@"cordova.fireWindowEvent('%@', %@);", eventName, jsonString];
    [self.commandDelegate evalJs:js];
}

@end