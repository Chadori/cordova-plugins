#import <Foundation/Foundation.h>
#import <Cordova/CDV.h>

@interface AppMetricaYandexSdk : CDVPlugin

- (void)init:(CDVInvokedUrlCommand *)command;
- (void)reportEvent:(CDVInvokedUrlCommand *)command;
- (void)reportError:(CDVInvokedUrlCommand *)command;
- (void)sendEventsBuffer:(CDVInvokedUrlCommand *)command;
- (void)setUserProfileID:(CDVInvokedUrlCommand *)command;
- (void)reportUserProfile:(CDVInvokedUrlCommand *)command;
- (void)reportEcommerce:(CDVInvokedUrlCommand *)command;
- (void)reportRevenue:(CDVInvokedUrlCommand *)command;
- (void)reportRevenueWithValidation:(CDVInvokedUrlCommand *)command;
- (void)reportAdRevenue:(CDVInvokedUrlCommand *)command;
- (void)requestDeferredDeeplink:(CDVInvokedUrlCommand *)command;
- (void)requestDeferredDeeplinkParameters:(CDVInvokedUrlCommand *)command;
- (void)setDataSendingEnabled:(CDVInvokedUrlCommand *)command;
- (void)setLocationTrackingEnabled:(CDVInvokedUrlCommand *)command;
- (void)setCustomLocation:(CDVInvokedUrlCommand *)command;
- (void)resumeSession:(CDVInvokedUrlCommand *)command;
- (void)pauseSession:(CDVInvokedUrlCommand *)command;
- (void)getStartupParams:(CDVInvokedUrlCommand *)command;
- (void)getNativeAvailabilityReport:(CDVInvokedUrlCommand *)command;

@end
