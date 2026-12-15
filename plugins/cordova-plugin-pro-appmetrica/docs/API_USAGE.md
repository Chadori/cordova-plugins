# AppMetricaYandexSdk - API Usage Guide

This document provides example usage for every method exposed by the `AppMetricaYandexSdk` Cordova plugin. Sections follow the export order of `www/AppMetricaYandexSdk.js`.

---

## init

Initializes the AppMetrica SDK with the given configuration.

### Minimal

```js
AppMetricaYandexSdk.init(
  { apiKey: "YOUR_APPMETRICA_API_KEY" },
  function () {
    console.log("AppMetrica init success");
  },
  function (error) {
    console.error("AppMetrica init failed", error);
  }
);
```

### Full

```js
AppMetricaYandexSdk.init(
  {
    apiKey: "YOUR_APPMETRICA_API_KEY",
    isLocationTracking: false,
    sessionTimeoutInSecs: 10,
    isActivityAutoTracking: true,
    isLoggingEnabled: false,
    isCrashReportingEnabled: true,
    isAdvIdentifiersTracking: true,
    appVersion: "1.0.0",
    isToHandleFirstActivationUpdate: false,
    handleFirstActivationAsUpdate: false,
    isWithDataSendingEnabled: true,
    isNativeCrashReportingEnabled: true,
    isDebug: false,
    customLocation: { latitude: 55.751244, longitude: 37.618423 }
  },
  function () {
    console.log("AppMetrica fully configured");
  },
  function (error) {
    console.error("AppMetrica configuration failed", error);
  }
);
```

| Parameter | Type | Default | Description |
|---|---|---|---|
| `apiKey` | `string` | *required* | Your AppMetrica API key |
| `isLocationTracking` | `boolean` | - | Enable location tracking |
| `sessionTimeoutInSecs` | `number` | - | Session timeout in seconds |
| `isActivityAutoTracking` | `boolean` | `true` | Auto-track user activity |
| `isLoggingEnabled` | `boolean` | - | Enable SDK internal logging |
| `isCrashReportingEnabled` | `boolean` | - | Enable crash reporting |
| `isAdvIdentifiersTracking` | `boolean` | - | Track advertising identifiers |
| `appVersion` | `string` | - | Custom app version string |
| `isToHandleFirstActivationUpdate` | `boolean` | - | Handle first activation as an update |
| `handleFirstActivationAsUpdate` | `boolean` | - | Treat first activation as an update |
| `isWithDataSendingEnabled` | `boolean` | - | Enable data sending |
| `isNativeCrashReportingEnabled` | `boolean` | - | Enable native crash reporting (Android only) |
| `isDebug` | `boolean` | `false` | Enable verbose native debug logging |
| `customLocation` | `{ latitude, longitude }` | - | Custom location at init time (iOS + Android) |

> **Android location permissions:** since `0.0.3`, this plugin no longer declares `ACCESS_COARSE_LOCATION` / `ACCESS_FINE_LOCATION`. If you set `isLocationTracking: true` (or call [setLocationTrackingEnabled](#setlocationtrackingenabled) with `true`), also install the companion `cordova-plugin-pro-appmetrica-location` plugin, which declares them. `customLocation` does not need it.

---

## reportEvent

Reports a custom event with optional JSON attributes.

```js
AppMetricaYandexSdk.reportEvent(
  "level_start",
  { level: 3, difficulty: "hard" },
  function () {
    console.log("Event sent");
  },
  function (error) {
    console.error("Failed to send event", error);
  }
);
```

| Parameter | Type | Description |
|---|---|---|
| `eventName` | `string` | Name of the custom event |
| `attributes` | `object` | JSON-serializable key/value attributes |

---

## reportError

Reports an error to AppMetrica, optionally grouped by an identifier.

```js
try {
  Number("00xffWr0ng");
  throw new Error("Error while parsing some integer number");
} catch (error) {
  AppMetricaYandexSdk.reportError(
    "Error while parsing some integer number",
    {
      groupIdentifier: "Your ID",
      error: {
        name: error.name,
        message: error.message,
        stack: error.stack
      }
    },
    function () {
      console.log("Error sent");
    },
    function (sendError) {
      console.error("Failed to send error", sendError);
    }
  );
}
```

| Parameter | Type | Description |
|---|---|---|
| `message` | `string` | Short error description |
| `options.groupIdentifier` | `string` | Groups errors under a common ID |
| `options.error` | `object` | The error object with `name`, `message`, `stack` |

---

## sendEventsBuffer

Forces all buffered events to be sent immediately.

```js
AppMetricaYandexSdk.sendEventsBuffer(
  function () {
    console.log("Events buffer sent");
  },
  function (error) {
    console.error("Failed to send events buffer", error);
  }
);
```

---

## setUserProfileID

Sets the user profile identifier.

```js
AppMetricaYandexSdk.setUserProfileID(
  "user-12345",
  function () {
    console.log("User profile ID set");
  },
  function (error) {
    console.error("Failed to set user profile ID", error);
  }
);
```

| Parameter | Type | Description |
|---|---|---|
| `profileID` | `string` | Unique user identifier |

---

## reportUserProfile

Reports user profile attributes to AppMetrica.

```js
AppMetricaYandexSdk.reportUserProfile(
  {
    name: "John Doe",
    gender: "male",
    birthDate: { age: 31 },
    notificationsEnabled: true,
    customString: { plan: "premium" },
    customNumber: { spend: 199.99 },
    customCounter: { openedApp: 1 },
    customBool: { hasPremium: true },
    customStringIfUndefined: { region: "eu-west" },
    customStringReset: ["trial_plan"],
    customNumberIfUndefined: { level: 5 },
    customNumberReset: ["spend"],
    customBoolIfUndefined: { hasPremium: true },
    customBoolReset: ["notifications_opt_in"],
    phoneHash: ["+123456789"],
    emailHash: ["john@example.com"],
    telegramLoginHash: ["john_doe"]
  },
  function () {
    console.log("User profile reported");
  },
  function (error) {
    console.error("Failed to report user profile", error);
  }
);
```

| Property | Type | Description |
|---|---|---|
| `name` | `string` | User display name |
| `gender` | `"male"` \| `"female"` \| `"other"` | User gender |
| `birthDate` | `{ age: number }` \| `{ year: number, month: number, day: number }` | Birth date or age |
| `notificationsEnabled` | `boolean` | Push notification permission status |
| `customString` | `object` | Key/value string attributes |
| `customNumber` | `object` | Key/value numeric attributes |
| `customCounter` | `object` | Key/value counter attributes (incremented) |
| `phoneHash` | `string[]` | Hashed phone numbers |
| `emailHash` | `string[]` | Hashed email addresses |
| `telegramLoginHash` | `string[]` | Hashed Telegram logins |
| `customBool` | `object` | Key/value boolean attributes (e.g. `{ has_premium: true }`) |
| `customStringIfUndefined` | `object` | Conditional key/value string attributes (set only if not already defined) |
| `customStringReset` | `string[]` | String attribute keys to reset/clear |
| `customNumberIfUndefined` | `object` | Conditional key/value numeric attributes (set only if not already defined) |
| `customNumberReset` | `string[]` | Numeric attribute keys to reset/clear |
| `customBoolIfUndefined` | `object` | Conditional key/value boolean attributes (set only if not already defined) |
| `customBoolReset` | `string[]` | Boolean attribute keys to reset/clear |

---

## reportEcommerce

Reports an ecommerce event. Supported event types: `showProductDetails`, `showProductCard`, `addCartItem`, `removeCartItem`, `beginCheckout`, `purchase`, `showScreen`.

> **Validation note:** Nested ecommerce objects must match the documented JSON shapes. If a nested field that should be an object/array is passed as an incompatible type (for example, `product: "..."` or `price.amount: "..."`), the native layer rejects the payload and triggers the error callback instead of coercing it.

### Ecommerce Object Reference

#### `ECommerceAmount` - monetary value

| Key | Type | Required | Description |
|-----|------|:--------:|-------------|
| `amount` | `number` | ✅ | Numeric value (e.g. `4.53`, `30570000`) |
| `currency` | `string` | ✅ | ISO 4217 currency code (e.g. `"USD"`) or custom unit (e.g. `"wood"`, `"gold"`) |
| `unit` | `string` | - | Alias for `currency`; used as fallback if `currency` is absent |

#### `ECommercePrice` - price with optional internal components

| Key | Type | Required | Description |
|-----|------|:--------:|-------------|
| `amount` | `ECommerceAmount` | ✅ | The main (fiat) price |
| `internalComponents` | `ECommerceAmount[]` | - | List of price components in other currencies/units |

#### `ECommerceScreen` - page or screen context

| Key | Type | Required | Description |
|-----|------|:--------:|-------------|
| `name` | `string` | - | Screen name (e.g. `"ProductCardScreen"`) |
| `categoriesPath` | `string[]` | - | Category hierarchy (e.g. `["Promos", "Hot deal"]`) |
| `searchQuery` | `string` | - | Search query that led to this screen |
| `payload` | `object` | - | Free-form key/value metadata as a flat string→string map |

#### `ECommerceReferrer` - source of the navigation

| Key | Type | Required | Description |
|-----|------|:--------:|-------------|
| `type` | `string` | - | Referrer type (e.g. `"button"`, `"banner"`) |
| `identifier` | `string` | - | Referrer identifier (e.g. `"76890"`) |
| `screen` | `ECommerceScreen` | - | The screen from which the user navigated |

#### `ECommerceProduct` - product information

| Key | Type | Required | Description |
|-----|------|:--------:|-------------|
| `id` | `string` | ✅ | Product SKU or identifier (e.g. `"779213"`) |
| `name` | `string` | - | Human-readable product name |
| `categoriesPath` | `string[]` | - | Category hierarchy (e.g. `["Groceries", "Dairy", "Yogurts"]`) |
| `payload` | `object` | - | Free-form key/value metadata |
| `actualPrice` | `ECommercePrice` | - | Actual sale price |
| `originalPrice` | `ECommercePrice` | - | Original / list price before discount |
| `promocodes` | `string[]` | - | Promo codes applied (e.g. `["BT79IYX", "UT5412EP"]`) |

#### `ECommerceCartItem` - a line item in the cart

| Key | Type | Required | Description |
|-----|------|:--------:|-------------|
| `product` | `ECommerceProduct` | ✅ | The product being added/removed |
| `price` | `ECommercePrice` | - | The revenue/price for this line item |
| `quantity` | `number` | - | Quantity (default: `1`) |
| `referrer` | `ECommerceReferrer` | - | How the user reached this item |

#### `ECommerceOrder` - a purchase order

| Key | Type | Required | Description |
|-----|------|:--------:|-------------|
| `id` | `string` | ✅ | Order identifier (e.g. `"88528768"`) |
| `items` | `ECommerceCartItem[]` | ✅ | Line items in the order |
| `payload` | `object` | - | Free-form key/value metadata (e.g. `{"black_friday":"true"}`) |

#### Event-to-object mapping

| `eventType` | `product` | `screen` | `referrer` | `price` | `quantity` | `order` |
|-------------|:---:|:---:|:---:|:---:|:---:|:---:|
| `showProductCard` | ✅ | ✅ | - | - | - | - |
| `showProductDetails` | ✅ | - | ✅ | - | - | - |
| `showScreen` | - | ✅ | - | - | - | - |
| `addCartItem` | ✅ | - | ✅ | ✅ | ✅ | - |
| `removeCartItem` | ✅ | - | ✅ | ✅ | ✅ | - |
| `beginCheckout` | - | - | - | - | - | ✅ |
| `purchase` | - | - | - | - | - | ✅ |

> **Note:** The `product.price` and `cartItem.price` fields are separate. `product.actualPrice` / `product.originalPrice` describe the product catalogue pricing, while the `price` at cart-item level is the actual revenue booked for that line item.

### Ecommerce JSON Construction Tutorial

This tutorial walks through building an ecommerce JSON payload from scratch, starting with the simplest leaf objects and composing upward.

#### Step 1 - Build an `ECommerceAmount` (leaf)

The smallest unit: a numeric value paired with a currency.

```js
// Fiat price: 4.53 USD
var fiatAmount = { amount: 4.53, currency: "USD" };

// In-game currency component: 30,570,000 wood
var woodComponent = { amount: 30570000, currency: "wood" };
```

#### Step 2 - Compose an `ECommercePrice`

A price wraps a fiat amount with optional internal components.

```js
var actualPrice = {
  amount: { amount: 4.53, currency: "USD" },
  internalComponents: [
    { amount: 30570000, currency: "wood" },
    { amount: 26.89, currency: "iron" },
    { amount: 5.1, currency: "gold" }
  ]
};

var originalPrice = {
  amount: { amount: 5.78, currency: "USD" },
  internalComponents: [
    { amount: 30590000, currency: "wood" },
    { amount: 26.92, currency: "iron" },
    { amount: 5.5, currency: "gold" }
  ]
};
```

#### Step 3 - Build an `ECommerceScreen`

A screen represents a page or view in your app.

```js
var screen = {
  name: "ProductCardScreen",
  categoriesPath: ["Promos", "Hot deal"],
  searchQuery: "danissimo maple syrup",
  payload: { full_screen: "true" }
};
```

#### Step 4 - Build an `ECommerceReferrer`

A referrer describes how the user navigated to the current context.

```js
var referrer = {
  type: "button",
  identifier: "76890",
  screen: screen       // nest the screen object built in Step 3
};
```

#### Step 5 - Build an `ECommerceProduct`

Products compose prices, categories, and promo codes.

```js
var product = {
  id: "779213",
  name: "Danissimo curd product 5.9%, 130 g",
  categoriesPath: ["Groceries", "Dairy products", "Yogurts"],
  payload: { full_screen: "true" },
  actualPrice: actualPrice,     // from Step 2
  originalPrice: originalPrice, // from Step 2
  promocodes: ["BT79IYX", "UT5412EP"]
};
```

#### Step 6 - Build an `ECommerceCartItem`

A cart item links a product with its purchase quantity and revenue.

```js
var cartItem = {
  product: product,       // from Step 5
  price: actualPrice,     // revenue booked for this line item (from Step 2)
  quantity: 1,
  referrer: referrer      // from Step 4
};
```

#### Step 7 - Build an `ECommerceOrder`

An order groups one or more cart items together.

```js
var order = {
  id: "88528768",
  items: [cartItem],      // array of cart items from Step 6
  payload: { black_friday: "true" }
};
```

#### Step 8 - Choose your `eventType` and assemble

Now pick the event type and include only the objects it requires (see the [event-to-object mapping table](#event-to-object-mapping)):

```js
// Opening a page (showScreen) - only needs screen
AppMetricaYandexSdk.reportEcommerce(
  { eventType: "showScreen", screen: screen },
  "API_KEY"
);

// Viewing a product card - needs product + screen
AppMetricaYandexSdk.reportEcommerce(
  { eventType: "showProductCard", product: product, screen: screen },
  "API_KEY"
);

// Viewing product details - needs product + referrer
AppMetricaYandexSdk.reportEcommerce(
  { eventType: "showProductDetails", product: product, referrer: referrer },
  "API_KEY"
);

// Adding to cart - needs product + price + quantity + referrer
AppMetricaYandexSdk.reportEcommerce(
  {
    eventType: "addCartItem",
    product: product,
    price: actualPrice,
    quantity: 1,
    referrer: referrer
  },
  "API_KEY"
);

// Removing from cart - same shape as addCartItem
AppMetricaYandexSdk.reportEcommerce(
  {
    eventType: "removeCartItem",
    product: product,
    price: actualPrice,
    quantity: 1,
    referrer: referrer
  },
  "API_KEY"
);

// Starting checkout - needs order
AppMetricaYandexSdk.reportEcommerce(
  { eventType: "beginCheckout", order: order },
  "API_KEY"
);

// Completing purchase - same order
AppMetricaYandexSdk.reportEcommerce(
  { eventType: "purchase", order: order },
  "API_KEY"
);
```

> **Tip:** Build your objects once and reuse them across multiple events. The same `product` can be used for `showProductCard`, `showProductDetails`, `addCartItem`, and beyond - just change the `eventType`.

### Show Product Card

```js
AppMetricaYandexSdk.reportEcommerce(
  {
    eventType: "showProductCard",
    product: {
      id: "779213",
      name: "Danissimo curd product 5.9%, 130 g",
      categoriesPath: ["Groceries", "Dairy products", "Yogurts"],
      payload: { full_screen: "true" },
      actualPrice: {
        amount: { amount: 4.53, currency: "USD" },
        internalComponents: [
          { amount: 30570000, currency: "wood" },
          { amount: 26.89, currency: "iron" },
          { amount: 5.1, currency: "gold" }
        ]
      },
      originalPrice: {
        amount: { amount: 5.78, currency: "USD" },
        internalComponents: [
          { amount: 30590000, currency: "wood" },
          { amount: 26.92, currency: "iron" },
          { amount: 5.5, currency: "gold" }
        ]
      },
      promocodes: ["BT79IYX", "UT5412EP"]
    },
    screen: {
      name: "ProductCardScreen",
      categoriesPath: ["Promos", "Hot deal"],
      searchQuery: "danissimo maple syrup",
      payload: { full_screen: "true" }
    }
  },
  "Testing API key",
  function () {
    console.log("Ecommerce showProductCard event sent");
  },
  function (error) {
    console.error("Failed to send showProductCard event", error);
  }
);
```

### Show Product Details

```js
AppMetricaYandexSdk.reportEcommerce(
  {
    eventType: "showProductDetails",
    product: {
      id: "779213",
      name: "Danissimo curd product 5.9%, 130 g",
      categoriesPath: ["Groceries", "Dairy products", "Yogurts"],
      payload: { full_screen: "true" },
      actualPrice: {
        amount: { amount: 4.53, currency: "USD" },
        internalComponents: [
          { amount: 30570000, currency: "wood" },
          { amount: 26.89, currency: "iron" },
          { amount: 5.1, currency: "gold" }
        ]
      },
      originalPrice: {
        amount: { amount: 5.78, currency: "USD" },
        internalComponents: [
          { amount: 30590000, currency: "wood" },
          { amount: 26.92, currency: "iron" },
          { amount: 5.5, currency: "gold" }
        ]
      },
      promocodes: ["BT79IYX", "UT5412EP"]
    },
    referrer: {
      type: "button",
      identifier: "76890",
      screen: {
        name: "ProductCardScreen",
        categoriesPath: ["Promos", "Hot deal"],
        searchQuery: "danissimo maple syrup",
        payload: { full_screen: "true" }
      }
    }
  },
  "Testing API key",
  function () {
    console.log("Ecommerce showProductDetails event sent");
  },
  function (error) {
    console.error("Failed to send showProductDetails event", error);
  }
);
```

### Adding or Removing an Item to/from the Cart

```js
AppMetricaYandexSdk.reportEcommerce(
  {
    eventType: "addCartItem",
    product: {
      id: "779213",
      name: "Danissimo curd product 5.9%, 130 g",
      categoriesPath: ["Groceries", "Dairy products", "Yogurts"],
      payload: { full_screen: "true" },
      actualPrice: {
        amount: { amount: 4.53, currency: "USD" },
        internalComponents: [
          { amount: 30570000, currency: "wood" },
          { amount: 26.89, currency: "iron" },
          { amount: 5.1, currency: "gold" }
        ]
      },
      originalPrice: {
        amount: { amount: 5.78, currency: "USD" },
        internalComponents: [
          { amount: 30590000, currency: "wood" },
          { amount: 26.92, currency: "iron" },
          { amount: 5.5, currency: "gold" }
        ]
      },
      promocodes: ["BT79IYX", "UT5412EP"]
    },
    price: {
      amount: { amount: 4.53, currency: "USD" },
      internalComponents: [
        { amount: 30570000, currency: "wood" },
        { amount: 26.89, currency: "iron" },
        { amount: 5.1, currency: "gold" }
      ]
    },
    quantity: 1,
    referrer: {
      type: "button",
      identifier: "76890",
      screen: {
        name: "ProductCardScreen",
        categoriesPath: ["Promos", "Hot deal"],
        searchQuery: "danissimo maple syrup",
        payload: { full_screen: "true" }
      }
    }
  },
  "Testing API key",
  function () {
    console.log("Ecommerce addCartItem event sent");
  },
  function (error) {
    console.error("Failed to send addCartItem event", error);
  }
);

// To remove the same item, change eventType to "removeCartItem":
AppMetricaYandexSdk.reportEcommerce(
  {
    eventType: "removeCartItem",
    product: { /* ... same product ... */ },
    price: { /* ... same price ... */ },
    quantity: 1,
    referrer: { /* ... same referrer ... */ }
  },
  "Testing API key",
  function () {
    console.log("Ecommerce removeCartItem event sent");
  },
  function (error) {
    console.error("Failed to send removeCartItem event", error);
  }
);
```

### Starting and Completing a Purchase

```js
AppMetricaYandexSdk.reportEcommerce(
  {
    eventType: "beginCheckout",
    order: {
      id: "88528768",
      items: [
        {
          product: {
            id: "779213",
            name: "Danissimo curd product 5.9%, 130 g",
            categoriesPath: ["Groceries", "Dairy products", "Yogurts"],
            payload: { full_screen: "true" },
            actualPrice: {
              amount: { amount: 4.53, currency: "USD" },
              internalComponents: [
                { amount: 30570000, currency: "wood" },
                { amount: 26.89, currency: "iron" },
                { amount: 5.1, currency: "gold" }
              ]
            },
            originalPrice: {
              amount: { amount: 5.78, currency: "USD" },
              internalComponents: [
                { amount: 30590000, currency: "wood" },
                { amount: 26.92, currency: "iron" },
                { amount: 5.5, currency: "gold" }
              ]
            },
            promocodes: ["BT79IYX", "UT5412EP"]
          },
          price: {
            amount: { amount: 4.53, currency: "USD" },
            internalComponents: [
              { amount: 30570000, currency: "wood" },
              { amount: 26.89, currency: "iron" },
              { amount: 5.1, currency: "gold" }
            ]
          },
          quantity: 1,
          referrer: {
            type: "button",
            identifier: "76890",
            screen: {
              name: "ProductCardScreen",
              categoriesPath: ["Promos", "Hot deal"],
              searchQuery: "danissimo maple syrup",
              payload: { full_screen: "true" }
            }
          }
        }
      ],
      payload: { black_friday: "true" }
    }
  },
  "Testing API key",
  function () {
    console.log("Ecommerce beginCheckout event sent");
  },
  function (error) {
    console.error("Failed to send beginCheckout event", error);
  }
);

// To complete the purchase, change eventType to "purchase":
AppMetricaYandexSdk.reportEcommerce(
  {
    eventType: "purchase",
    order: { /* ... same order ... */ }
  },
  "Testing API key",
  function () {
    console.log("Ecommerce purchase event sent");
  },
  function (error) {
    console.error("Failed to send purchase event", error);
  }
);
```

### Purchase (Simple)

```js
AppMetricaYandexSdk.reportEcommerce(
  {
    eventType: "purchase",
    order: {
      id: "order-123",
      items: [
        {
          product: { id: "sku-100", name: "Premium Subscription" },
          quantity: 1,
          price: { amount: { amount: 9.99, currency: "USD" } }
        }
      ]
    }
  },
  "",
  function () {
    console.log("Ecommerce event sent");
  },
  function (error) {
    console.error("Failed to send ecommerce event", error);
  }
);
```

### Show Screen

```js
AppMetricaYandexSdk.reportEcommerce(
  {
    eventType: "showScreen",
    screen: {
      name: "ProductCardScreen",
      categoriesPath: ["Promos", "Hot deal"],
      searchQuery: "danissimo maple syrup",
      payload: {
        configuration: "landscape",
        full_screen: "true"
      }
    }
  },
  "Testing API key",
  function () {
    console.log("Ecommerce showScreen event sent");
  },
  function (error) {
    console.error("Failed to send showScreen event", error);
  }
);
```

---

## reportRevenue

Reports a revenue event. Two price formats are supported, and **both now work on Android and iOS**.

### Unified format (micros)

```js
AppMetricaYandexSdk.reportRevenue(
  {
    priceMicros: 1990000,
    currency: "USD",
    productID: "subscription_monthly",
    quantity: 1
  },
  "",
  function () {
    console.log("Revenue sent");
  },
  function (error) {
    console.error("Failed to send revenue", error);
  }
);
```

| Parameter | Type | Description |
|---|---|---|
| `priceMicros` | `number` | Price in micro-units (e.g., $1.99 = 1990000) |
| `amountMicros` | `number` | Alias for `priceMicros` |
| `currency` | `string` | ISO 4217 currency code |
| `productID` | `string` | Product identifier (also accepts `productId`) |
| `quantity` | `number` | Number of items purchased (default: `1`) |
| `payload` | `object` | Optional extra metadata; `source` key auto-injected |

### Decimal format (Android & iOS)

You can also use a nested `price` object with a decimal amount instead of micros. This works on both platforms - Android converts `price.amount` to micros internally (`amount * 1,000,000`, rounded to the nearest whole micro):

```js
AppMetricaYandexSdk.reportRevenue(
  {
    price: {
      amount: 1.99,
      currency: "USD"
    },
    productID: "subscription_monthly",
    quantity: 1
  },
  "",
  function () {
    console.log("Revenue sent");
  },
  function (error) {
    console.error("Failed to send revenue", error);
  }
);
```

| Parameter | Type | Description |
|---|---|---|
| `price.amount` | `number` | Decimal price (e.g., $1.99 = `1.99`) |
| `price.currency` | `string` | ISO 4217 currency code |
| `productID` | `string` | Product identifier (also accepts `productId`) |
| `quantity` | `number` | Number of items purchased (default: `1`) |
| `payload` | `object` | Optional extra metadata; `source` key auto-injected as `"AppStore"` on iOS |

> **Note:** If both `price` and `priceMicros` are present, `price` takes precedence on both Android and iOS.

---

## reportRevenueWithValidation

Reports revenue with receipt validation payload.

### Android

```js
AppMetricaYandexSdk.reportRevenueWithValidation(
  {
    priceMicros: 1990000,
    currency: "USD",
    productID: "subscription_monthly",
    quantity: 1
  },
  {
    data: "BASE64_RECEIPT_PAYLOAD",
    signature: "RECEIPT_SIGNATURE"
  },
  "",
  function () {
    console.log("Validated revenue sent");
  },
  function (error) {
    console.error("Failed to send validated revenue", error);
  }
);
```

### iOS

```js
AppMetricaYandexSdk.reportRevenueWithValidation(
  {
    price: {
      amount: 1.99,
      currency: "USD"
    },
    productID: "subscription_monthly",
    quantity: 1,
    transactionID: "1000000987654321"
  },
  {
    data: "BASE64_RECEIPT_PAYLOAD"
  },
  "",
  function () {
    console.log("Validated revenue sent");
  },
  function (error) {
    console.error("Failed to send validated revenue", error);
  }
);
```

| Parameter | Type | Description |
|---|---|---|
| `revenue` | `object` | Same price formats as `reportRevenue` |
| `revenue.transactionID` | `string` | **Required on iOS.** Platform transaction identifier |
| `receipt.data` | `string` | Base64-encoded receipt payload |
| `receipt.signature` | `string` | Receipt signature (**required on Android**) |

> **Platform requirements:** Android needs both `receipt.data` and `receipt.signature`. iOS needs `receipt.data` and `revenue.transactionID`.

---

## reportAppLovinMaxAdRevenue / activateAppLovinMaxAdRevenueReporting

- `reportAppLovinMaxAdRevenue(adInfo, apiKey, success, error)` - reports a single AppLovin MAX ad impression manually. `adInfo` is the object the AppLovin MAX Cordova plugin produces (`{ adUnitId, creativeId, networkName, placement, revenue }`); it is mapped onto `reportAdRevenue` (AppLovin MAX revenue is USD).
- `activateAppLovinMaxAdRevenueReporting(success, error)` - activates automatic AppLovin MAX ad revenue reporting. Requires the AppLovin MAX Cordova plugin to be loaded (`window.applovin` / `window.AppLovinMAX`).

```js
AppMetricaYandexSdk.activateAppLovinMaxAdRevenueReporting(
  function (message) { console.log(message); },
  function (error) { console.error("Activation failed", error); }
);
```

`activateAppLovinMaxAdRevenueReporting` is a pure-JS hook (no native args): it subscribes to the AppLovin MAX bridge's revenue-bearing window events and forwards every impression to `reportAdRevenue` on the main API key:

| Event | Meaning |
|---|---|
| `OnInterstitialDisplayedEvent`, `OnRewardedAdDisplayedEvent` | The AppLovin MAX Cordova v2.1.0 bridge's impression events - MAX pays revenue for those formats at display time. |
| `OnAdRevenuePaidEvent`, `On<Format>AdRevenuePaidEvent` | Pre-attached for bridge versions that expose `MaxAdRevenueListener` (banner/MREC auto-refresh impressions are only visible through these). |

> The AppLovin MAX Cordova v2.1.0 bridge has no `MaxAdRevenueListener`, so banner/MREC impressions (including auto-refresh) cannot be captured with that bridge version - interstitial and rewarded ads are fully covered. Upgrade the bridge or emit `On<Format>AdRevenuePaidEvent` yourself to cover banners/MREC.

Mapping per impression (`adInfo` → `reportAdRevenue`):

| AppMetrica field | Source |
|---|---|
| `amount` | `adInfo.revenue` (must be a finite number > 0, otherwise the event is ignored) |
| `currency` | always `"USD"` |
| `adNetwork` | `adInfo.networkName` |
| `adUnitId` | `adInfo.adUnitId` |
| `adPlacementName` | `adInfo.placement` |
| `adType` | derived from the event: `BANNER` / `MREC` / `INTERSTITIAL` / `REWARDED` / `APP_OPEN` / `NATIVE` (omitted when unknown). Android maps it to the native `AdType` enum; iOS maps it to the official `AMAAdType` raw values, so the ad type is preserved on both platforms. |
| `payload.creativeId` | `adInfo.creativeId` |

Deduplication: the same impression surfacing through more than one subscribed event is reported once (15 s window). Calling the activation while it is already active is a no-op and reports success. The hook may be activated before or after the AppLovin MAX SDK is initialized - it only attaches window listeners.

---

## activatePaymentRevenueReporting

`activatePaymentRevenueReporting(success, error)` - activates automatic IAP revenue reporting via `cordova-plugin-purchase` v13+.

It is a pure-JS hook (no native args): it attaches to `CdvPurchase.store.when().finished(transaction)` and, for every finished product, reports to AppMetrica using the same field mapping documented under [reportRevenueWithValidation](#reportrevenuewithvalidation):

| Platform | Receipt validation | Fallback |
|---|---|---|
| Android | `receipt.data = transaction.nativePurchase.receipt`, `receipt.signature = transaction.nativePurchase.signature` (price from `product.pricing`) | plain `reportRevenue` if `receipt` or `signature` is missing |
| iOS | `receipt.data = (await store.getAdapter('ios-appstore').refreshReceipt()).appStoreReceipt`, `revenue.transactionID = transaction.transactionId` (price from `product.pricing.priceMicros`/`currency` - Apple transactions carry no `amountMicros` in purchase-plugin v13) | plain `reportRevenue` if the app-store receipt is empty (e.g. StoreKit 2 mode) |

Calling it while it is already active is a no-op and reports success.

Anti-duplicate gating: only transactions approved in the current session are reported (restored purchases re-fire `finished` - and on iOS even `approved` - but are not re-counted as new revenue), approved transactions older than 7 days at finish time are treated as restored and skipped, and each transaction is reported at most once. Transactions already approved before activation are seeded from `store.localTransactions`, so activating late is safe.

Price fallback: if a product has no `priceMicros`/`currency` and its localized `pricing.price` string (e.g. `"$2.99"`) cannot be parsed to a number, the product is skipped with a console warning instead of being reported with a corrupt price.

---

## reportAdRevenue

Reports ad revenue from a specific ad network.

```js
AppMetricaYandexSdk.reportAdRevenue(
  {
    amount: 0.0123,
    currency: "USD",
    adNetwork: "admob",
    adUnitId: "banner_home"
  },
  "",
  function () {
    console.log("Ad revenue sent");
  },
  function (error) {
    console.error("Failed to send ad revenue", error);
  }
);
```

| Parameter | Type | Description |
|---|---|---|
| `amount` | `number` | Revenue amount |
| `currency` | `string` | ISO 4217 currency code |
| `adNetwork` | `string` | Ad network name (e.g., `"admob"`, `"applovin"`) |
| `adUnitId` | `string` | Ad unit identifier |
| `adType` | `string` | Optional ad type: `NATIVE` / `BANNER` / `REWARDED` / `INTERSTITIAL` / `MREC` / `APP_OPEN` / `OTHER` (case-insensitive). Android maps it to the native `AdType` enum and rejects unknown values with an error callback; iOS maps it to the official `AMAAdType` raw values and simply ignores unknown values. `APP_OPEN` is supported on both platforms with AppMetrica iOS SDK 6.2.1+ (verified: `AMAAdTypeAppOpen = 7`). |

---

## requestDeferredDeeplink

Requests the deferred deeplink for attribution.

> **iOS SDK 6.x note:** AppMetrica iOS SDK 6.2.x exposes no public deferred-deeplink request API (verified against the 6.2.1 headers). On iOS the call succeeds but fires `onAppMetricaDeferredDeeplinkError` with "requestDeferredDeeplink is not available in this AppMetrica iOS SDK version." On older iOS SDKs (5.x) the plugin uses `requestDeferredDeeplinkWithCompletionHandler:`; on Android the native deferred-deeplink activity resolves it.

```js
AppMetricaYandexSdk.requestDeferredDeeplink(
  function () {
    console.log("Deferred deeplink request started");
  },
  function (error) {
    console.error("Failed to request deferred deeplink", error);
  }
);
```

---

## requestDeferredDeeplinkParameters

Requests deferred deeplink parameters.

> **iOS SDK 6.x note:** same availability caveat as `requestDeferredDeeplink` - iOS SDK 6.2.x has no public parameters API, so the plugin fires `onAppMetricaDeferredDeeplinkParametersError`. SDK 5.x is served via `requestDeferredDeeplinkParametersWithCompletionHandler:`.

---

## setDataSendingEnabled

Enables or disables data sending to AppMetrica.

```js
AppMetricaYandexSdk.setDataSendingEnabled(
  false,
  function () {
    console.log("Data sending updated");
  },
  function (error) {
    console.error("Failed to update data sending", error);
  }
);
```

| Parameter | Type | Description |
|---|---|---|
| `enabled` | `boolean` | `true` to allow, `false` to block data sending |

---

## setLocationTrackingEnabled

Enables or disables location tracking at runtime (after init).

```js
AppMetricaYandexSdk.setLocationTrackingEnabled(
  false,
  function () { console.log("Location tracking disabled"); },
  function (error) { console.error("Failed", error); }
);
```

| Parameter | Type | Description |
|---|---|---|
| `isEnabled` | `boolean` | `true` to enable, `false` to disable |

> **Android:** enabling location tracking requires the companion `cordova-plugin-pro-appmetrica-location` plugin, which declares the `ACCESS_COARSE_LOCATION` / `ACCESS_FINE_LOCATION` permissions.

---

## setCustomLocation

Sets a custom device location, overriding automatic detection. Pass `isReset = true` to clear it and return to auto-detection.

```js
// Set custom location
AppMetricaYandexSdk.setCustomLocation(
  55.75, 37.62, false,
  function () { console.log("Custom location set"); },
  function (error) { console.error("Failed", error); }
);

// Reset to auto-detection
AppMetricaYandexSdk.setCustomLocation(
  null, null, true,
  function () { console.log("Location reset to auto"); },
  function (error) { console.error("Failed", error); }
);
```

| Parameter | Type | Description |
|---|---|---|
| `latitude` | `number` | Latitude; ignored when `isReset` is `true` |
| `longitude` | `number` | Longitude; ignored when `isReset` is `true` |
| `isReset` | `boolean` | `true` to reset to auto-detection (default `false`) |

---

## resumeSession / pauseSession

Manually controls session tracking for the main API key. Only needed if `isActivityAutoTracking` is disabled at init.

```js
// In onResume
AppMetricaYandexSdk.resumeSession();

// In onPause
AppMetricaYandexSdk.pauseSession();
```

---

## getStartupParams

Retrieves startup parameters such as device identifiers.

```js
AppMetricaYandexSdk.getStartupParams(
  ["appmetrica_uuid", "appmetrica_device_id", "appmetrica_device_id_hash"],
  function (result) {
    console.log("Startup params", result);
  },
  function (error) {
    console.error("Failed to get startup params", error);
  }
);
```

| Parameter | Type | Description |
|---|---|---|
| `keys` | `string[]` | Array of parameter keys to request |

Available keys:
- `"appmetrica_uuid"`
- `"appmetrica_device_id"`
- `"appmetrica_device_id_hash"`

---

## getNativeAvailabilityReport

Returns a diagnostics report of which AppMetrica SDK features are available on the current platform.

```js
AppMetricaYandexSdk.getNativeAvailabilityReport(
  function (report) {
    console.log("Native availability:", report);
    // Example output:
    // {
    //   platform: "android" | "ios",
    //   appMetricaClassAvailable: true,
    //   reportEvent: true,
    //   reportError: true,
    //   reportUserProfile: true,
    //   reportECommerce: true,
    //   reportRevenue: true,
    //   reportAdRevenue: true,
    //   sendEventsBuffer: true,
    //   setDataSendingEnabled: true,
    //   requestDeferredDeeplink: true,
    //   requestDeferredDeeplinkParameters: true,
    //   reporterResolver: true,
    //   revenueInfoClass: true,
    //   adRevenueInfoClass: true,
    //   userProfileClass: true,
    //   userProfileUpdateClass: true,
    //   ecommerceEventClass: true,
    //   crashesClass: true,
    //   errorClass: true,
    //   requestStartupIdentifiers: true
    // }
  },
  function (error) {
    console.error("Failed to get availability report", error);
  }
);
```
