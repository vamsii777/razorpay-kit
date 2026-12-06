import Foundation
import RazorpayCore

/// A Razorpay Subscription Registration / Auth Link used to register recurring mandates (eMandate, UPI Autopay, NACH, Card) via a hosted link.
/// See https://razorpay.com/docs/api/payments/recurring-payments/auth-links/.
public struct AuthLink: Sendable, Hashable, Identifiable, Codable {
    public typealias ID = RazorpayID<AuthLink>

    public let id: ID
    public let receipt: String?
    public let customerID: CustomerID?
    public let orderID: OrderID?
    public let status: Status
    public let shortURL: String?
    public let amount: Money
    public let amountPaid: Money
    public let amountDue: Money
    public let description: String?
    public let expireBy: Date?
    public let notes: Notes
    public let createdAt: Date

    /// Auth link lifecycle status. See https://razorpay.com/docs/api/payments/recurring-payments/auth-links/.
    public struct Status: RazorpayStringEnum {
        public let rawValue: String
        public init(rawValue: String) { self.rawValue = rawValue }
        public static let draft: Self = "draft"
        public static let issued: Self = "issued"
        public static let partiallyPaid: Self = "partially_paid"
        public static let paid: Self = "paid"
        public static let cancelled: Self = "cancelled"
        public static let expired: Self = "expired"
        public static let deleted: Self = "deleted"
    }

    /// Request body for `subscriptions.createAuthLink(_:options:)` (`POST /v1/subscription_registration/auth_links`).
    /// See https://razorpay.com/docs/api/payments/recurring-payments/auth-links/create/.
    public struct Create: Sendable, Hashable, Encodable {
        public var customer: Customer
        public var type: String
        public var amount: Money
        public var description: String?
        public var subscriptionRegistration: Registration
        public var receipt: String?
        public var emailNotify: Bool?
        public var smsNotify: Bool?
        public var expireBy: Date?
        public var notes: Notes

        /// Customer details for the auth link.
        public struct Customer: Sendable, Hashable, Encodable {
            public var name: String?
            public var email: String?
            public var contact: String?

            public init(name: String? = nil, email: String? = nil, contact: String? = nil) {
                self.name = name
                self.email = email
                self.contact = contact
            }
        }

        /// Mandate registration parameters for the auth link.
        public struct Registration: Sendable, Hashable, Encodable {
            /// Payment method (`emandate`, `upi`, `nach`, `card`).
            public var method: Method
            public var maxAmount: Int?
            public var expireAt: Date?
            public var authType: String?
            public var frequency: String?
            public var recurringValue: Int?
            public var recurringType: String?
            public var bankAccount: BankAccount?
            public var nach: NACH?

            /// Mandate payment method. See https://razorpay.com/docs/api/payments/recurring-payments/auth-links/create/.
            public struct Method: RazorpayStringEnum {
                public let rawValue: String
                public init(rawValue: String) { self.rawValue = rawValue }
                public static let emandate: Self = "emandate"
                public static let upi: Self = "upi"
                public static let nach: Self = "nach"
                public static let card: Self = "card"
            }

            /// Customer bank account details for eMandate/NACH registration.
            public struct BankAccount: Sendable, Hashable, Encodable {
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

            /// NACH paper mandate options.
            public struct NACH: Sendable, Hashable, Encodable {
                public var formReference1: String?
                public var formReference2: String?
                public var description: String?
                public var createForm: Bool?

                public init(formReference1: String? = nil, formReference2: String? = nil, description: String? = nil, createForm: Bool? = nil) {
                    self.formReference1 = formReference1
                    self.formReference2 = formReference2
                    self.description = description
                    self.createForm = createForm
                }

                enum CodingKeys: String, CodingKey {
                    case formReference1 = "form_reference1", formReference2 = "form_reference2"
                    case description, createForm = "create_form"
                }
            }

            public init(method: Method, maxAmount: Int? = nil, expireAt: Date? = nil, authType: String? = nil,
                        frequency: String? = nil, recurringValue: Int? = nil, recurringType: String? = nil,
                        bankAccount: BankAccount? = nil, nach: NACH? = nil) {
                self.method = method
                self.maxAmount = maxAmount
                self.expireAt = expireAt
                self.authType = authType
                self.frequency = frequency
                self.recurringValue = recurringValue
                self.recurringType = recurringType
                self.bankAccount = bankAccount
                self.nach = nach
            }

            enum CodingKeys: String, CodingKey {
                case method, maxAmount = "max_amount", expireAt = "expire_at", authType = "auth_type"
                case frequency, recurringValue = "recurring_value", recurringType = "recurring_type"
                case bankAccount = "bank_account", nach
            }
        }

        public init(customer: Customer, amount: Money, subscriptionRegistration: Registration,
                    type: String = "link", description: String? = nil, receipt: String? = nil,
                    emailNotify: Bool? = nil, smsNotify: Bool? = nil, expireBy: Date? = nil, notes: Notes = [:]) {
            self.customer = customer
            self.type = type
            self.amount = amount
            self.description = description
            self.subscriptionRegistration = subscriptionRegistration
            self.receipt = receipt
            self.emailNotify = emailNotify
            self.smsNotify = smsNotify
            self.expireBy = expireBy
            self.notes = notes
        }

        enum CodingKeys: String, CodingKey {
            case customer, type, amount, currency, description, receipt, notes
            case subscriptionRegistration = "subscription_registration"
            case emailNotify = "email_notify", smsNotify = "sms_notify", expireBy = "expire_by"
        }

        public func encode(to encoder: any Encoder) throws {
            var c = encoder.container(keyedBy: CodingKeys.self)
            try c.encode(customer, forKey: .customer)
            try c.encode(type, forKey: .type)
            try c.encode(amount.amount, forKey: .amount)
            try c.encode(amount.currency, forKey: .currency)
            try c.encodeIfPresent(description, forKey: .description)
            try c.encode(subscriptionRegistration, forKey: .subscriptionRegistration)
            try c.encodeIfPresent(receipt, forKey: .receipt)
            try c.encodeIfPresent(emailNotify, forKey: .emailNotify)
            try c.encodeIfPresent(smsNotify, forKey: .smsNotify)
            try c.encodeIfPresent(expireBy, forKey: .expireBy)
            if !notes.isEmpty { try c.encode(notes, forKey: .notes) }
        }
    }

    enum CodingKeys: String, CodingKey {
        case id, receipt, status, amount, currency, description, notes
        case customerID = "customer_id", orderID = "order_id", shortURL = "short_url"
        case amountPaid = "amount_paid", amountDue = "amount_due"
        case expireBy = "expire_by", createdAt = "created_at"
    }

    public init(from decoder: any Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        let currency = try c.decode(Currency.self, forKey: .currency)
        id = try c.decode(ID.self, forKey: .id)
        receipt = try c.decodeIfPresent(String.self, forKey: .receipt)
        customerID = try c.decodeIfPresent(CustomerID.self, forKey: .customerID)
        orderID = try c.decodeIfPresent(OrderID.self, forKey: .orderID)
        status = try c.decode(Status.self, forKey: .status)
        shortURL = try c.decodeIfPresent(String.self, forKey: .shortURL)
        amount = try c.decodeMoney(.amount, currency: currency)
        amountPaid = try c.decodeMoneyIfPresent(.amountPaid, currency: currency) ?? Money(amount: 0, currency: currency)
        amountDue = try c.decodeMoneyIfPresent(.amountDue, currency: currency) ?? Money(amount: amount.amount - amountPaid.amount, currency: currency)
        description = try c.decodeIfPresent(String.self, forKey: .description)
        expireBy = try c.decodeIfPresent(Date.self, forKey: .expireBy)
        notes = try NotesCoding.decode(c, .notes)
        createdAt = try c.decode(Date.self, forKey: .createdAt)
    }

    public func encode(to encoder: any Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(id, forKey: .id)
        try c.encodeIfPresent(receipt, forKey: .receipt)
        try c.encodeIfPresent(customerID, forKey: .customerID)
        try c.encodeIfPresent(orderID, forKey: .orderID)
        try c.encode(status, forKey: .status)
        try c.encodeIfPresent(shortURL, forKey: .shortURL)
        try c.encodeMoney(amount, .amount)
        try c.encode(amount.currency, forKey: .currency)
        try c.encodeMoney(amountPaid, .amountPaid)
        try c.encodeMoney(amountDue, .amountDue)
        try c.encodeIfPresent(description, forKey: .description)
        try c.encodeIfPresent(expireBy, forKey: .expireBy)
        try c.encode(notes, forKey: .notes)
        try c.encode(createdAt, forKey: .createdAt)
    }
}
