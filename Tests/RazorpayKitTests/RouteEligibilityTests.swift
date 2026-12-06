import Foundation
import NIOHTTP1
import RazorpayKit
import Testing

@Suite("Route Documents & Customer Eligibility")
struct RouteEligibilityTests {
    private static let sampleDocumentsJSON = #"""
    {
      "business_proof_of_identification": [
        {
          "type": "business_pan_url",
          "url": "https://example.com/pan.pdf",
          "status": "verified"
        }
      ],
      "individual_proof_of_identification": [
        {
          "type": "personal_pan",
          "url": "https://example.com/personal_pan.pdf"
        }
      ]
    }
    """#

    private static let sampleEligibilityJSON = #"""
    {
      "id": "elig_TEST123",
      "inquiry": "affordability",
      "amount": 500000,
      "currency": "INR",
      "customer": {
        "id": "cust_TEST123",
        "contact": "+919999999999",
        "email": "test@example.com",
        "ip": "192.0.2.1",
        "referrer": "https://example.com",
        "user_agent": "RazorpayKitTest/1.0"
      },
      "instruments": [
        {
          "method": "emi",
          "issuer": "HDFC",
          "type": "credit",
          "eligibility": {
            "status": "eligible"
          }
        },
        {
          "method": "paylater",
          "issuer": "simpl",
          "eligibility": {
            "status": "ineligible",
            "reason": "amount_exceeds_limit"
          }
        }
      ]
    }
    """#

    @Test func uploadAndFetchAccountDocuments() async throws {
        let mock = MockTransport(json: Self.sampleDocumentsJSON)
        let client = RazorpayClient(transport: mock, key: TestKeys.key, secret: TestKeys.secret)
        let pdfBytes = Data([0x25, 0x50, 0x44, 0x46, 0x2D, 0x31, 0x2E, 0x37])

        let uploaded = try await client.linkedAccounts.uploadDocument(
            to: "acc_TEST123",
            file: pdfBytes,
            filename: "pan.pdf",
            mimeType: "application/pdf",
            type: .businessPanUrl
        )

        #expect(uploaded.categories["business_proof_of_identification"]?.first?.type == .businessPanUrl)
        #expect(uploaded.categories["business_proof_of_identification"]?.first?.status == "verified")
        #expect(uploaded.all.count == 2)

        let uploadReq = try #require(await mock.lastRequest)
        #expect(uploadReq.method == .POST)
        #expect(uploadReq.path == "/v2/accounts/acc_TEST123/documents")
        let contentType = try #require(uploadReq.headers.first(name: "Content-Type"))
        #expect(contentType.hasPrefix("multipart/form-data; boundary="))
        let bodyString = String(decoding: try #require(uploadReq.body), as: UTF8.self)
        #expect(bodyString.contains("name=\"file\"; filename=\"pan.pdf\""))
        #expect(bodyString.contains("Content-Type: application/pdf"))
        #expect(bodyString.contains("name=\"document_type\""))
        #expect(bodyString.contains("business_pan_url"))

        let fetched = try await client.linkedAccounts.documents(of: "acc_TEST123")
        #expect(fetched == uploaded)
        let fetchReq = try #require(await mock.lastRequest)
        #expect(fetchReq.method == .GET)
        #expect(fetchReq.path == "/v2/accounts/acc_TEST123/documents")
    }

    @Test func uploadAndFetchStakeholderDocuments() async throws {
        let mock = MockTransport(json: Self.sampleDocumentsJSON)
        let client = RazorpayClient(transport: mock, key: TestKeys.key, secret: TestKeys.secret)
        let imageBytes = Data([0x89, 0x50, 0x4E, 0x47])

        let uploaded = try await client.linkedAccounts.uploadStakeholderDocument(
            to: "sth_TEST456",
            of: "acc_TEST123",
            file: imageBytes,
            filename: "aadhar.png",
            mimeType: "image/png",
            type: .aadharFront
        )
        #expect(uploaded.categories["individual_proof_of_identification"]?.first?.type == .personalPan)

        let uploadReq = try #require(await mock.lastRequest)
        #expect(uploadReq.method == .POST)
        #expect(uploadReq.path == "/v2/accounts/acc_TEST123/stakeholders/sth_TEST456/documents")
        let bodyString = String(decoding: try #require(uploadReq.body), as: UTF8.self)
        #expect(bodyString.contains("name=\"file\"; filename=\"aadhar.png\""))
        #expect(bodyString.contains("name=\"document_type\""))
        #expect(bodyString.contains("aadhar_front"))

        let fetched = try await client.linkedAccounts.stakeholderDocuments(of: "sth_TEST456", account: "acc_TEST123")
        #expect(fetched == uploaded)
        let fetchReq = try #require(await mock.lastRequest)
        #expect(fetchReq.method == .GET)
        #expect(fetchReq.path == "/v2/accounts/acc_TEST123/stakeholders/sth_TEST456/documents")
    }

    @Test func customDocumentTypeRoundTrips() throws {
        let doc = AccountDocument(type: DocumentType(rawValue: "future_kyc_doc"), url: "https://example.com/doc")
        let encoded = try JSONEncoder().encode(doc)
        let decoded = try JSONDecoder().decode(AccountDocument.self, from: encoded)
        #expect(decoded == doc)
        #expect(decoded.type.rawValue == "future_kyc_doc")
    }

    @Test func checkAndFetchCustomerEligibility() async throws {
        let mock = MockTransport(json: Self.sampleEligibilityJSON)
        let client = RazorpayClient(transport: mock, key: TestKeys.key, secret: TestKeys.secret)

        let request = EligibilityRequest(
            inquiry: "affordability",
            amount: 500_000,
            currency: .inr,
            customer: .init(
                id: "cust_TEST123",
                contact: "+919999999999",
                email: "test@example.com",
                ip: "192.0.2.1",
                referrer: "https://example.com",
                userAgent: "RazorpayKitTest/1.0"
            )
        )

        let result = try await client.customers.checkEligibility(request)
        #expect(result.id == "elig_TEST123")
        #expect(result.inquiry == "affordability")
        #expect(result.amount == 500_000)
        #expect(result.currency == .inr)
        #expect(result.instruments.count == 2)
        #expect(result.instruments[0].method == "emi")
        #expect(result.instruments[0].eligibility?.status == "eligible")
        #expect(result.instruments[1].eligibility?.reason == "amount_exceeds_limit")

        let postReq = try #require(await mock.lastRequest)
        #expect(postReq.method == .POST)
        #expect(postReq.path == "/v1/customers/eligibility")

        let fetched = try await client.customers.fetchEligibility("elig_TEST123")
        #expect(fetched == result)
        let getReq = try #require(await mock.lastRequest)
        #expect(getReq.method == .GET)
        #expect(getReq.path == "/v1/customers/eligibility/elig_TEST123")
    }

    @Test func eligibilityRejectsNonPositiveAmountAndBadID() async {
        let mock = MockTransport(json: Self.sampleEligibilityJSON)
        let client = RazorpayClient(transport: mock, key: TestKeys.key, secret: TestKeys.secret)

        do {
            _ = try await client.customers.checkEligibility(
                EligibilityRequest(amount: 0, customer: .init(contact: "+919999999999"))
            )
            Issue.record("expected invalidRequest for zero amount")
        } catch {
            guard case .invalidRequest = error else {
                Issue.record("expected invalidRequest, got \(error)")
                return
            }
        }

        do {
            _ = try await client.customers.fetchEligibility("../bad")
            Issue.record("expected invalidRequest for bad ID")
        } catch {
            guard case .invalidRequest = error else {
                Issue.record("expected invalidRequest, got \(error)")
                return
            }
        }
    }
}
