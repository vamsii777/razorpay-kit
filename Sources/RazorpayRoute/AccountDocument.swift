import Foundation
import RazorpayCore

/// A KYC or verification document attached to a Route linked account or stakeholder.
///
/// See https://razorpay.com/docs/api/route/documents/.
public struct AccountDocument: Codable, Sendable, Equatable {
    /// Document type (for example `business_proof_of_identification`, `personal_pan`, `aadhar_front`).
    public var type: DocumentType
    /// URL or reference returned by Razorpay for the uploaded document, if present.
    public var url: String?
    /// Optional document identifier if returned by Razorpay.
    public var id: String?
    /// Verification status if returned by Razorpay.
    public var status: String?

    public init(type: DocumentType, url: String? = nil, id: String? = nil, status: String? = nil) {
        self.type = type
        self.url = url
        self.id = id
        self.status = status
    }

    /// Open enum of Razorpay Route v2 account and stakeholder document types.
    public struct DocumentType: RazorpayStringEnum {
        public let rawValue: String
        public init(rawValue: String) { self.rawValue = rawValue }

        public static let businessProofOfIdentification = Self(rawValue: "business_proof_of_identification")
        public static let businessProofOfAddress = Self(rawValue: "business_proof_of_address")
        public static let businessOperationProof = Self(rawValue: "business_operation_proof")
        public static let businessPanUrl = Self(rawValue: "business_pan_url")
        public static let personalPan = Self(rawValue: "personal_pan")
        public static let aadharFront = Self(rawValue: "aadhar_front")
        public static let aadharBack = Self(rawValue: "aadhar_back")
        public static let passportFront = Self(rawValue: "passport_front")
        public static let passportBack = Self(rawValue: "passport_back")
        public static let voterIdFront = Self(rawValue: "voter_id_front")
        public static let voterIdBack = Self(rawValue: "voter_id_back")
        public static let shopEstablishmentCertificate = Self(rawValue: "shop_establishment_certificate")
        public static let gstCertificate = Self(rawValue: "gst_certificate")
        public static let certificateOfIncorporation = Self(rawValue: "certificate_of_incorporation")
        public static let memorandumOfAssociation = Self(rawValue: "memorandum_of_association")
        public static let articlesOfAssociation = Self(rawValue: "articles_of_association")
        public static let boardResolution = Self(rawValue: "board_resolution")
        public static let partnershipDeed = Self(rawValue: "partnership_deed")
        public static let cancelledCheque = Self(rawValue: "cancelled_cheque")
        public static let bankStatement = Self(rawValue: "bank_statement")
    }
}

/// Top-level document type alias for ``AccountDocument/DocumentType``.
public typealias DocumentType = AccountDocument.DocumentType

/// Response returned by Razorpay Route v2 account and stakeholder document endpoints.
///
/// Razorpay groups documents by category key (for example `individual_proof_of_identification`,
/// `business_proof_of_identification`). Access them by category via ``categories`` or flattened
/// via ``all``.
public struct AccountDocuments: Codable, Sendable, Equatable {
    /// Documents grouped by Razorpay category key.
    public var categories: [String: [AccountDocument]]

    /// All documents across every category, sorted by category key for deterministic iteration.
    public var all: [AccountDocument] {
        categories.keys.sorted().flatMap { categories[$0] ?? [] }
    }

    public init(categories: [String: [AccountDocument]] = [:]) {
        self.categories = categories
    }

    public init(from decoder: any Decoder) throws {
        let container = try decoder.singleValueContainer()
        self.categories = try container.decode([String: [AccountDocument]].self)
    }

    public func encode(to encoder: any Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(categories)
    }
}

#if compiler(>=6.0)
extension RazorpayClient.LinkedAccounts {
    /// Uploads a KYC document for a linked account (`POST /v2/accounts/{id}/documents`).
    public func uploadDocument(
        to account: LinkedAccount.ID,
        file: Data,
        filename: String,
        mimeType: String,
        type: AccountDocument.DocumentType,
        options: RequestOptions = .init()
    ) async throws(RazorpayError) -> AccountDocuments {
        let parts: [RazorpayMultipartPart] = [
            .file(name: "file", filename: filename, mimeType: mimeType, data: file),
            .field(name: "document_type", value: type.rawValue),
        ]
        return try await handler.performMultipart(
            .POST,
            "/v2/accounts/\(account.pathComponent().get())/documents",
            parts: parts,
            options: options
        )
    }

    /// Fetches all documents uploaded for a linked account (`GET /v2/accounts/{id}/documents`).
    public func documents(
        of account: LinkedAccount.ID,
        options: RequestOptions = .init()
    ) async throws(RazorpayError) -> AccountDocuments {
        try await handler.perform(.GET, "/v2/accounts/\(account.pathComponent().get())/documents", options: options)
    }

    /// Uploads a KYC document for a stakeholder of a linked account
    /// (`POST /v2/accounts/{account_id}/stakeholders/{stakeholder_id}/documents`).
    public func uploadStakeholderDocument(
        to stakeholder: Stakeholder.ID,
        of account: LinkedAccount.ID,
        file: Data,
        filename: String,
        mimeType: String,
        type: AccountDocument.DocumentType,
        options: RequestOptions = .init()
    ) async throws(RazorpayError) -> AccountDocuments {
        let parts: [RazorpayMultipartPart] = [
            .file(name: "file", filename: filename, mimeType: mimeType, data: file),
            .field(name: "document_type", value: type.rawValue),
        ]
        return try await handler.performMultipart(
            .POST,
            "/v2/accounts/\(account.pathComponent().get())/stakeholders/\(stakeholder.pathComponent().get())/documents",
            parts: parts,
            options: options
        )
    }

    /// Fetches all documents uploaded for a stakeholder of a linked account
    /// (`GET /v2/accounts/{account_id}/stakeholders/{stakeholder_id}/documents`).
    public func stakeholderDocuments(
        of stakeholder: Stakeholder.ID,
        account: LinkedAccount.ID,
        options: RequestOptions = .init()
    ) async throws(RazorpayError) -> AccountDocuments {
        try await handler.perform(
            .GET,
            "/v2/accounts/\(account.pathComponent().get())/stakeholders/\(stakeholder.pathComponent().get())/documents",
            options: options
        )
    }
}
#else
extension RazorpayClient.LinkedAccounts {
    /// Uploads a KYC document for a linked account (`POST /v2/accounts/{id}/documents`).
    public func uploadDocument(
        to account: LinkedAccount.ID,
        file: Data,
        filename: String,
        mimeType: String,
        type: AccountDocument.DocumentType,
        options: RequestOptions = .init()
    ) async throws -> AccountDocuments {
        let parts: [RazorpayMultipartPart] = [
            .file(name: "file", filename: filename, mimeType: mimeType, data: file),
            .field(name: "document_type", value: type.rawValue),
        ]
        return try await handler.performMultipart(
            .POST,
            "/v2/accounts/\(account.pathComponent().get())/documents",
            parts: parts,
            options: options
        )
    }

    /// Fetches all documents uploaded for a linked account (`GET /v2/accounts/{id}/documents`).
    public func documents(
        of account: LinkedAccount.ID,
        options: RequestOptions = .init()
    ) async throws -> AccountDocuments {
        try await handler.perform(.GET, "/v2/accounts/\(account.pathComponent().get())/documents", options: options)
    }

    /// Uploads a KYC document for a stakeholder of a linked account
    /// (`POST /v2/accounts/{account_id}/stakeholders/{stakeholder_id}/documents`).
    public func uploadStakeholderDocument(
        to stakeholder: Stakeholder.ID,
        of account: LinkedAccount.ID,
        file: Data,
        filename: String,
        mimeType: String,
        type: AccountDocument.DocumentType,
        options: RequestOptions = .init()
    ) async throws -> AccountDocuments {
        let parts: [RazorpayMultipartPart] = [
            .file(name: "file", filename: filename, mimeType: mimeType, data: file),
            .field(name: "document_type", value: type.rawValue),
        ]
        return try await handler.performMultipart(
            .POST,
            "/v2/accounts/\(account.pathComponent().get())/stakeholders/\(stakeholder.pathComponent().get())/documents",
            parts: parts,
            options: options
        )
    }

    /// Fetches all documents uploaded for a stakeholder of a linked account
    /// (`GET /v2/accounts/{account_id}/stakeholders/{stakeholder_id}/documents`).
    public func stakeholderDocuments(
        of stakeholder: Stakeholder.ID,
        account: LinkedAccount.ID,
        options: RequestOptions = .init()
    ) async throws -> AccountDocuments {
        try await handler.perform(
            .GET,
            "/v2/accounts/\(account.pathComponent().get())/stakeholders/\(stakeholder.pathComponent().get())/documents",
            options: options
        )
    }
}
#endif
