# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

## [1.0.0] - Unreleased

RazorpayKit 1.0.0 is a complete, modular, Swift 6–ready rewrite of the library with strongly typed models, strict concurrency, constant-time signature verification, and zero framework lock-in.

### Breaking Changes (vs `0.0.14`)

- **Vapor target and dependency removed:** RazorpayKit no longer depends on Vapor. Use `RazorpayClient` directly with `AsyncHTTPClient` (or pass Vapor's `app.http.client.shared`). See the `Vapor.md` DocC article for integration.
- **Minimum Swift version raised to 5.10 (Swift 6 language mode):** Strict concurrency (`Sendable` everywhere) is enforced across all public types and APIs.
- **Unified `RazorpayError` with typed throws:** All throwing APIs throw `RazorpayError` (enforced with `throws(RazorpayError)` on Swift 6+). Non-2xx HTTP responses now throw structured `RazorpayError` values including HTTP status codes and open error codes.
- **Strongly typed primitives:** Replaced raw strings/integers with typed IDs (`PaymentID`, `OrderID`, `RefundID`, `CustomerID`, etc.), `Money`, open `Currency`, `JSONValue`, and lenient `Notes`.
- **Plural typed resource namespaces:** Replaced untyped `[String: Any]` routes with typed plural namespaces (`razorpay.orders`, `razorpay.payments`, `razorpay.refunds`, `razorpay.customers`, `razorpay.settlements`, `razorpay.subscriptions`, `razorpay.invoices`, etc.). Legacy dictionary routes have been moved to `RazorpayLegacy` and marked deprecated.
- **Async pagination:** Collection endpoints now return `AsyncSequence`-backed paginators (`for try await item in ...`) instead of raw dictionary responses.
- **Injectable transport:** Replaced live-API test coupling with `RazorpayTransport` and `MockTransport` for deterministic offline testing.

### Added

- **Modular package architecture:** Split RazorpayKit into 23 focused library products so consumers can depend on `RazorpayKit` (umbrella) or only the modules they need:
  - Core & Verification: `RazorpayCore`, `RazorpayVerification`
  - Feature modules: `RazorpayPayments`, `RazorpayOrders`, `RazorpayRefunds`, `RazorpayCustomers`, `RazorpaySettlements`, `RazorpayItems`, `RazorpayInvoices`, `RazorpaySubscriptions`, `RazorpayAddons`, `RazorpayProducts`, `RazorpayTokens`, `RazorpayCards`, `RazorpayPaymentLinks`, `RazorpayQRCodes`, `RazorpayRoute`, `RazorpaySmartCollect`, `RazorpayPartners`, `RazorpayDocuments`, `RazorpayDisputes`
  - Umbrella & Compatibility: `RazorpayKit`, `RazorpayLegacy`
- **Multipart file uploads (`vapor/multipart-kit`):** Added CRLF-safe `multipart/form-data` support in `RazorpayCore` (using standalone `vapor/multipart-kit`, zero Vapor framework dependency) powering `RazorpayDocuments` (`POST /v1/documents`) and `RazorpayRoute` account/stakeholder document uploads.
- **Disputes & Documents (`RazorpayDisputes`, `RazorpayDocuments`):** Added typed document upload/fetch and dispute list/fetch/accept/contest (with full `Evidence` model) plus all 6 `payment.dispute.*` webhooks.
- **Recurring & Auto-Debit:** Added `Order.TokenOptions` (eMandate, UPI Autopay, NACH), `orders.notify(_:_:options:)`, `order.notification.*` webhooks, full `Token` lifecycle (`create`, `cancel`, `pause`, `resume`, `fetch`, `delete`, `transactionalData`), and `AuthLink` create/cancel in `RazorpaySubscriptions`.
- **Customer Eligibility & Route Documents:** Added `customers.checkEligibility` / `fetchEligibility` and `linkedAccounts` multipart account/stakeholder document upload and retrieval.
- **Typed models across all Razorpay APIs:** Full `Codable`, `Sendable`, and `Equatable` models for Payments (including downtimes, VPA, cards, methods, OTP, recurring/JSON create), Orders, Refunds, Customers (including bank accounts), Settlements (instant & recon) + IIN lookup, Items, Invoices, Subscriptions/Plans, Addons, Products, Tokens, Cards, Payment Links, QR Codes, Route (transfers, reversals, linked accounts, stakeholders), Smart Collect (virtual accounts, fund accounts), and Partners (accounts & webhook management).
- **Typed Webhook verification (`RazorpayVerification`):** `razorpay.webhooks.verify(_:signature:)` decodes verified payloads into a strongly typed `WebhookEvent` enum covering payments, orders, refunds, subscriptions, invoices, settlements, tokens, payment links, QR codes, Route, and Smart Collect. Added `razorpay.verify(...)` helpers for Checkout and Payment Link signatures.
- **DocC documentation:** Added per-module DocC catalogs, a "Choosing Modules" guide, Vapor integration guide, and a 0.x-to-1.0 migration guide, verified with `scripts/check-docs.sh`.
- **Code coverage & CI:** Added `scripts/coverage.sh` (`llvm-cov` report + `lcov.info` export) and CI coverage reporting with per-module summaries in `$GITHUB_STEP_SUMMARY`.
- **Security policy:** Added `SECURITY.md` documenting private vulnerability reporting via GitHub Security Advisories and the library's security model.

### Security

- **Constant-time HMAC-SHA256 verification:** Signature verification for webhooks, Checkout, and Payment Links uses `swift-crypto` constant-time HMAC-SHA256 comparison.
- **Secret redaction:** API key, API secret, and webhook secret are redacted from `CustomStringConvertible`, `CustomDebugStringConvertible`, and `Mirror` representations.
- **Safe query encoding:** Query parameters are percent-encoded and deterministically sorted.
- **HTTPS-only & CRLF-safe multipart:** Enforced HTTPS transport and CRLF-safe multipart handling.

### Migration Notes (`0.0.14` -> `1.0.0`)

1. **Update your `Package.swift` dependency** to `from: "1.0.0"` and depend on `RazorpayKit` (or individual feature modules such as `RazorpayOrders` and `RazorpayPayments`).
2. **Initialize `RazorpayClient` without Vapor:**
   ```swift
   let razorpay = RazorpayClient(key: keyID, secret: keySecret, webhookSecret: webhookSecret)
   // Or with Vapor's shared HTTPClient:
   let razorpay = RazorpayClient(app.http.client.shared, key: keyID, secret: keySecret, webhookSecret: webhookSecret)
   ```
3. **Migrate from singular legacy routes to plural typed namespaces:**
   - `razorpay.order.create(data: [...])` -> `razorpay.orders.create(.init(amount: .inr(rupees: 499), receipt: "rcpt_42"))`
   - `razorpay.payment.fetch(paymentID: id)` -> `razorpay.payments.fetch(id)`
   - `razorpay.subscription.fetch(subscriptionID: id)` -> `razorpay.subscriptions.fetch(id)`
4. **Update error handling** to catch `RazorpayError` instead of generic `Error` or raw HTTP errors.
5. **Verify webhooks with raw bytes:** Pass the raw request body bytes and the `X-Razorpay-Signature` header to `razorpay.webhooks.verify(_:signature:)`.

For a complete side-by-side reference, see the migration guide in `Sources/RazorpayKit/RazorpayKit.docc`.

[Unreleased]: https://github.com/vamsii777/razorpay-kit/compare/1.0.0...HEAD
[1.0.0]: https://github.com/vamsii777/razorpay-kit/compare/0.0.14...1.0.0
