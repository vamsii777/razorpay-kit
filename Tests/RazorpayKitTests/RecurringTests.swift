import Foundation
import Testing
import RazorpayKit
@testable import RazorpayCore

private func client(_ mock: MockTransport) -> RazorpayClient {
    RazorpayClient(transport: mock, key: TestKeys.key, secret: TestKeys.secret)
}

private let tokenFixture = #"{"id":"token_TEST000001","entity":"token","token":"FAKETOKENVALUE","method":"upi","vpa":{"username":"test","handle":"upi","name":"Test User"},"recurring":true,"recurring_details":{"status":"confirmed","failure_reason":null},"max_amount":500000,"status":"active","created_at":1700000000,"notes":{}}"#

private let authLinkFixture = #"{"id":"inv_TEST000001","entity":"invoice","receipt":"rcpt_auth_1","customer_id":"cust_TEST000001","order_id":"order_TEST000001","status":"issued","short_url":"https://rzp.io/i/testauth","amount":100,"amount_paid":0,"amount_due":100,"currency":"INR","description":"Mandate Registration","expire_by":1900000000,"notes":{"plan":"pro"},"created_at":1700000000}"#

@Suite("Recurring Payments & Auto-Debit")
struct RecurringTests {
    @Test func orderCreateWithEMandateAndNACH() async throws {
        let mock = MockTransport(json: Fixtures.order)
        let rzp = client(mock)

        let tokenOpts = Order.TokenOptions(
            maxAmount: 100_000,
            expireAt: Date(timeIntervalSince1970: 1_900_000_000),
            frequency: .monthly,
            authType: .netbanking,
            bankAccount: .init(beneficiaryName: "Test User", accountNumber: "1121431121541121", accountType: "savings", ifscCode: "HDFC0000001"),
            nach: .init(formReference1: "Recurring Payment", formReference2: "Method Paper NACH", description: "NACH mandate", notes: ["k": "v"], createForm: true),
            recurringValue: 15,
            recurringType: .on
        )
        let create = Order.Create(
            amount: .inr(paise: 0),
            receipt: "rcpt_mandate_1",
            method: .emandate,
            customerID: "cust_TEST000001",
            token: tokenOpts
        )
        let order = try await rzp.orders.create(create)
        #expect(order.id == "order_TEST000001")

        let req = try #require(await mock.lastRequest)
        #expect(req.method == .POST && req.path == "/v1/orders")
        let body = try #require(try MockTransport.json(req.body))
        #expect(body["amount"] as? Int == 0)
        #expect(body["method"] as? String == "emandate")
        #expect(body["customer_id"] as? String == "cust_TEST000001")
        let token = try #require(body["token"] as? [String: Any])
        #expect(token["max_amount"] as? Int == 100_000)
        #expect(token["frequency"] as? String == "monthly")
        #expect(token["auth_type"] as? String == "netbanking")
        #expect(token["recurring_value"] as? Int == 15)
        #expect(token["recurring_type"] as? String == "on")
        let bank = try #require(token["bank_account"] as? [String: Any])
        #expect(bank["ifsc_code"] as? String == "HDFC0000001")
        let nach = try #require(token["nach"] as? [String: Any])
        #expect(nach["create_form"] as? Bool == true)
    }

    @Test func orderNotifyPreDebit() async throws {
        let mock = MockTransport(json: #"{"id":"notif_TEST000001","order_id":"order_TEST000001","token_id":"token_TEST000001","status":"queued","payment_after":1700086400,"created_at":1700000000}"#)
        let rzp = client(mock)
        let res = try await rzp.orders.notify(
            "order_TEST000001",
            .init(tokenID: "token_TEST000001", paymentAfter: Date(timeIntervalSince1970: 1_700_086_400))
        )
        #expect(res.id == "notif_TEST000001" && res.orderID == "order_TEST000001" && res.status == "queued")
        let req = try #require(await mock.lastRequest)
        #expect(req.method == .POST && req.path == "/v1/orders/order_TEST000001/notify")
        let body = try #require(try MockTransport.json(req.body))
        #expect(body["token_id"] as? String == "token_TEST000001")
    }

    @Test func tokenLifecycleAndTokenHQ() async throws {
        let mock = MockTransport { req in
            switch req.path {
            case "/v1/tokens/delete":
                return RazorpayHTTPResponse(status: .ok, body: Data(#"{"deleted":true}"#.utf8))
            case "/v1/tokens/service_provider_tokens/token_transactional_data":
                return RazorpayHTTPResponse(status: .ok, body: Data(#"{"id":"token_TEST000001","token":"FAKETOKENVALUE","method":"card","token_iin":"411111","cryptogram":"FAKECRYPTOGRAM","eci":"05","token_expiry_month":"12","token_expiry_year":"2030","provider":"visa","status":"active"}"#.utf8))
            default:
                return RazorpayHTTPResponse(status: .ok, body: Data(tokenFixture.utf8))
            }
        }
        let rzp = client(mock)

        let created = try await rzp.tokens.create(.init(
            customerID: "cust_TEST000001",
            method: .upi,
            vpa: .init(username: "test", handle: "upi", name: "Test User"),
            maxAmount: 500_000
        ))
        #expect(created.id == "token_TEST000001")

        let paused = try await rzp.tokens.pause("token_TEST000001", for: "cust_TEST000001")
        #expect(paused.id == "token_TEST000001")
        let resumed = try await rzp.tokens.resume("token_TEST000001", for: "cust_TEST000001")
        #expect(resumed.id == "token_TEST000001")
        let cancelled = try await rzp.tokens.cancel("token_TEST000001", for: "cust_TEST000001")
        #expect(cancelled.id == "token_TEST000001")

        let fetched = try await rzp.tokens.fetch(token: "FAKETOKENVALUE")
        #expect(fetched.token == "FAKETOKENVALUE")
        let deleted = try await rzp.tokens.delete(token: "FAKETOKENVALUE")
        #expect(deleted.deleted)

        let txData = try await rzp.tokens.transactionalData(.init(token: "FAKETOKENVALUE", amount: 50_000, currency: .inr, recurring: true))
        #expect(txData.cryptogram == "FAKECRYPTOGRAM" && txData.eci == "05" && txData.tokenIIN == "411111" && txData.provider == "visa")

        let paths = await mock.requests.map { "\($0.method.rawValue) \($0.path)" }
        #expect(paths == [
            "POST /v1/tokens",
            "POST /v1/customers/cust_TEST000001/tokens/token_TEST000001/pause",
            "POST /v1/customers/cust_TEST000001/tokens/token_TEST000001/resume",
            "POST /v1/customers/cust_TEST000001/tokens/token_TEST000001/cancel",
            "POST /v1/tokens/fetch",
            "POST /v1/tokens/delete",
            "POST /v1/tokens/service_provider_tokens/token_transactional_data",
        ])
    }

    @Test func authLinksCreateAndCancel() async throws {
        let mock = MockTransport(json: authLinkFixture)
        let rzp = client(mock)

        let created = try await rzp.subscriptions.createAuthLink(.init(
            customer: .init(name: "Test User", email: "test@example.com", contact: "9876543210"),
            amount: .inr(paise: 100),
            subscriptionRegistration: .init(method: .emandate, maxAmount: 500_000, authType: "netbanking"),
            description: "Mandate Registration",
            receipt: "rcpt_auth_1",
            emailNotify: true,
            smsNotify: true,
            notes: ["plan": "pro"]
        ))
        #expect(created.id == "inv_TEST000001")
        #expect(created.status == .issued)
        #expect(created.shortURL?.absoluteString == "https://rzp.io/i/testauth")
        #expect(try RazorpayCoding.decoder.decode(AuthLink.self, from: RazorpayCoding.encoder.encode(created)) == created)

        let cancelled = try await rzp.subscriptions.cancelAuthLink("inv_TEST000001")
        #expect(cancelled.id == "inv_TEST000001")

        let paths = await mock.requests.map { "\($0.method.rawValue) \($0.path)" }
        #expect(paths == [
            "POST /v1/subscription_registration/auth_links",
            "POST /v1/invoices/inv_TEST000001/cancel",
        ])
    }

    @Test func recurringWebhooks() throws {
        func parse(_ name: String, _ payload: String) throws -> WebhookEvent {
            let body = #"{"entity":"event","account_id":"acc_TEST000001","event":"\#(name)","contains":[],"payload":\#(payload),"created_at":1700000000}"#
            return try RazorpayWebhook.decode(Array(body.utf8)).get().event
        }

        let delivered = try parse("order.notification.delivered", #"{"order":{"entity":\#(Fixtures.order)},"token":{"entity":\#(tokenFixture)}}"#)
        guard case .orderNotificationDelivered(let order, let token) = delivered else {
            Issue.record("expected orderNotificationDelivered, got \(delivered)")
            return
        }
        #expect(delivered.name == "order.notification.delivered" && order.id == "order_TEST000001" && token?.id == "token_TEST000001")

        let failed = try parse("order.notification.failed", #"{"order":{"entity":\#(Fixtures.order)}}"#)
        guard case .orderNotificationFailed(let failedOrder, let failedToken) = failed else {
            Issue.record("expected orderNotificationFailed, got \(failed)")
            return
        }
        #expect(failed.name == "order.notification.failed" && failedOrder.id == "order_TEST000001" && failedToken == nil)
    }
}
