import Foundation
import RazorpayCore

/// Request payload for checking customer eligibility (`POST /v1/customers/eligibility`).
///
/// See https://razorpay.com/docs/api/customers/eligibility/.
public struct EligibilityRequest: Codable, Sendable, Equatable {
    /// Type of eligibility check (for example `"affordability"`).
    public var inquiry: String
    /// Order/purchase amount in the smallest currency unit (for example paise for INR).
    public var amount: Int
    /// Three-letter ISO currency code.
    public var currency: Currency
    /// Customer attributes evaluated for eligibility.
    public var customer: CustomerDetails

    public init(
        inquiry: String = "affordability",
        amount: Int,
        currency: Currency = .inr,
        customer: CustomerDetails
    ) {
        self.inquiry = inquiry
        self.amount = amount
        self.currency = currency
        self.customer = customer
    }

    /// Customer details supplied in an eligibility inquiry.
    public struct CustomerDetails: Codable, Sendable, Equatable {
        public var id: Customer.ID?
        public var contact: String?
        public var email: String?
        public var ip: String?
        public var referrer: String?
        public var userAgent: String?

        public init(
            id: Customer.ID? = nil,
            contact: String? = nil,
            email: String? = nil,
            ip: String? = nil,
            referrer: String? = nil,
            userAgent: String? = nil
        ) {
            self.id = id
            self.contact = contact
            self.email = email
            self.ip = ip
            self.referrer = referrer
            self.userAgent = userAgent
        }

        enum CodingKeys: String, CodingKey {
            case id, contact, email, ip, referrer
            case userAgent = "user_agent"
        }
    }
}

/// Result returned by Razorpay's Customer Eligibility APIs.
///
/// See https://razorpay.com/docs/api/customers/eligibility/.
public struct EligibilityResult: Codable, Sendable, Equatable, Identifiable {
    public typealias ID = RazorpayID<EligibilityResult>

    /// Eligibility check identifier (for example `elig_...`).
    public var id: ID
    /// Inquiry type echoed by Razorpay.
    public var inquiry: String?
    /// Amount evaluated in the smallest currency unit.
    public var amount: Int?
    /// Currency evaluated.
    public var currency: Currency?
    /// Customer details associated with the check.
    public var customer: EligibilityRequest.CustomerDetails?
    /// Eligible or ineligible payment instruments returned by Razorpay.
    public var instruments: [Instrument]

    public init(
        id: ID,
        inquiry: String? = nil,
        amount: Int? = nil,
        currency: Currency? = nil,
        customer: EligibilityRequest.CustomerDetails? = nil,
        instruments: [Instrument] = []
    ) {
        self.id = id
        self.inquiry = inquiry
        self.amount = amount
        self.currency = currency
        self.customer = customer
        self.instruments = instruments
    }

    /// A single payment instrument's eligibility status.
    public struct Instrument: Codable, Sendable, Equatable {
        public var method: String
        public var issuer: String?
        public var type: String?
        public var eligibility: InstrumentEligibility?

        public init(
            method: String,
            issuer: String? = nil,
            type: String? = nil,
            eligibility: InstrumentEligibility? = nil
        ) {
            self.method = method
            self.issuer = issuer
            self.type = type
            self.eligibility = eligibility
        }
    }

    /// Eligibility status details for an instrument.
    public struct InstrumentEligibility: Codable, Sendable, Equatable {
        public var status: String
        public var reason: String?

        public init(status: String, reason: String? = nil) {
            self.status = status
            self.reason = reason
        }
    }
}

#if compiler(>=6.0)
extension RazorpayClient.Customers {
    /// Checks customer eligibility for payment instruments (`POST /v1/customers/eligibility`).
    public func checkEligibility(
        _ request: EligibilityRequest,
        options: RequestOptions = .init()
    ) async throws(RazorpayError) -> EligibilityResult {
        guard request.amount > 0 else {
            throw RazorpayError.invalidRequest("eligibility amount must be positive")
        }
        return try await handler.perform(.POST, "/v1/customers/eligibility", body: request, options: options)
    }

    /// Fetches a previously created customer eligibility check (`GET /v1/customers/eligibility/{id}`).
    public func fetchEligibility(
        _ id: EligibilityResult.ID,
        options: RequestOptions = .init()
    ) async throws(RazorpayError) -> EligibilityResult {
        try await handler.perform(.GET, "/v1/customers/eligibility/\(id.pathComponent().get())", options: options)
    }
}
#else
extension RazorpayClient.Customers {
    /// Checks customer eligibility for payment instruments (`POST /v1/customers/eligibility`).
    public func checkEligibility(
        _ request: EligibilityRequest,
        options: RequestOptions = .init()
    ) async throws -> EligibilityResult {
        guard request.amount > 0 else {
            throw RazorpayError.invalidRequest("eligibility amount must be positive")
        }
        return try await handler.perform(.POST, "/v1/customers/eligibility", body: request, options: options)
    }

    /// Fetches a previously created customer eligibility check (`GET /v1/customers/eligibility/{id}`).
    public func fetchEligibility(
        _ id: EligibilityResult.ID,
        options: RequestOptions = .init()
    ) async throws -> EligibilityResult {
        try await handler.perform(.GET, "/v1/customers/eligibility/\(id.pathComponent().get())", options: options)
    }
}
#endif
