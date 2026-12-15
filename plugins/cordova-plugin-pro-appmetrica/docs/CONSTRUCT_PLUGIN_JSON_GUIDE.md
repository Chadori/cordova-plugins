# Construct Plugin JSON Guide

JSON construction reference for every action in the **Mobile AppMetrica** Construct 3 plugin. Paste these JSON strings into the C3 event sheet action parameters via variables or the JSON object.

---

## Initialization

### Action: **Initialize**

> **Parameter:** API Key - your AppMetrica API key string.

Before calling Initialize, configure options using the **Configuration** category actions:

| Action | Parameter | Description |
|--------|-----------|-------------|
| **Set isLocationTracking** | Boolean | Enable location tracking (on Android, requires the **Mobile AppMetrica (Location)** plugin) |
| **Set sessionTimeoutInSecs** | Number | Session timeout in seconds |
| **Set isActivityAutoTracking** | Boolean | Auto-track user activity (on by default) |
| **Set isLoggingEnabled** | Boolean | Enable SDK internal logging |
| **Set isCrashReportingEnabled** | Boolean | Enable crash reporting |
| **Set isAdvIdentifiersTracking** | Boolean | Track advertising identifiers |
| **Set appVersion** | String | Custom app version string |
| **Set isToHandleFirstActivationUpdate** | Boolean | Handle first activation as update |
| **Set handleFirstActivationAsUpdate** | Boolean | Treat first activation as update |
| **Set isWithDataSendingEnabled** | Boolean | Enable data sending at startup |
| **Set isNativeCrashReportingEnabled** | Boolean | Native crash reporting (Android only) |
| **Set custom location** | Latitude (Number), Longitude (Number) | Override device location at init time; omit to use auto-detection |

> **Debug logging** is not an action - it is configured via the plugin's **Debug** property (see the Plugin Properties section of [CONSTRUCT_PLUGIN_GUIDE.md](./CONSTRUCT_PLUGIN_GUIDE.md#plugin-properties)).

```js
// C3 Event Sheet equivalent:
//   Action: Set isCrashReportingEnabled → true
//   Action: Set isLoggingEnabled → false
//   Action: Initialize → "YOUR_APPMETRICA_API_KEY"
```

---

## Report Event

### Action: **Report event**

> **Parameter 1:** Event Name - a string like `"level_start"`.
> **Parameter 2:** Event Values JSON - optional JSON string with attributes.

#### JSON Reference

| Key | Type | Required | Description |
|-----|------|:--------:|-------------|
| *(root)* | `object` | - | Flat key/value pairs. Values can be strings, numbers, or booleans |

#### Examples

Paste into **Event Values JSON**:

```json
{"level": 3, "difficulty": "hard", "isRetry": false}
```

Or leave empty for attribute-free events:

```
(empty - just fill Event Name)
```

---

## Report Error

### Action: **Report error**

> **Parameter 1:** Message - short error description.
> **Parameter 2:** Error Values JSON - optional JSON payload.

#### JSON Reference

| Key | Type | Required | Description |
|-----|------|:--------:|-------------|
| `groupIdentifier` | `string` | - | Groups errors under a common ID for dashboard filtering |
| `error` | `object` | - | Error detail object |
| `error.name` | `string` | - | Error type (e.g. `"TypeError"`) |
| `error.message` | `string` | - | Error description |
| `error.stack` | `string` | - | Stack trace |

#### Examples

Paste into **Error Values JSON**:

```json
{"groupIdentifier": "api_parse_error", "error": {"name": "SyntaxError", "message": "Unexpected token", "stack": "at parse..."}}
```

Minimal - group-only:

```json
{"groupIdentifier": "session_timeout"}
```

---

## Send Events Buffer

### Action: **Send events buffer**

No parameters. Forces buffered events to be sent immediately.

---

## Set User Profile ID

### Action: **Set user profile ID**

> **Parameter:** User Profile ID - a unique user identifier string.

```
"user-12345"
```

---

## User Profile

The plugin has two approaches: **builder actions** (set fields one at a time then report) and **JSON direct** (paste a complete JSON payload).

### Builder Actions (step-by-step)

Use these in order, then finish with **Report user profile**:

| Action | Parameter | Notes |
|--------|-----------|-------|
| **Reset user profile data** | - | Clear previous builder state |
| **Set user profile name** | String | Display name |
| **Set user profile gender** | `"male"`, `"female"`, or `"other"` | - |
| **Set user profile birth date age** | Number | Age in years |
| **Set user profile notifications enabled** | Boolean | Push permission status |
| **Set user profile custom string** | Key (String), Value (String) | Repeat for each key |
| **Set user profile custom number** | Key (String), Value (Number) | Repeat for each key |
| **Set user profile custom counter** | Key (String), Delta (Number) | Values are **incremented**, not replaced |
| **Set user profile custom bool** | Key (String), Value (Boolean) | Repeat for each key |
| **Set user profile custom string if undefined** | Key (String), Value (String) | Repeat for each key |
| **Set user profile custom number if undefined** | Key (String), Value (Number) | Repeat for each key |
| **Set user profile custom bool if undefined** | Key (String), Value (Boolean) | Repeat for each key |
| **Reset user profile custom string** | String | Reset/clear a string attribute |
| **Reset user profile custom number** | String | Reset/clear a numeric attribute |
| **Reset user profile custom bool** | String | Reset/clear a boolean attribute |
| **Add user profile phone hash** | String | Repeat for each hash |
| **Add user profile email hash** | String | Repeat for each hash |
| **Add user profile Telegram login hash** | String | Repeat for each hash |
| **Report user profile** | - | Sends the accumulated builder payload |

```js
// C3 Event Sheet:
//   Action: Reset user profile data
//   Action: Set user profile name → "John Doe"
//   Action: Set user profile gender → "male"
//   Action: Set user profile birth date age → 31
//   Action: Set user profile custom string → "plan", "premium"
//   Action: Set user profile custom counter → "openedApp", 1
//   Action: Set user profile custom number if undefined → "level", 5
//   Action: Reset user profile custom number → "spend"
//   Action: Report user profile
```

### Direct JSON Action

#### Action: **Report user profile in JSON**

> **Parameter:** User Profile JSON - complete profile payload.

#### JSON Reference

| Key | Type | Required | Description |
|-----|------|:--------:|-------------|
| `name` | `string` | - | Display name |
| `gender` | `"male"` \| `"female"` \| `"other"` | - | User gender |
| `birthDate` | `object` | - | `{"age": 31}` or `{"year": 1993, "month": 5, "day": 15}` |
| `birthDateAge` | `number` | - | Shorthand for `birthDate.age` |
| `notificationsEnabled` | `boolean` | - | Push permission status |
| `customString` | `object` | - | Key/value string attributes |
| `customNumber` | `object` | - | Key/value numeric attributes |
| `customCounter` | `object` | - | Key/value counter deltas (incremented each report) |
| `phoneHash` | `string[]` | - | Hashed phone numbers |
| `emailHash` | `string[]` | - | Hashed email addresses |
| `telegramLoginHash` | `string[]` | - | Hashed Telegram logins |
| `customBool` | `object` | - | Key/value boolean attributes (e.g. `{"has_premium": true}`) |
| `customStringIfUndefined` | `object` | - | Conditional key/value string attributes (set only if not already defined) |
| `customStringReset` | `string[]` | - | String attribute keys to reset/clear |
| `customNumberIfUndefined` | `object` | - | Conditional key/value numeric attributes (set only if not already defined) |
| `customNumberReset` | `string[]` | - | Numeric attribute keys to reset/clear |
| `customBoolIfUndefined` | `object` | - | Conditional key/value boolean attributes (set only if not already defined) |
| `customBoolReset` | `string[]` | - | Boolean attribute keys to reset/clear |

#### Examples

Paste into **User Profile JSON**:

Full profile:

```json
{
  "name": "John Doe",
  "gender": "male",
  "birthDate": {"age": 31},
  "notificationsEnabled": true,
  "customString": {"plan": "premium", "region": "eu-west"},
  "customNumber": {"spend": 199.99, "level": 42},
  "customCounter": {"openedApp": 1, "battlesWon": 3},
  "customNumberIfUndefined": {"level": 5},
  "customBoolIfUndefined": {"hasPremium": true},
  "customNumberReset": ["spend"],
  "customBoolReset": ["notifications_opt_in"],
  "phoneHash": ["+123456789"],
  "emailHash": ["john@example.com"],
  "telegramLoginHash": ["john_doe"]
}
```

Minimal - single counter increment:

```json
{"customCounter": {"itemCrafted": 1}}
```

---

## Ecommerce

### Action: **Report ecommerce in JSON**

> **Parameter 1:** Ecommerce Data JSON - the complete ecommerce event payload.
> **Parameter 2:** API Key - optional reporter API key (leave empty for main reporter).

> **Validation note:** Nested ecommerce fields must match the types in this section (object, array, string, number). If an incompatible nested type is provided, the payload is rejected by native validation and the error callback path is used.

#### Event Types

| `eventType` | Description |
|-------------|-------------|
| `showScreen` | User opened a page / screen |
| `showProductCard` | User viewed a product card |
| `showProductDetails` | User viewed a product details page |
| `addCartItem` | User added an item to the cart |
| `removeCartItem` | User removed an item from the cart |
| `beginCheckout` | User started the checkout process |
| `purchase` | User completed a purchase |

---

### Ecommerce Object Reference

#### `ECommerceAmount` - monetary value

| Key | Type | Required | Description |
|-----|------|:--------:|-------------|
| `amount` | `number` | ✅ | Numeric value (e.g. `4.53`, `30570000`) |
| `currency` | `string` | ✅ | ISO 4217 code (e.g. `"USD"`) or custom unit (e.g. `"wood"`) |
| `unit` | `string` | - | Alias for `currency`; fallback if `currency` is absent |

#### `ECommercePrice` - price with internal components

| Key | Type | Required | Description |
|-----|------|:--------:|-------------|
| `amount` | `ECommerceAmount` | ✅ | The main (fiat) price |
| `internalComponents` | `ECommerceAmount[]` | - | Price components in other currencies/units |

#### `ECommerceScreen` - page or screen context

| Key | Type | Required | Description |
|-----|------|:--------:|-------------|
| `name` | `string` | - | Screen name (e.g. `"ProductCardScreen"`) |
| `categoriesPath` | `string[]` | - | Category hierarchy |
| `searchQuery` | `string` | - | Search query that led to this screen |
| `payload` | `object` | - | Flat key/value metadata |

#### `ECommerceReferrer` - navigation source

| Key | Type | Required | Description |
|-----|------|:--------:|-------------|
| `type` | `string` | - | Referrer type (e.g. `"button"`, `"banner"`) |
| `identifier` | `string` | - | Referrer identifier (e.g. `"76890"`) |
| `screen` | `ECommerceScreen` | - | The screen the user navigated from |

#### `ECommerceProduct` - product information

| Key | Type | Required | Description |
|-----|------|:--------:|-------------|
| `id` | `string` | ✅ | Product SKU/identifier (e.g. `"779213"`) |
| `name` | `string` | - | Human-readable product name |
| `categoriesPath` | `string[]` | - | Category hierarchy |
| `payload` | `object` | - | Flat key/value metadata |
| `actualPrice` | `ECommercePrice` | - | Actual sale price |
| `originalPrice` | `ECommercePrice` | - | Original/list price before discount |
| `promocodes` | `string[]` | - | Promo codes applied |

#### `ECommerceCartItem` - line item

| Key | Type | Required | Description |
|-----|------|:--------:|-------------|
| `product` | `ECommerceProduct` | ✅ | The product in this line |
| `price` | `ECommercePrice` | - | Revenue for this line item |
| `quantity` | `number` | - | Quantity (default: `1`) |
| `referrer` | `ECommerceReferrer` | - | How the user reached this item |

#### `ECommerceOrder` - purchase order

| Key | Type | Required | Description |
|-----|------|:--------:|-------------|
| `id` | `string` | ✅ | Order identifier (e.g. `"88528768"`) |
| `items` | `ECommerceCartItem[]` | ✅ | Line items in the order |
| `payload` | `object` | - | Flat key/value metadata |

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

---

### Ecommerce JSON Construction Guide

Build from leaf objects upward, then paste the final event JSON into the action.

#### Step 1 - Build amounts (leaf)

```json
{"amount": 4.53, "currency": "USD"}
{"amount": 30570000, "currency": "wood"}
```

#### Step 2 - Compose prices

```json
{
  "amount": {"amount": 4.53, "currency": "USD"},
  "internalComponents": [
    {"amount": 30570000, "currency": "wood"},
    {"amount": 26.89, "currency": "iron"},
    {"amount": 5.1, "currency": "gold"}
  ]
}
```

#### Step 3 - Build screen

```json
{
  "name": "ProductCardScreen",
  "categoriesPath": ["Promos", "Hot deal"],
  "searchQuery": "danissimo maple syrup",
  "payload": {"full_screen": "true"}
}
```

#### Step 4 - Build referrer

```json
{
  "type": "button",
  "identifier": "76890",
  "screen": { ... screen from Step 3 ... }
}
```

#### Step 5 - Build product

```json
{
  "id": "779213",
  "name": "Danissimo curd product 5.9%, 130 g",
  "categoriesPath": ["Groceries", "Dairy products", "Yogurts"],
  "payload": {"full_screen": "true"},
  "actualPrice": { ... price from Step 2 ... },
  "originalPrice": {
    "amount": {"amount": 5.78, "currency": "USD"},
    "internalComponents": [
      {"amount": 30590000, "currency": "wood"},
      {"amount": 26.92, "currency": "iron"},
      {"amount": 5.5, "currency": "gold"}
    ]
  },
  "promocodes": ["BT79IYX", "UT5412EP"]
}
```

#### Step 6 - Build cart item

```json
{
  "product": { ... product from Step 5 ... },
  "price": { ... price from Step 2 ... },
  "quantity": 1,
  "referrer": { ... referrer from Step 4 ... }
}
```

#### Step 7 - Build order

```json
{
  "id": "88528768",
  "items": [{ ... cart item from Step 6 ... }],
  "payload": {"black_friday": "true"}
}
```

#### Step 8 - Assemble final event JSONs

Paste these into the **Ecommerce Data JSON** parameter:

**Opening a page (showScreen):**

```json
{
  "eventType": "showScreen",
  "screen": {
    "name": "ProductCardScreen",
    "categoriesPath": ["Promos", "Hot deal"],
    "searchQuery": "danissimo maple syrup",
    "payload": {
      "configuration": "landscape",
      "full_screen": "true"
    }
  }
}
```

**Viewing a product card (showProductCard):**

```json
{
  "eventType": "showProductCard",
  "product": {
    "id": "779213",
    "name": "Danissimo curd product 5.9%, 130 g",
    "categoriesPath": ["Groceries", "Dairy products", "Yogurts"],
    "payload": {"full_screen": "true"},
    "actualPrice": {
      "amount": {"amount": 4.53, "currency": "USD"},
      "internalComponents": [
        {"amount": 30570000, "currency": "wood"},
        {"amount": 26.89, "currency": "iron"},
        {"amount": 5.1, "currency": "gold"}
      ]
    },
    "originalPrice": {
      "amount": {"amount": 5.78, "currency": "USD"},
      "internalComponents": [
        {"amount": 30590000, "currency": "wood"},
        {"amount": 26.92, "currency": "iron"},
        {"amount": 5.5, "currency": "gold"}
      ]
    },
    "promocodes": ["BT79IYX", "UT5412EP"]
  },
  "screen": {
    "name": "ProductCardScreen",
    "categoriesPath": ["Promos", "Hot deal"],
    "searchQuery": "danissimo maple syrup",
    "payload": {"full_screen": "true"}
  }
}
```

**Viewing product details (showProductDetails):**

```json
{
  "eventType": "showProductDetails",
  "product": {
    "id": "779213",
    "name": "Danissimo curd product 5.9%, 130 g",
    "categoriesPath": ["Groceries", "Dairy products", "Yogurts"],
    "payload": {"full_screen": "true"},
    "actualPrice": {
      "amount": {"amount": 4.53, "currency": "USD"},
      "internalComponents": [
        {"amount": 30570000, "currency": "wood"},
        {"amount": 26.89, "currency": "iron"},
        {"amount": 5.1, "currency": "gold"}
      ]
    },
    "originalPrice": {
      "amount": {"amount": 5.78, "currency": "USD"},
      "internalComponents": [
        {"amount": 30590000, "currency": "wood"},
        {"amount": 26.92, "currency": "iron"},
        {"amount": 5.5, "currency": "gold"}
      ]
    },
    "promocodes": ["BT79IYX", "UT5412EP"]
  },
  "referrer": {
    "type": "button",
    "identifier": "76890",
    "screen": {
      "name": "ProductCardScreen",
      "categoriesPath": ["Promos", "Hot deal"],
      "searchQuery": "danissimo maple syrup",
      "payload": {"full_screen": "true"}
    }
  }
}
```

**Adding to cart (addCartItem):**

```json
{
  "eventType": "addCartItem",
  "product": {
    "id": "779213",
    "name": "Danissimo curd product 5.9%, 130 g",
    "categoriesPath": ["Groceries", "Dairy products", "Yogurts"],
    "payload": {"full_screen": "true"},
    "actualPrice": {
      "amount": {"amount": 4.53, "currency": "USD"},
      "internalComponents": [
        {"amount": 30570000, "currency": "wood"},
        {"amount": 26.89, "currency": "iron"},
        {"amount": 5.1, "currency": "gold"}
      ]
    },
    "originalPrice": {
      "amount": {"amount": 5.78, "currency": "USD"},
      "internalComponents": [
        {"amount": 30590000, "currency": "wood"},
        {"amount": 26.92, "currency": "iron"},
        {"amount": 5.5, "currency": "gold"}
      ]
    },
    "promocodes": ["BT79IYX", "UT5412EP"]
  },
  "price": {
    "amount": {"amount": 4.53, "currency": "USD"},
    "internalComponents": [
      {"amount": 30570000, "currency": "wood"},
      {"amount": 26.89, "currency": "iron"},
      {"amount": 5.1, "currency": "gold"}
    ]
  },
  "quantity": 1,
  "referrer": {
    "type": "button",
    "identifier": "76890",
    "screen": {
      "name": "ProductCardScreen",
      "categoriesPath": ["Promos", "Hot deal"],
      "searchQuery": "danissimo maple syrup",
      "payload": {"full_screen": "true"}
    }
  }
}
```

**Removing from cart (removeCartItem):**

```json
{
  "eventType": "removeCartItem",
  "product": {
    "id": "779213",
    "name": "Danissimo curd product 5.9%, 130 g",
    "categoriesPath": ["Groceries", "Dairy products", "Yogurts"],
    "payload": {"full_screen": "true"},
    "actualPrice": {
      "amount": {"amount": 4.53, "currency": "USD"},
      "internalComponents": [
        {"amount": 30570000, "currency": "wood"},
        {"amount": 26.89, "currency": "iron"},
        {"amount": 5.1, "currency": "gold"}
      ]
    },
    "originalPrice": {
      "amount": {"amount": 5.78, "currency": "USD"},
      "internalComponents": [
        {"amount": 30590000, "currency": "wood"},
        {"amount": 26.92, "currency": "iron"},
        {"amount": 5.5, "currency": "gold"}
      ]
    },
    "promocodes": ["BT79IYX", "UT5412EP"]
  },
  "price": {
    "amount": {"amount": 4.53, "currency": "USD"},
    "internalComponents": [
      {"amount": 30570000, "currency": "wood"},
      {"amount": 26.89, "currency": "iron"},
      {"amount": 5.1, "currency": "gold"}
    ]
  },
  "quantity": 1,
  "referrer": {
    "type": "button",
    "identifier": "76890",
    "screen": {
      "name": "ProductCardScreen",
      "categoriesPath": ["Promos", "Hot deal"],
      "searchQuery": "danissimo maple syrup",
      "payload": {"full_screen": "true"}
    }
  }
}
```

**Starting checkout (beginCheckout):**

```json
{
  "eventType": "beginCheckout",
  "order": {
    "id": "88528768",
    "items": [
      {
        "product": {
          "id": "779213",
          "name": "Danissimo curd product 5.9%, 130 g",
          "categoriesPath": ["Groceries", "Dairy products", "Yogurts"],
          "payload": {"full_screen": "true"},
          "actualPrice": {
            "amount": {"amount": 4.53, "currency": "USD"},
            "internalComponents": [
              {"amount": 30570000, "currency": "wood"},
              {"amount": 26.89, "currency": "iron"},
              {"amount": 5.1, "currency": "gold"}
            ]
          },
          "originalPrice": {
            "amount": {"amount": 5.78, "currency": "USD"},
            "internalComponents": [
              {"amount": 30590000, "currency": "wood"},
              {"amount": 26.92, "currency": "iron"},
              {"amount": 5.5, "currency": "gold"}
            ]
          },
          "promocodes": ["BT79IYX", "UT5412EP"]
        },
        "price": {
          "amount": {"amount": 4.53, "currency": "USD"},
          "internalComponents": [
            {"amount": 30570000, "currency": "wood"},
            {"amount": 26.89, "currency": "iron"},
            {"amount": 5.1, "currency": "gold"}
          ]
        },
        "quantity": 1,
        "referrer": {
          "type": "button",
          "identifier": "76890",
          "screen": {
            "name": "ProductCardScreen",
            "categoriesPath": ["Promos", "Hot deal"],
            "searchQuery": "danissimo maple syrup",
            "payload": {"full_screen": "true"}
          }
        }
      }
    ],
    "payload": {"black_friday": "true"}
  }
}
```

**Completing purchase (purchase):**

```json
{
  "eventType": "purchase",
  "order": {
    "id": "88528768",
    "items": [
      {
        "product": {
          "id": "779213",
          "name": "Danissimo curd product 5.9%, 130 g",
          "categoriesPath": ["Groceries", "Dairy products", "Yogurts"],
          "payload": {"full_screen": "true"},
          "actualPrice": {
            "amount": {"amount": 4.53, "currency": "USD"},
            "internalComponents": [
              {"amount": 30570000, "currency": "wood"},
              {"amount": 26.89, "currency": "iron"},
              {"amount": 5.1, "currency": "gold"}
            ]
          },
          "originalPrice": {
            "amount": {"amount": 5.78, "currency": "USD"},
            "internalComponents": [
              {"amount": 30590000, "currency": "wood"},
              {"amount": 26.92, "currency": "iron"},
              {"amount": 5.5, "currency": "gold"}
            ]
          },
          "promocodes": ["BT79IYX", "UT5412EP"]
        },
        "price": {
          "amount": {"amount": 4.53, "currency": "USD"},
          "internalComponents": [
            {"amount": 30570000, "currency": "wood"},
            {"amount": 26.89, "currency": "iron"},
            {"amount": 5.1, "currency": "gold"}
          ]
        },
        "quantity": 1,
        "referrer": {
          "type": "button",
          "identifier": "76890",
          "screen": {
            "name": "ProductCardScreen",
            "categoriesPath": ["Promos", "Hot deal"],
            "searchQuery": "danissimo maple syrup",
            "payload": {"full_screen": "true"}
          }
        }
      }
    ],
    "payload": {"black_friday": "true"}
  }
}
```

**Completing purchase - simple (purchase):**

Minimal example when you don't need the full product detail:

```json
{
  "eventType": "purchase",
  "order": {
    "id": "order-123",
    "items": [
      {
        "product": {
          "id": "sku-100",
          "name": "Premium Subscription"
        },
        "quantity": 1,
        "price": {
          "amount": {"amount": 9.99, "currency": "USD"}
        }
      }
    ]
  }
}
```

> **Tip:** Use `removeCartItem` with the same shape as `addCartItem` - just change `eventType`. Likewise, `beginCheckout` and `purchase` share the same order structure - just swap the `eventType`.

---

## Revenue

### Action: **Report revenue in JSON**

> **Parameter 1:** Revenue JSON - the revenue payload.
> **Parameter 2:** API Key - optional reporter key.

#### JSON Reference

| Key | Type | Required | Description |
|-----|------|:--------:|-------------|
| `priceMicros` | `number` | ✅¹ | Price in micro-units ($1.99 = `1990000`) |
| `amountMicros` | `number` | - | Alias for `priceMicros` |
| `price` | `object` | ✅¹ | Decimal alternative (works on **Android & iOS**). `{ "amount": 1.99, "currency": "USD" }` |
| `price.amount` | `number` | ✅¹ | Decimal price (e.g. `1.99`) |
| `price.currency` | `string` | ✅¹ | ISO 4217 code (e.g. `"USD"`) |
| `currency` | `string` | ✅¹ | ISO 4217 code (required with `priceMicros`) |
| `productID` | `string` | - | Product identifier |
| `productId` | `string` | - | Alias for `productID` |
| `quantity` | `number` | - | Items purchased (default: `1`) |
| `payload` | `object` | - | Extra metadata; `source` key auto-injected |
| `transactionID` | `string` | - | **Required on iOS for validation.** Platform transaction ID |

> ¹ Use **either** `priceMicros` + `currency` **or** `price.amount` + `price.currency` (decimal). Do not mix. `price` takes precedence over `priceMicros` on both platforms. Android converts `price.amount` to micros internally (`amount × 1,000,000`, rounded to the nearest whole micro).

#### Price Micros Quick Reference

| Price | `priceMicros` |
|-------|:------------:|
| $0.99 | `990000` |
| $1.99 | `1990000` |
| $4.99 | `4990000` |
| $9.99 | `9990000` |
| $49.99 | `49990000` |
| $99.99 | `99990000` |

> Formula: `priceMicros = price × 1,000,000`

#### Examples

**Unified format (micros)**:

```json
{
  "priceMicros": 1990000,
  "currency": "USD",
  "productID": "subscription_monthly",
  "quantity": 1,
  "payload": {"campaign": "summer_sale_2026"}
}
```

**Decimal format (Android & iOS)**:

```json
{
  "price": {
    "amount": 1.99,
    "currency": "USD"
  },
  "productID": "subscription_monthly",
  "quantity": 1,
  "payload": {"source": "AppStore"}
}
```

---

### Platform-Specific Revenue Actions

The plugin also provides pre-built actions that avoid manual JSON construction.

#### Action: **Report revenue for Android**

> Parameters: Product ID, Quantity, Price Micros, Currency, Payload JSON, API Key.

```
Product ID: "subscription_monthly"
Quantity: 1
Price Micros: 1990000
Currency: "USD"
Payload JSON: {"campaign": "summer_sale_2026"}
API Key: (leave empty)
```

#### Action: **Report revenue for iOS**

> Parameters: Product ID, Quantity, Price, Currency, Payload JSON, API Key.

```
Product ID: "subscription_monthly"
Quantity: 1
Price: 1.99
Currency: "USD"
Payload JSON: {"source": "AppStore"}
API Key: (leave empty)
```

---

### Revenue with Validation

#### Action: **Report revenue with validation in JSON**

> **Parameter 1:** Revenue JSON - same structure as above.
> **Parameter 2:** Receipt JSON - receipt validation payload.
> **Parameter 3:** API Key - optional reporter key.

#### Receipt JSON Reference

| Key | Type | Required | Description |
|-----|------|:--------:|-------------|
| `data` | `string` | ✅ | Base64-encoded receipt from the store |
| `signature` | `string` | Android | Receipt signature (required on Android) |

> **Platform note:** Android requires both `data` and `signature`. iOS requires `data` + `transactionID` in the revenue object.

#### Example - Android

**Revenue JSON:**

```json
{
  "priceMicros": 1990000,
  "currency": "USD",
  "productID": "subscription_monthly",
  "quantity": 1,
  "transactionID": "GPA.1234-5678-9012"
}
```

**Receipt JSON:**

```json
{
  "data": "eyJhbGciOiJSUzI1NiJ9...BASE64_RECEIPT...",
  "signature": "MIIEqQYJKoZIhvcNAQc...BASE64_SIGNATURE..."
}
```

#### Example - iOS

**Revenue JSON** (unified format also works - see above):

```json
{
  "price": {
    "amount": 1.99,
    "currency": "USD"
  },
  "productID": "subscription_monthly",
  "quantity": 1,
  "transactionID": "1000000987654321"
}
```

**Receipt JSON:**

```json
{
  "data": "ewoJInNpZ25hdHVyZSI...BASE64_RECEIPT..."
}
```

#### Platform-Specific Validated Actions

**Report revenue with validation for Android** - discrete fields: Product ID, Quantity, Price Micros, Currency, Original JSON, Signature, Payload JSON, API Key.

**Report revenue with validation for iOS** - discrete fields: Product ID, Quantity, Price, Currency, Transaction ID, Receipt Data, Payload JSON, API Key.

---

## Ad Revenue

### Action: **Activate AppLovin MAX ad revenue reporting**

No parameters. Activates automatic AppLovin MAX ad revenue reporting: the bridge hook subscribes to the AppLovin MAX Cordova plugin's revenue events and forwards every impression to AppMetrica via `reportAdRevenue` (USD). Requires the AppLovin MAX Cordova plugin to be installed.

---

### Action: **Activate payment revenue reporting**

No parameters. Manually attaches `cordova-plugin-purchase` store listeners for automatic IAP revenue reporting.

> Only needed if the **Report Payments** plugin property is unchecked - when it's checked (the default), this hookup already happens automatically at **Initialize**.

---

### Action: **Report ad revenue**

> **Parameter 1:** Ad Revenue JSON - the ad revenue payload.
> **Parameter 2:** API Key - optional reporter key.

#### JSON Reference

| Key | Type | Required | Description |
|-----|------|:--------:|-------------|
| `amount` | `number` | ✅ | Revenue in dollars (e.g. `0.0123`) - not micros |
| `revenue` | `number` | - | Alias for `amount` |
| `value` | `number` | - | Alias for `amount` |
| `currency` | `string` | ✅ | ISO 4217 code |
| `adNetwork` | `string` | - | `"admob"`, `"applovin"`, `"unity"`, etc. |
| `adUnitId` | `string` | - | Ad unit identifier (e.g. `"banner_home"`) |
| `adUnitName` | `string` | - | Human-readable ad unit name |
| `adPlacementId` | `string` | - | Placement identifier |
| `adPlacementName` | `string` | - | Human-readable placement name |
| `adType` | `string` | - | `"banner"`, `"interstitial"`, `"rewarded"`, `"native"`, `"mrec"` |
| `precision` | `string` | - | `"publisher_defined"`, `"estimated"`, `"precise"` |
| `payload` | `object` | - | Extra metadata |

> **Important:** `amount` is in dollars (not micros). $0.0123 = `0.0123`, NOT `12300`.

#### Examples

Paste into **Ad Revenue JSON**:

Minimal:

```json
{
  "amount": 0.0123,
  "currency": "USD",
  "adNetwork": "admob",
  "adUnitId": "banner_home"
}
```

Full:

```json
{
  "amount": 0.0456,
  "currency": "USD",
  "adNetwork": "applovin",
  "adUnitId": "inter_level_complete",
  "adUnitName": "Level Complete Interstitial",
  "adPlacementId": "placement_level_end",
  "adPlacementName": "End of Level",
  "adType": "interstitial",
  "precision": "precise",
  "payload": {"level": "12", "difficulty": "hard"}
}
```

---

## Deferred Deeplink

### Action: **Request deferred deeplink**

No parameters. Fires the **On deferred deeplink loaded** or **On deferred deeplink error** trigger.

### Action: **Request deferred deeplink parameters**

No parameters. Fires the **On deferred deeplink parameters loaded** or **On deferred deeplink parameters error** trigger.

#### Trigger Expressions

| Expression | Returns |
|------------|---------|
| `DeferredDeeplink` | The resolved deeplink URL string |
| `DeferredDeeplinkParameters` | JSON string of the parameters map |
| `DeferredDeeplinkError` | Error description string |
| `DeferredDeeplinkErrorReferrer` | Referrer string from the error |

---

## Misc

### Action: **Set data sending enabled**

> **Parameter:** Boolean.

---

## Location

### Action: **Set location tracking enabled**

> **Parameter:** Boolean. Enables or disables AppMetrica location tracking at runtime.
>
> **Android:** requires the companion **Mobile AppMetrica (Location)** plugin, which declares the location permissions. See [CONSTRUCT_PLUGIN_GUIDE.md → Location Permissions (Android)](CONSTRUCT_PLUGIN_GUIDE.md#location-permissions-android).

```
true
```

### Action: **Set custom location**

> **Parameter 1:** Latitude - a number (e.g. `55.751244`).
> **Parameter 2:** Longitude - a number (e.g. `37.618423`).
> **Parameter 3:** Reset - a boolean (`true` to reset to auto-detection, `false` to apply the coordinates).

Overrides the automatic device location. Set **Reset** to `true` to return to auto-detection.

---

## Session

### Action: **Resume session**

No parameters. Manually resumes the main API key session (only needed when `isActivityAutoTracking` / `sessionsAutoTracking` is disabled at init).

### Action: **Pause session**

No parameters. Manually pauses the main API key session.

---

## Startup Params & Diagnostics

### Action: **Get startup params**

> **Parameter:** Requested Keys - comma-separated list of startup param keys.

```
deviceid, uuid, appmetrica_device_id_hash
```

Whitespace around commas is ignored. Empty entries are filtered out.

Fires the **On startup params loaded** trigger when the params resolve (read them with the `StartupParams` expression), or **On startup params error** on failure (read the description with the `StartupParamsError` expression).

### Action: **Get native availability report**

No parameters. Fires the **On native availability report loaded** trigger. Read the result with the `NativeAvailabilityReport` expression.

---

## Quick Reference: All Actions

| Action | JSON Parameters | API Key |
|--------|:---:|:---:|
| **Initialize** | API Key string | - |
| **Set isLocationTracking** | Boolean | - |
| **Set sessionTimeoutInSecs** | Number | - |
| **Set isActivityAutoTracking** | Boolean | - |
| **Set isLoggingEnabled** | Boolean | - |
| **Set isCrashReportingEnabled** | Boolean | - |
| **Set isAdvIdentifiersTracking** | Boolean | - |
| **Set appVersion** | String | - |
| **Set isToHandleFirstActivationUpdate** | Boolean | - |
| **Set handleFirstActivationAsUpdate** | Boolean | - |
| **Set isWithDataSendingEnabled** | Boolean | - |
| **Set isNativeCrashReportingEnabled** | Boolean | - |
| **Set custom location (init)** | Latitude, Longitude | - |
| **Report event** | Event Name + Event Values JSON | - |
| **Report event in JSON** | Event Name + Event Values JSON | - |
| **Add event report property** | Key, Value | - |
| **Remove event report property** | Key | - |
| **Reset event report data** | - | - |
| **Report error** | Message + Error Values JSON | - |
| **Send events buffer** | - | - |
| **Set user profile ID** | String | - |
| **Report user profile** | - (builder payload) | - |
| **Report user profile in JSON** | User Profile JSON | - |
| **Reset user profile data** | - | - |
| **Set user profile name** | String | - |
| **Set user profile gender** | String | - |
| **Set user profile birth date age** | Number | - |
| **Set user profile notifications enabled** | Boolean | - |
| **Set user profile custom string** | Key, Value | - |
| **Set user profile custom number** | Key, Value | - |
| **Set user profile custom counter** | Key, Delta | - |
| **Set user profile custom bool** | Key, Value | - |
| **Set user profile custom string if undefined** | Key, Value | - |
| **Set user profile custom number if undefined** | Key, Value | - |
| **Set user profile custom bool if undefined** | Key, Value | - |
| **Reset user profile custom string** | Key | - |
| **Reset user profile custom number** | Key | - |
| **Reset user profile custom bool** | Key | - |
| **Add user profile phone hash** | String | - |
| **Add user profile email hash** | String | - |
| **Add user profile Telegram login hash** | String | - |
| **Report ecommerce in JSON** | Ecommerce Data JSON | Optional |
| **Report revenue in JSON** | Revenue JSON | Optional |
| **Report revenue with validation in JSON** | Revenue JSON + Receipt JSON | Optional |
| **Report revenue for Android** | Discrete fields | Optional |
| **Report revenue for iOS** | Discrete fields | Optional |
| **Report revenue with validation for Android** | Discrete fields | Optional |
| **Report revenue with validation for iOS** | Discrete fields | Optional |
| **Activate AppLovin MAX ad revenue reporting** | - | - |
| **Activate payment revenue reporting** | - | - |
| **Report ad revenue** | Ad Revenue JSON | Optional |
| **Report AppLovin MAX ad revenue** | Ad Info JSON | Optional |
| **Request deferred deeplink** | - | - |
| **Request deferred deeplink parameters** | - | - |
| **Set data sending enabled** | Boolean | - |
| **Set location tracking enabled** | Boolean | - |
| **Set custom location** | Latitude, Longitude, Reset | - |
| **Resume session** | - | - |
| **Pause session** | - | - |
| **Get startup params** | Requested Keys | - |
| **Get native availability report** | - | - |
