import Foundation
import NIOHTTP1
import RazorpayCore

extension RazorpayClient {
    /// Document upload and retrieval endpoints.
    /// See https://razorpay.com/docs/api/documents/.
    public var documents: Documents { Documents(handler: handler) }

    /// Document upload and retrieval endpoints.
    /// See https://razorpay.com/docs/api/documents/.
    public struct Documents: Sendable {
        package let handler: RazorpayAPIHandler
        package init(handler: RazorpayAPIHandler) { self.handler = handler }
    }
}

#if compiler(>=6.0)
extension RazorpayClient.Documents {
    /// Uploads a document via `multipart/form-data` (`POST /v1/documents`).
    /// See https://razorpay.com/docs/api/documents/#upload-a-document.
    public func upload(
        file: Data,
        filename: String,
        mimeType: String,
        purpose: Document.Purpose,
        options: RequestOptions = .init()
    ) async throws(RazorpayError) -> Document {
        try await handler.performMultipart(
            .POST,
            "/v1/documents",
            parts: [
                .file(name: "file", filename: filename, mimeType: mimeType, data: file),
                .field(name: "purpose", value: purpose.rawValue),
            ],
            options: options
        )
    }

    /// Fetches a previously uploaded document by ID (`GET /v1/documents/{id}`).
    /// See https://razorpay.com/docs/api/documents/#fetch-a-document.
    public func fetch(_ id: Document.ID, options: RequestOptions = .init()) async throws(RazorpayError) -> Document {
        try await handler.perform(.GET, "/v1/documents/\(id.pathComponent().get())", options: options)
    }
}
#else
extension RazorpayClient.Documents {
    /// Uploads a document via `multipart/form-data` (`POST /v1/documents`).
    /// See https://razorpay.com/docs/api/documents/#upload-a-document.
    public func upload(
        file: Data,
        filename: String,
        mimeType: String,
        purpose: Document.Purpose,
        options: RequestOptions = .init()
    ) async throws -> Document {
        try await handler.performMultipart(
            .POST,
            "/v1/documents",
            parts: [
                .file(name: "file", filename: filename, mimeType: mimeType, data: file),
                .field(name: "purpose", value: purpose.rawValue),
            ],
            options: options
        )
    }

    /// Fetches a previously uploaded document by ID (`GET /v1/documents/{id}`).
    /// See https://razorpay.com/docs/api/documents/#fetch-a-document.
    public func fetch(_ id: Document.ID, options: RequestOptions = .init()) async throws -> Document {
        try await handler.perform(.GET, "/v1/documents/\(id.pathComponent().get())", options: options)
    }
}
#endif
