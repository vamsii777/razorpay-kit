import Foundation
import NIOHTTP1
import RazorpayKit
import XCTest
@testable import RazorpayCore

final class MultipartTests: XCTestCase {
    private struct UploadResponse: Decodable, Equatable {
        let id: String
        let entity: String
    }

    private func makeHandler(_ mock: MockTransport) -> RazorpayAPIHandler {
        RazorpayAPIHandler(transport: mock, key: TestKeys.key, secret: TestKeys.secret)
    }

    func testPerformMultipartEncodesFileAndTextFields() async throws {
        let mock = MockTransport(json: #"{"id":"doc_TEST123","entity":"document"}"#)
        let handler = makeHandler(mock)
        let binaryPayload = Data([0x25, 0x50, 0x44, 0x46, 0x2D, 0x31, 0x2E, 0x34, 0x00, 0xFF])

        let response: UploadResponse = try await handler.performMultipart(
            .POST,
            "/v1/documents",
            parts: [
                .field(name: "purpose", value: "dispute_evidence"),
                .file(name: "file", filename: "receipt.pdf", mimeType: "application/pdf", data: binaryPayload),
            ],
            boundary: "TestBoundary123"
        )

        XCTAssertEqual(response, UploadResponse(id: "doc_TEST123", entity: "document"))

        let requestValue = await mock.lastRequest
        let request = try XCTUnwrap(requestValue)
        XCTAssertEqual(request.method, .POST)
        XCTAssertEqual(request.path, "/v1/documents")
        XCTAssertEqual(request.headers.first(name: "Content-Type"), "multipart/form-data; boundary=TestBoundary123")
        XCTAssertEqual(request.headers.first(name: "Accept"), "application/json")

        let expectedAuth = "Basic " + Data("\(TestKeys.key):\(TestKeys.secret)".utf8).base64EncodedString()
        XCTAssertEqual(request.headers.first(name: "Authorization"), expectedAuth)

        let body = try XCTUnwrap(request.body)
        var expectedBody = Data()
        expectedBody.append(Data("--TestBoundary123\r\n".utf8))
        expectedBody.append(Data("Content-Disposition: form-data; name=\"purpose\"\r\n\r\n".utf8))
        expectedBody.append(Data("dispute_evidence\r\n".utf8))
        expectedBody.append(Data("--TestBoundary123\r\n".utf8))
        expectedBody.append(Data("Content-Disposition: form-data; name=\"file\"; filename=\"receipt.pdf\"\r\n".utf8))
        expectedBody.append(Data("Content-Type: application/pdf\r\n\r\n".utf8))
        expectedBody.append(binaryPayload)
        expectedBody.append(Data("\r\n--TestBoundary123--\r\n".utf8))

        XCTAssertEqual(body, expectedBody)
    }

    func testPerformMultipartGeneratesBoundaryAndPreservesAuth() async throws {
        let mock = MockTransport(json: #"{"id":"doc_AUTO","entity":"document"}"#)
        let handler = makeHandler(mock)
        let options = RequestOptions(headers: [
            "Authorization": "Bearer evil_override",
            "X-Custom-Header": "custom-value",
        ])

        let response: UploadResponse = try await handler.performMultipart(
            .POST,
            "/v1/documents",
            parts: [.field(name: "purpose", value: "kyc")],
            options: options
        )

        XCTAssertEqual(response.id, "doc_AUTO")

        let requestValue = await mock.lastRequest
        let request = try XCTUnwrap(requestValue)
        let contentType = try XCTUnwrap(request.headers.first(name: "Content-Type"))
        XCTAssertTrue(contentType.hasPrefix("multipart/form-data; boundary=RazorpayKit-"))
        XCTAssertEqual(request.headers.first(name: "X-Custom-Header"), "custom-value")

        let expectedAuth = "Basic " + Data("\(TestKeys.key):\(TestKeys.secret)".utf8).base64EncodedString()
        XCTAssertEqual(request.headers.first(name: "Authorization"), expectedAuth)
    }

    func testRejectsCRLFInFieldName() async throws {
        let mock = MockTransport()
        let handler = makeHandler(mock)

        for badName in ["field\r\nX-Injected: 1", "field\rname", "field\nname"] {
            do {
                let _: UploadResponse = try await handler.performMultipart(
                    .POST,
                    "/v1/documents",
                    parts: [.field(name: badName, value: "ok")]
                )
                XCTFail("Expected invalidRequest for field name \(badName.debugDescription)")
            } catch {
                guard case .invalidRequest = error else {
                    XCTFail("Expected .invalidRequest, got \(error)")
                    return
                }
            }
        }

        let requests = await mock.requests
        XCTAssertTrue(requests.isEmpty)
    }

    func testRejectsCRLFInFilename() async throws {
        let mock = MockTransport()
        let handler = makeHandler(mock)

        for badFilename in ["doc.pdf\"\r\nX-Evil: true", "doc\r.pdf", "doc\n.pdf"] {
            do {
                let _: UploadResponse = try await handler.performMultipart(
                    .POST,
                    "/v1/documents",
                    parts: [.file(name: "file", filename: badFilename, mimeType: "application/pdf", data: Data("x".utf8))]
                )
                XCTFail("Expected invalidRequest for filename \(badFilename.debugDescription)")
            } catch {
                guard case .invalidRequest = error else {
                    XCTFail("Expected .invalidRequest, got \(error)")
                    return
                }
            }
        }

        let requests = await mock.requests
        XCTAssertTrue(requests.isEmpty)
    }

    func testRejectsCRLFInMimeType() async throws {
        let mock = MockTransport()
        let handler = makeHandler(mock)

        for badMime in ["application/pdf\r\nX-Evil: true", "text/plain\r", "text/plain\n"] {
            do {
                let _: UploadResponse = try await handler.performMultipart(
                    .POST,
                    "/v1/documents",
                    parts: [.file(name: "file", filename: "a.txt", mimeType: badMime, data: Data("x".utf8))]
                )
                XCTFail("Expected invalidRequest for mimeType \(badMime.debugDescription)")
            } catch {
                guard case .invalidRequest = error else {
                    XCTFail("Expected .invalidRequest, got \(error)")
                    return
                }
            }
        }

        let requests = await mock.requests
        XCTAssertTrue(requests.isEmpty)
    }

    func testRejectsEmptyFieldNameAndInvalidBoundary() async throws {
        let mock = MockTransport()
        let handler = makeHandler(mock)

        do {
            let _: UploadResponse = try await handler.performMultipart(
                .POST,
                "/v1/documents",
                parts: [.field(name: "", value: "x")]
            )
            XCTFail("Expected invalidRequest for empty field name")
        } catch {
            guard case .invalidRequest = error else {
                XCTFail("Expected .invalidRequest, got \(error)")
                return
            }
        }

        do {
            let _: UploadResponse = try await handler.performMultipart(
                .POST,
                "/v1/documents",
                parts: [.field(name: "purpose", value: "x")],
                boundary: "bad\r\nboundary"
            )
            XCTFail("Expected invalidRequest for CRLF boundary")
        } catch {
            guard case .invalidRequest = error else {
                XCTFail("Expected .invalidRequest, got \(error)")
                return
            }
        }

        let requests = await mock.requests
        XCTAssertTrue(requests.isEmpty)
    }

    func testNon2xxErrorHandling() async throws {
        let errorJSON = """
        {
            "error": {
                "code": "BAD_REQUEST_ERROR",
                "description": "File size exceeds limit",
                "source": "business",
                "step": "document_upload",
                "reason": "input_validation_failed",
                "field": "file"
            }
        }
        """
        let mock = MockTransport(status: .badRequest, json: errorJSON)
        let handler = makeHandler(mock)

        do {
            let _: UploadResponse = try await handler.performMultipart(
                .POST,
                "/v1/documents",
                parts: [.file(name: "file", filename: "large.pdf", mimeType: "application/pdf", data: Data("pdf".utf8))]
            )
            XCTFail("Expected RazorpayError.api")
        } catch {
            XCTAssertEqual(error.statusCode, 400)
            XCTAssertEqual(error.code, .badRequestError)
            XCTAssertEqual(error.field, "file")
            XCTAssertEqual(error.reason, "input_validation_failed")
        }
    }
}
