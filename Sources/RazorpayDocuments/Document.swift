import Foundation
import RazorpayCore

/// A document uploaded to Razorpay, for example dispute evidence.
/// See https://razorpay.com/docs/api/documents/.
public struct Document: Sendable, Codable, Hashable, Identifiable {
    /// A document ID (`doc_…`).
    public typealias ID = RazorpayID<Self>

    /// The purpose of an uploaded document. Open: unknown server values are preserved in ``rawValue``.
    /// See https://razorpay.com/docs/api/documents/.
    public struct Purpose: RazorpayStringEnum {
        public let rawValue: String
        public init(rawValue: String) { self.rawValue = rawValue }

        /// Evidence attached when contesting a payment dispute (`dispute_evidence`).
        public static let disputeEvidence = Self(rawValue: "dispute_evidence")
    }

    /// Unique identifier of the document (`doc_…`).
    public let id: ID
    /// Entity type, typically `"document"`.
    public let entity: String?
    /// Purpose for which the document was uploaded.
    public let purpose: Purpose
    /// Original filename of the uploaded document, if returned.
    public let name: String?
    /// Size of the document in bytes, if returned.
    public let size: Int?
    /// MIME type of the document, for example `application/pdf`.
    public let mimeType: String?
    /// Timestamp when the document was created.
    public let createdAt: Date?

    private enum CodingKeys: String, CodingKey {
        case id, entity, purpose, name, size
        case mimeType = "mime_type"
        case createdAt = "created_at"
    }
}
