# RazorpayKit
[![](https://img.shields.io/endpoint?url=https%3A%2F%2Fswiftpackageindex.com%2Fapi%2Fpackages%2Fvamsii777%2Frazorpay-kit%2Fbadge%3Ftype%3Dswift-versions)](https://swiftpackageindex.com/vamsii777/razorpay-kit)
[![](https://img.shields.io/endpoint?url=https%3A%2F%2Fswiftpackageindex.com%2Fapi%2Fpackages%2Fvamsii777%2Frazorpay-kit%2Fbadge%3Ftype%3Dplatforms)](https://swiftpackageindex.com/vamsii777/razorpay-kit)

RazorpayKit is a Swift library for integrating with Razorpay's payment gateway. It supports managing orders, payments, subscriptions, webhooks and more.

## Installation

### Swift Package Manager

You can add RazorpayKit to your project via Swift Package Manager (SPM) by adding the following dependency to your `Package.swift` file:

```swift
dependencies: [
    .package(url: "https://github.com/vamsii777/razorpay-kit.git", from: "1.0.0")
]
```


### Modules

Depend on `RazorpayKit` for everything (all 23 modules), or on single areas such as `RazorpayCore`,
`RazorpayVerification` (signatures and webhooks), `RazorpayPayments`, `RazorpayOrders`,
`RazorpayRefunds`, `RazorpayCustomers`, `RazorpayTokens`, `RazorpayCards`, `RazorpayPaymentLinks`,
`RazorpayQRCodes`, `RazorpayRoute`, `RazorpaySmartCollect`, `RazorpayItems`, `RazorpayInvoices`,
`RazorpaySubscriptions`, `RazorpayAddons`, `RazorpayProducts`, `RazorpaySettlements`,
`RazorpayPartners`, `RazorpayDocuments`, `RazorpayDisputes`, and `RazorpayLegacy` (deprecated).
Each adds its namespace to the same `RazorpayClient`. See the "Choosing modules" DocC article.

## Quick start (1.0)

```swift
import RazorpayKit

let razorpay = RazorpayClient(key: keyID, secret: keySecret, webhookSecret: webhookSecret)

let order = try await razorpay.orders.create(.init(amount: .inr(rupees: 499), receipt: "rcpt_42"))
try razorpay.verify(checkoutResponse)                       // Checkout signature
let payment = try await razorpay.payments.capture(checkoutResponse.paymentID, amount: order.amount)

for try await refund in razorpay.payments.refunds(of: payment.id) { print(refund.status) }

let event = try razorpay.webhooks.verify(rawBody, signature: signatureHeader).event
if case .paymentCaptured(let captured) = event { fulfil(captured) }
```

Every call is async, models are `Sendable` and `Codable`, and the only error type is `RazorpayError`,
which Swift 6 compilers enforce with `throws(RazorpayError)`. It builds on Swift 5.10 or later. See the DocC
catalog in `Sources/RazorpayKit/RazorpayKit.docc`, including the migration guide.

## Using with Vapor

There is no Vapor dependency. Create one client on Vapor's HTTP client, store it, and verify webhooks over the raw body:

```swift
app.razorpay = RazorpayClient(app.http.client.shared, key: keyID, secret: keySecret, webhookSecret: webhookSecret)

app.on(.POST, "webhooks", "razorpay", body: .collect(maxSize: "1mb")) { req async throws -> HTTPStatus in
    guard let body = req.body.data else { throw Abort(.badRequest) }
    let event = try req.razorpay.webhooks.verify(body.readableBytesView,
                                                 signature: req.headers.first(name: "X-Razorpay-Signature")).event
    if case .paymentCaptured(let payment) = event { try await fulfil(payment) }
    return .ok
}
```

The full example, including the `app.razorpay` storage extension, is in the DocC article `Vapor.md`.

## Using the API (dictionary routes, deprecated)

These `[String: Any]` routes live in `RazorpayLegacy` and are deprecated wherever a typed module exists.

Initialize the `RazorpayClient` with your Razorpay API key, secret, and environment. This client will be your gateway to interacting with the Razorpay API.


```swift
let httpClient = HTTPClient(...)
let razorpay = RazorpayClient(httpClient: httpClient, key: "rzp_test_XXXXXXXX", secret: "your_secret_placeholder")
```

And now you have access to the APIs via `razorpay`.

The APIs you have available correspond to what's implemented.

For example to use the `orders` API, the razorpayClient has a property to access that API via routes.

#### Creating an Order

```swift
let orderData = [
    "amount": 50000, // Specify amount in the smallest currency unit.
    "currency": "INR",
    "receipt": "order_rcptid_11"
]

let order = try await razorpayClient.order.create(data: orderData)
print("Created Order: \(order)")
```

#### Fetching a Payment

```swift
let paymentId = "pay_29QQoUBi66xm2f"
let payment = try await razorpayClient.payment.fetch(paymentID: paymentId)
print("Fetched Payment: \(payment)")
```

#### Managing Subscriptions

```swift
let subscriptionId = "sub_00000000000001"
let subscription = try await razorpayClient.subscription.fetch(subscriptionID: subscriptionId)
print("Fetched Subscription: \(subscription)")
```

## Key Features (1.0.0)

- **Error Handling & Typed Throws:** Every API failure maps to a single exhaustive `RazorpayError` enum (`.api`, `.decoding`, `.transport`, `.signatureMismatch`, `.invalidRequest`). On Swift 6+, public APIs declare `throws(RazorpayError)`; on Swift 5.10, they throw only `RazorpayError`.
- **Signature Verification:** Constant-time HMAC-SHA256 verification via `swift-crypto` for Webhooks (verified against raw body bytes), Checkout, Subscriptions, and Payment Links.
- **Recurring & Auto-Debit:** Full support for eMandate, UPI Autopay, NACH, Auth Links (`subscriptions.createAuthLink` / `cancelAuthLink`), pre-debit notifications (`orders.notify`), and Token lifecycle (`create`, `fetch`, `pause`, `resume`, `cancel`, `delete`, `transactionalData`).
- **Multipart File Uploads:** RFC 7578 `multipart/form-data` uploads powered by standalone `vapor/multipart-kit` (zero Vapor framework dependency) with CRLF header-injection protection, used by `RazorpayDocuments` (`POST /v1/documents`) and `RazorpayRoute` account/stakeholder document uploads.
- **SemVer 1.0.0 Promise:** Starting at `1.0.0`, minor releases are strictly additive. Existing typed APIs are never removed or changed incompatibly without a major release and at least one minor deprecation cycle.

## Razorpay API Coverage Matrix

| API Area | Module | Typed API | Webhooks |
| --- | --- | --- | --- |
| Core, Raw Escape Hatch & Multipart | `RazorpayCore` | Yes | — |
| Signature & Webhook Verification | `RazorpayVerification` | Yes | Envelope + HMAC-SHA256 |
| Payments (Capture, OTP, VPA, Downtimes, Methods) | `RazorpayPayments` | Yes | `payment.*`, `payment.downtime.*` |
| Orders (Create, Token/Mandate Options, Pre-Debit Notify) | `RazorpayOrders` | Yes | `order.paid`, `order.notification.*` |
| Refunds | `RazorpayRefunds` | Yes | `refund.*` |
| Customers (Bank Accounts & Eligibility) | `RazorpayCustomers` | Yes | — |
| Tokens (eMandate, UPI Autopay, NACH, Lifecycle) | `RazorpayTokens` | Yes | `token.*` |
| Cards | `RazorpayCards` | Yes | — |
| Payment Links | `RazorpayPaymentLinks` | Yes | `payment_link.*` |
| QR Codes | `RazorpayQRCodes` | Yes | `qr_code.*` |
| Route (Transfers, Linked Accounts, Stakeholders & Docs) | `RazorpayRoute` | Yes | `transfer.*` |
| Smart Collect (Virtual Accounts & Fund Accounts) | `RazorpaySmartCollect` | Yes | `virtual_account.*` |
| Items | `RazorpayItems` | Yes | — |
| Invoices | `RazorpayInvoices` | Yes | `invoice.*` |
| Subscriptions, Plans & Auth Links | `RazorpaySubscriptions` | Yes | `subscription.*` |
| Addons | `RazorpayAddons` | Yes | — |
| Partner Product Configuration | `RazorpayProducts` | Yes | — |
| Settlements (Instant, On-Demand, Recon) & IIN | `RazorpaySettlements` | Yes | `settlement.processed` |
| Partners (Accounts & Webhook Endpoints) | `RazorpayPartners` | Yes | `account.*` |
| Documents (Multipart Upload & Fetch) | `RazorpayDocuments` | Yes | — |
| Disputes (List, Fetch, Accept, Contest with Evidence) | `RazorpayDisputes` | Yes | `payment.dispute.*` |
| Umbrella Re-export & Exhaustive `WebhookEvent` | `RazorpayKit` | Yes | All typed events |
| Legacy Dictionary Routes (Deprecated) | `RazorpayLegacy` | Deprecated | — |


## LICENSE
RazorpayKit is available under the MIT license. See the [LICENSE](LICENSE) file for more info.