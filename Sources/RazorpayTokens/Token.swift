import Foundation
import RazorpayCore
import RazorpayPayments

/// A saved payment method (card, UPI or eMandate) for a customer. See https://razorpay.com/docs/api/payments/tokens/.
public struct Token: Sendable, Hashable, Identifiable, Codable {
    public typealias ID = RazorpayID<Token>

    public let id: ID
    /// The token value to pass as `token` in recurring payments.
    public let token: String?
    public let method: Payment.Method?
    public let bank: String?
    public let wallet: String?
    public let card: CardInfo?
    public let vpa: VPA?
    public let recurring: Bool
    public let recurringDetails: RecurringDetails?
    public let authType: String?
    public let mrn: String?
    /// Maximum debit per charge, in minor units, for eMandate/UPI AutoPay tokens.
    public let maxAmount: Int?
    public let status: Status?
    public let compliantWithTokenisationGuidelines: Bool?
    public let dccEnabled: Bool
    public let notes: Notes
    public let usedAt: Date?
    public let createdAt: Date
    public let expiredAt: Date?

    public struct Status: RazorpayStringEnum {
        public let rawValue: String
        public init(rawValue: String) { self.rawValue = rawValue }
        public static let initiated: Self = "initiated"
        public static let active: Self = "active"
        public static let suspended: Self = "suspended"
        public static let deactivated: Self = "deactivated"
        public static let failed: Self = "failed"
    }

    /// The card behind a card token. Tokens never carry a card ID, so this isn't a `Card`.
    public struct CardInfo: Sendable, Hashable, Codable {
        public let name: String?
        public let last4: String?
        public let network: Card.Network?
        public let type: Card.Kind?
        public let issuer: String?
        public let international: Bool?
        public let emi: Bool?
        public let subType: String?
        public let expiryMonth: Int?
        public let expiryYear: Int?
        /// Supported flows, for example `["otp": true, "recurring": true]`.
        public let flows: [String: Bool]

        enum CodingKeys: String, CodingKey {
            case name, last4, network, type, issuer, international, emi, flows
            case subType = "sub_type", expiryMonth = "expiry_month", expiryYear = "expiry_year"
        }

        public init(from decoder: any Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            name = try c.decodeIfPresent(String.self, forKey: .name)
            last4 = try c.decodeIfPresent(String.self, forKey: .last4)
            network = try c.decodeIfPresent(Card.Network.self, forKey: .network)
            type = try c.decodeIfPresent(Card.Kind.self, forKey: .type)
            issuer = try c.decodeIfPresent(String.self, forKey: .issuer)
            international = try c.decodeFlagIfPresent(.international)
            emi = try c.decodeFlagIfPresent(.emi)
            subType = try c.decodeIfPresent(String.self, forKey: .subType)
            // Razorpay sends expiry as a number or a string.
            expiryMonth = try Self.int(c, .expiryMonth)
            expiryYear = try Self.int(c, .expiryYear)
            flows = (try? c.decodeIfPresent([String: Bool].self, forKey: .flows)) ?? [:]
        }

        static func int(_ c: KeyedDecodingContainer<CodingKeys>, _ k: CodingKeys) throws -> Int? {
            if let i = try? c.decodeIfPresent(Int.self, forKey: k) { return i }
            return try c.decodeIfPresent(String.self, forKey: k).flatMap { Int($0) }
        }
    }

    public struct VPA: Sendable, Hashable, Codable {
        public let username: String?
        public let handle: String?
        public let name: String?
    }

    public struct RecurringDetails: Sendable, Hashable, Codable {
        public let status: Status?
        public let failureReason: String?

        public struct Status: RazorpayStringEnum {
            public let rawValue: String
            public init(rawValue: String) { self.rawValue = rawValue }
            public static let initiated: Self = "initiated"
            public static let confirmed: Self = "confirmed"
            public static let rejected: Self = "rejected"
            public static let cancelled: Self = "cancelled"
            public static let paused: Self = "paused"
        }

        enum CodingKeys: String, CodingKey { case status, failureReason = "failure_reason" }
    }

    enum CodingKeys: String, CodingKey {
        case id, token, method, bank, wallet, card, vpa, recurring, mrn, status, notes
        case recurringDetails = "recurring_details", authType = "auth_type", maxAmount = "max_amount"
        case compliantWithTokenisationGuidelines = "compliant_with_tokenisation_guidelines"
        case dccEnabled = "dcc_enabled", usedAt = "used_at", createdAt = "created_at", expiredAt = "expired_at"
    }

    public init(from decoder: any Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(ID.self, forKey: .id)
        token = try c.decodeIfPresent(String.self, forKey: .token)
        method = try c.decodeIfPresent(Payment.Method.self, forKey: .method)
        bank = try c.decodeIfPresent(String.self, forKey: .bank)
        wallet = try c.decodeIfPresent(String.self, forKey: .wallet)
        card = try c.decodeIfPresent(CardInfo.self, forKey: .card)
        vpa = try c.decodeIfPresent(VPA.self, forKey: .vpa)
        recurring = try c.decodeFlagIfPresent(.recurring) ?? false
        recurringDetails = try c.decodeIfPresent(RecurringDetails.self, forKey: .recurringDetails)
        authType = try c.decodeIfPresent(String.self, forKey: .authType)
        mrn = try c.decodeIfPresent(String.self, forKey: .mrn)
        maxAmount = try c.decodeIfPresent(Int.self, forKey: .maxAmount)
        status = try c.decodeIfPresent(Status.self, forKey: .status)
        compliantWithTokenisationGuidelines = try c.decodeFlagIfPresent(.compliantWithTokenisationGuidelines)
        dccEnabled = try c.decodeFlagIfPresent(.dccEnabled) ?? false
        notes = try NotesCoding.decode(c, .notes)
        usedAt = try c.decodeIfPresent(Date.self, forKey: .usedAt)
        createdAt = try c.decode(Date.self, forKey: .createdAt)
        expiredAt = try c.decodeIfPresent(Date.self, forKey: .expiredAt)
    }
}

extension Token: WebhookEntity { public static var payloadKey: String { "token" } }

extension RazorpayWebhook.Name {
    public static let tokenConfirmed: Self = "token.confirmed"
    public static let tokenRejected: Self = "token.rejected"
    public static let tokenPaused: Self = "token.paused"
    public static let tokenCancelled: Self = "token.cancelled"
}

/// `{"deleted": true}`.
public struct DeletionResult: Sendable, Hashable, Codable {
    public let deleted: Bool
    public init(deleted: Bool) { self.deleted = deleted }
}

extension Token {
    /// Request body for `tokens.create(_:options:)` (`POST /v1/tokens`).
    /// See https://razorpay.com/docs/api/payments/tokens/create-token/.
    public struct Create: Sendable, Hashable, Encodable {
        public var customerID: CustomerID?
        public var method: Payment.Method
        public var card: CardInput?
        public var vpa: VPAInput?
        public var bankAccount: BankAccountInput?
        public var authType: String?
        public var maxAmount: Int?
        public var expireAt: Date?
        public var frequency: String?
        public var notes: Notes

        /// Card details for card tokenisation.
        public struct CardInput: Sendable, Hashable, Encodable {
            public var number: String
            public var expiryMonth: Int
            public var expiryYear: Int
            public var cvv: String?
            public var name: String?

            public init(number: String, expiryMonth: Int, expiryYear: Int, cvv: String? = nil, name: String? = nil) {
                self.number = number
                self.expiryMonth = expiryMonth
                self.expiryYear = expiryYear
                self.cvv = cvv
                self.name = name
            }

            enum CodingKeys: String, CodingKey {
                case number, expiryMonth = "expiry_month", expiryYear = "expiry_year", cvv, name
            }
        }

        /// VPA details for UPI token creation.
        public struct VPAInput: Sendable, Hashable, Encodable {
            public var username: String
            public var handle: String
            public var name: String?

            public init(username: String, handle: String, name: String? = nil) {
                self.username = username
                self.handle = handle
                self.name = name
            }
        }

        /// Bank account details for eMandate/NACH token creation.
        public struct BankAccountInput: Sendable, Hashable, Encodable {
            public var beneficiaryName: String?
            public var accountNumber: String?
            public var accountType: String?
            public var ifscCode: String?

            public init(beneficiaryName: String? = nil, accountNumber: String? = nil, accountType: String? = nil, ifscCode: String? = nil) {
                self.beneficiaryName = beneficiaryName
                self.accountNumber = accountNumber
                self.accountType = accountType
                self.ifscCode = ifscCode
            }

            enum CodingKeys: String, CodingKey {
                case beneficiaryName = "beneficiary_name", accountNumber = "account_number"
                case accountType = "account_type", ifscCode = "ifsc_code"
            }
        }

        public init(customerID: CustomerID? = nil, method: Payment.Method, card: CardInput? = nil,
                    vpa: VPAInput? = nil, bankAccount: BankAccountInput? = nil, authType: String? = nil,
                    maxAmount: Int? = nil, expireAt: Date? = nil, frequency: String? = nil, notes: Notes = [:]) {
            self.customerID = customerID
            self.method = method
            self.card = card
            self.vpa = vpa
            self.bankAccount = bankAccount
            self.authType = authType
            self.maxAmount = maxAmount
            self.expireAt = expireAt
            self.frequency = frequency
            self.notes = notes
        }

        enum CodingKeys: String, CodingKey {
            case customerID = "customer_id", method, card, vpa, bankAccount = "bank_account"
            case authType = "auth_type", maxAmount = "max_amount", expireAt = "expire_at", frequency, notes
        }

        public func encode(to encoder: any Encoder) throws {
            var c = encoder.container(keyedBy: CodingKeys.self)
            try c.encodeIfPresent(customerID, forKey: .customerID)
            try c.encode(method, forKey: .method)
            try c.encodeIfPresent(card, forKey: .card)
            try c.encodeIfPresent(vpa, forKey: .vpa)
            try c.encodeIfPresent(bankAccount, forKey: .bankAccount)
            try c.encodeIfPresent(authType, forKey: .authType)
            try c.encodeIfPresent(maxAmount, forKey: .maxAmount)
            try c.encodeIfPresent(expireAt, forKey: .expireAt)
            try c.encodeIfPresent(frequency, forKey: .frequency)
            if !notes.isEmpty { try c.encode(notes, forKey: .notes) }
        }
    }

    /// Request body for `tokens.transactionalData(_:options:)` (`POST /v1/tokens/service_provider_tokens/token_transactional_data`).
    /// See https://razorpay.com/docs/api/payments/tokens/fetch-token-transactional-data/.
    public struct TransactionalDataRequest: Sendable, Hashable, Encodable {
        public var token: String
        public var amount: Int?
        public var currency: Currency?
        public var recurring: Bool?

        public init(token: String, amount: Int? = nil, currency: Currency? = nil, recurring: Bool? = nil) {
            self.token = token
            self.amount = amount
            self.currency = currency
            self.recurring = recurring
        }
    }

    /// Cryptogram and network token transactional data returned by `POST /v1/tokens/service_provider_tokens/token_transactional_data`.
    /// See https://razorpay.com/docs/api/payments/tokens/fetch-token-transactional-data/.
    public struct TransactionalData: Sendable, Hashable, Codable {
        public let id: String?
        public let token: String?
        public let method: Payment.Method?
        public let tokenIIN: String?
        public let cryptogram: String?
        public let eci: String?
        public let cvv: String?
        public let tokenExpiryMonth: String?
        public let tokenExpiryYear: String?
        public let provider: String?
        public let status: Status?

        enum CodingKeys: String, CodingKey {
            case id, token, method, tokenIIN = "token_iin", cryptogram, eci, cvv
            case tokenExpiryMonth = "token_expiry_month", tokenExpiryYear = "token_expiry_year"
            case provider, status
        }
    }
}
