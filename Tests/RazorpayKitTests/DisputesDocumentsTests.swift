import Foundation
import NIOHTTP1
import RazorpayKit
import XCTest

final class DisputesDocumentsTests: XCTestCase {
    private func makeClient(_ mock: MockTransport) -> RazorpayClient {
        RazorpayClient(transport: mock, key: TestKeys.key, secret: TestKeys.secret)
    }

    private static let documentJSON = """
    {
        "id": "doc_TEST123",
        "entity": "document",
        "purpose": "dispute_evidence",
        "name": "receipt.pdf",
        "size": 1024,
        "mime_type": "application/pdf",
        "created_at": 1700000000
    }
    """

    private static let disputeJSON = """
    {
        "id": "disp_TEST123",
        "entity": "dispute",
        "payment_id": "pay_TEST123",
        "amount": 50000,
        "currency": "INR",
        "amount_deducted": 0,
        "reason_code": "goods_or_services_not_provided",
        "respond_by": 1700500000,
        "status": "open",
        "phase": "chargeback",
        "comments": "Customer claims non-delivery",
        "created_at": 1700000000
    }
    """

    func testDocumentsUploadSendsMultipartAndDecodesDocument() async throws {
        let mock = MockTransport(json: Self.documentJSON)
        let client = makeClient(mock)
        let fileData = Data([0x25, 0x50, 0x44, 0x46])

        let doc = try await client.documents.upload(
            file: fileData,
            filename: "receipt.pdf",
            mimeType: "application/pdf",
            purpose: .disputeEvidence
        )

        XCTAssertEqual(doc.id, "doc_TEST123")
        XCTAssertEqual(doc.purpose, .disputeEvidence)
        XCTAssertEqual(doc.mimeType, "application/pdf")
        XCTAssertEqual(doc.size, 1024)
        XCTAssertEqual(doc.createdAt, Date(timeIntervalSince1970: 1700000000))

        let requestValue = await mock.lastRequest
        let request = try XCTUnwrap(requestValue)
        XCTAssertEqual(request.method, .POST)
        XCTAssertEqual(request.path, "/v1/documents")
        let contentType = try XCTUnwrap(request.headers.first(name: "Content-Type"))
        XCTAssertTrue(contentType.hasPrefix("multipart/form-data; boundary="))
        let bodyString = String(decoding: try XCTUnwrap(request.body), as: UTF8.self)
        XCTAssertTrue(bodyString.contains("name=\"file\"; filename=\"receipt.pdf\""))
        XCTAssertTrue(bodyString.contains("Content-Type: application/pdf"))
        XCTAssertTrue(bodyString.contains("name=\"purpose\""))
        XCTAssertTrue(bodyString.contains("dispute_evidence"))
    }

    func testDocumentsFetch() async throws {
        let mock = MockTransport(json: Self.documentJSON)
        let client = makeClient(mock)

        let doc = try await client.documents.fetch("doc_TEST123")
        XCTAssertEqual(doc.id, "doc_TEST123")

        let requestValue = await mock.lastRequest
        let request = try XCTUnwrap(requestValue)
        XCTAssertEqual(request.method, .GET)
        XCTAssertEqual(request.path, "/v1/documents/doc_TEST123")
    }

    func testDisputesListAndFetch() async throws {
        let listJSON = """
        {"entity":"collection","count":1,"items":[\(Self.disputeJSON)]}
        """
        let listMock = MockTransport(json: listJSON)
        let listClient = makeClient(listMock)

        var items: [Dispute] = []
        for try await item in listClient.disputes.list(.init(pageSize: 10)) {
            items.append(item)
        }
        XCTAssertEqual(items.count, 1)
        XCTAssertEqual(items.first?.id, "disp_TEST123")
        XCTAssertEqual(items.first?.status, .open)
        XCTAssertEqual(items.first?.phase, .chargeback)
        XCTAssertEqual(items.first?.reasonCode, .goodsOrServicesNotProvided)

        let listRequestValue = await listMock.lastRequest
        let listRequest = try XCTUnwrap(listRequestValue)
        XCTAssertEqual(listRequest.method, .GET)
        XCTAssertEqual(listRequest.path, "/v1/disputes")
        XCTAssertEqual(listRequest.query["count"], "10")

        let fetchMock = MockTransport(json: Self.disputeJSON)
        let fetchClient = makeClient(fetchMock)
        let dispute = try await fetchClient.disputes.fetch("disp_TEST123")
        XCTAssertEqual(dispute.id, "disp_TEST123")
        XCTAssertEqual(dispute.paymentID, "pay_TEST123")
        XCTAssertEqual(dispute.amount, 50000)
        XCTAssertEqual(dispute.currency, .inr)

        let fetchRequestValue = await fetchMock.lastRequest
        let fetchRequest = try XCTUnwrap(fetchRequestValue)
        XCTAssertEqual(fetchRequest.method, .GET)
        XCTAssertEqual(fetchRequest.path, "/v1/disputes/disp_TEST123")
    }

    func testDisputesAccept() async throws {
        let acceptedJSON = Self.disputeJSON.replacingOccurrences(of: "\"status\": \"open\"", with: "\"status\": \"lost\"")
        let mock = MockTransport(json: acceptedJSON)
        let client = makeClient(mock)

        let dispute = try await client.disputes.accept("disp_TEST123")
        XCTAssertEqual(dispute.status, .lost)

        let requestValue = await mock.lastRequest
        let request = try XCTUnwrap(requestValue)
        XCTAssertEqual(request.method, .POST)
        XCTAssertEqual(request.path, "/v1/disputes/disp_TEST123/accept")
    }

    func testDisputesContestEncodesEvidence() async throws {
        let contestedJSON = Self.disputeJSON.replacingOccurrences(of: "\"status\": \"open\"", with: "\"status\": \"under_review\"")
        let mock = MockTransport(json: contestedJSON)
        let client = makeClient(mock)

        let evidence = Dispute.Evidence(
            amount: 50000,
            summary: "Delivered via courier",
            shippingProof: ["doc_SHIP1"],
            billingProof: ["doc_BILL1"],
            others: [.init(type: "delivery_signature", documentIDs: ["doc_SIG1"])],
            action: .submit
        )
        let dispute = try await client.disputes.contest("disp_TEST123", evidence: evidence)
        XCTAssertEqual(dispute.status, .underReview)

        let requestValue = await mock.lastRequest
        let request = try XCTUnwrap(requestValue)
        XCTAssertEqual(request.method, .PATCH)
        XCTAssertEqual(request.path, "/v1/disputes/disp_TEST123/contest")

        let body = try XCTUnwrap(try MockTransport.json(request.body))
        XCTAssertEqual(body["amount"] as? Int, 50000)
        XCTAssertEqual(body["summary"] as? String, "Delivered via courier")
        XCTAssertEqual(body["shipping_proof"] as? [String], ["doc_SHIP1"])
        XCTAssertEqual(body["billing_proof"] as? [String], ["doc_BILL1"])
        XCTAssertEqual(body["action"] as? String, "submit")
        let others = try XCTUnwrap(body["others"] as? [[String: Any]])
        XCTAssertEqual(others.first?["type"] as? String, "delivery_signature")
        XCTAssertEqual(others.first?["document_ids"] as? [String], ["doc_SIG1"])
    }

    func testDisputeWebhookEvents() throws {
        let cases: [(RazorpayWebhook.Name, (WebhookEvent) -> Bool)] = [
            (.paymentDisputeCreated, { if case .paymentDisputeCreated(let d, nil) = $0 { return d.id == "disp_TEST123" }; return false }),
            (.paymentDisputeWon, { if case .paymentDisputeWon(let d, nil) = $0 { return d.id == "disp_TEST123" }; return false }),
            (.paymentDisputeLost, { if case .paymentDisputeLost(let d, nil) = $0 { return d.id == "disp_TEST123" }; return false }),
            (.paymentDisputeClosed, { if case .paymentDisputeClosed(let d, nil) = $0 { return d.id == "disp_TEST123" }; return false }),
            (.paymentDisputeUnderReview, { if case .paymentDisputeUnderReview(let d, nil) = $0 { return d.id == "disp_TEST123" }; return false }),
            (.paymentDisputeActionRequired, { if case .paymentDisputeActionRequired(let d, nil) = $0 { return d.id == "disp_TEST123" }; return false }),
        ]

        for (eventName, matches) in cases {
            let payload = """
            {
                "entity": "event",
                "account_id": "acc_TEST",
                "event": "\(eventName.rawValue)",
                "contains": ["dispute"],
                "payload": {
                    "dispute": { "entity": \(Self.disputeJSON) }
                },
                "created_at": 1700000000
            }
            """
            let webhook = try JSONDecoder().decode(RazorpayWebhook.self, from: Data(payload.utf8))
            let event = try webhook.event
            XCTAssertEqual(event.name, eventName.rawValue)
            XCTAssertTrue(matches(event), "Unexpected event for \(eventName.rawValue): \(event)")
        }
    }
}
