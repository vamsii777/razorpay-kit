import Foundation
import MultipartKit
import NIOCore
import NIOHTTP1

/// A single part in a `multipart/form-data` request to the Razorpay API.
///
/// Use ``field(name:value:)`` for text fields and ``file(name:filename:mimeType:data:)`` for
/// binary uploads such as dispute evidence or KYC documents.
/// See https://razorpay.com/docs/api.
public struct RazorpayMultipartPart: Sendable, Equatable {
    /// The form field name sent in the `Content-Disposition` header.
    public var name: String
    /// The optional filename sent in the `Content-Disposition` header.
    public var filename: String?
    /// The optional MIME type sent in the part's `Content-Type` header.
    public var mimeType: String?
    /// The raw bytes of the part body.
    public var data: Data

    /// Creates a multipart part.
    ///
    /// - Parameters:
    ///   - name: The form field name. Must not be empty or contain CR (`\r`) or LF (`\n`).
    ///   - filename: Optional filename for file uploads. Must not contain CR or LF.
    ///   - mimeType: Optional MIME type (for example `application/pdf`). Must not contain CR or LF.
    ///   - data: The raw body bytes.
    public init(name: String, filename: String? = nil, mimeType: String? = nil, data: Data) {
        self.name = name
        self.filename = filename
        self.mimeType = mimeType
        self.data = data
    }

    /// Creates a UTF-8 text form field part.
    ///
    /// See https://razorpay.com/docs/api.
    public static func field(name: String, value: String) -> Self {
        Self(name: name, data: Data(value.utf8))
    }

    /// Creates a file upload part.
    ///
    /// See https://razorpay.com/docs/api.
    public static func file(name: String, filename: String, mimeType: String, data: Data) -> Self {
        Self(name: name, filename: filename, mimeType: mimeType, data: data)
    }

    package func toMultipartPart() -> Result<MultipartPart, RazorpayError> {
        guard !name.isEmpty else {
            return .failure(.invalidRequest("multipart field name must not be empty"))
        }
        guard !Self.containsCRLF(name) else {
            return .failure(.invalidRequest("multipart field name must not contain CR or LF characters"))
        }
        if let filename, Self.containsCRLF(filename) {
            return .failure(.invalidRequest("multipart filename must not contain CR or LF characters"))
        }
        if let mimeType, Self.containsCRLF(mimeType) {
            return .failure(.invalidRequest("multipart MIME type must not contain CR or LF characters"))
        }

        var disposition = "form-data; name=\"\(Self.escapeQuoted(name))\""
        if let filename {
            disposition += "; filename=\"\(Self.escapeQuoted(filename))\""
        }

        var headers = HTTPHeaders()
        headers.add(name: "Content-Disposition", value: disposition)
        if let mimeType, !mimeType.isEmpty {
            headers.add(name: "Content-Type", value: mimeType)
        }
        return .success(MultipartPart(headers: headers, body: data))
    }

    private static func containsCRLF(_ value: String) -> Bool {
        value.utf8.contains(0x0D) || value.utf8.contains(0x0A)
    }

    private static func escapeQuoted(_ value: String) -> String {
        value
            .replacingOccurrences(of: "\\", with: "\\\\")
            .replacingOccurrences(of: "\"", with: "\\\"")
    }
}

extension RazorpayAPIHandler {
    /// Serializes `parts` as `multipart/form-data`, sends the request, and decodes the response.
    /// All failures are mapped to ``RazorpayError``.
    package func resultMultipart<Response: Decodable>(
        _ method: HTTPMethod = .POST,
        _ path: String,
        query: [String: String] = [:],
        parts: [RazorpayMultipartPart],
        boundary: String? = nil,
        options: RequestOptions = .init(),
        as type: Response.Type = Response.self
    ) async -> Result<Response, RazorpayError> {
        let resolvedBoundary = boundary ?? "RazorpayKit-\(UUID().uuidString.replacingOccurrences(of: "-", with: ""))"
        guard !resolvedBoundary.isEmpty,
              !resolvedBoundary.utf8.contains(0x0D),
              !resolvedBoundary.utf8.contains(0x0A)
        else {
            return .failure(.invalidRequest("multipart boundary must be non-empty and must not contain CR or LF characters"))
        }

        var serializedParts: [MultipartPart] = []
        serializedParts.reserveCapacity(parts.count)
        for part in parts {
            switch part.toMultipartPart() {
            case .success(let mp):
                serializedParts.append(mp)
            case .failure(let error):
                return .failure(error)
            }
        }

        var buffer = ByteBufferAllocator().buffer(capacity: 0)
        do {
            try MultipartSerializer().serialize(parts: serializedParts, boundary: resolvedBoundary, into: &buffer)
        } catch {
            return .failure(.invalidRequest("could not serialize multipart body: \(error)"))
        }

        var headers = options.httpHeaders
        headers.replaceOrAdd(name: "Content-Type", value: "multipart/form-data; boundary=\(resolvedBoundary)")

        do {
            let response = try await sendRequest(
                method: method,
                path: path,
                queryParams: query,
                body: Data(buffer.readableBytesView),
                headers: headers
            )
            return RazorpayCoding.decode(Response.self, from: response)
        } catch {
            return .failure(.wrap(error))
        }
    }

    #if compiler(>=6.0)
    /// Typed-throws wrapper over ``resultMultipart(_:_:query:parts:boundary:options:as:)``.
    package func performMultipart<Response: Decodable>(
        _ method: HTTPMethod = .POST,
        _ path: String,
        query: [String: String] = [:],
        parts: [RazorpayMultipartPart],
        boundary: String? = nil,
        options: RequestOptions = .init(),
        as type: Response.Type = Response.self
    ) async throws(RazorpayError) -> Response {
        try await resultMultipart(
            method, path, query: query, parts: parts, boundary: boundary, options: options, as: type
        ).get()
    }
    #else
    /// Throws only ``RazorpayError``.
    package func performMultipart<Response: Decodable>(
        _ method: HTTPMethod = .POST,
        _ path: String,
        query: [String: String] = [:],
        parts: [RazorpayMultipartPart],
        boundary: String? = nil,
        options: RequestOptions = .init(),
        as type: Response.Type = Response.self
    ) async throws -> Response {
        try await resultMultipart(
            method, path, query: query, parts: parts, boundary: boundary, options: options, as: type
        ).get()
    }
    #endif
}
