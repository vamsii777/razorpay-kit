import Foundation
import RazorpayCore
import RazorpayPayments

/// A Razorpay order. Create one before opening Checkout. See https://razorpay.com/docs/api/orders/.
public struct Order: Sendable, Hashable, Identifiable, Codable {
    public typealias ID = OrderID

    public let id: ID
    public let amount: Money
    public let amountPaid: Money
    public let amountDue: Money
    public let receipt: String?
    public let offerID: String?
    public let status: Status
    public let attempts: Int
    public let notes: Notes
    public let createdAt: Date

    public struct Status: RazorpayStringEnum {
        public let rawValue: String
        public init(rawValue: String) { self.rawValue = rawValue }
        public static let created: Self = "created"
        public static let attempted: Self = "attempted"
        public static let paid: Self = "paid"
    }

    /// Mandate and token authorisation options for recurring payment orders (eMandate, UPI Autopay, NACH, Card).
    /// See https://razorpay.com/docs/api/payments/recurring-payments/.
    public struct TokenOptions: Sendable, Hashable, Encodable {
        /// Maximum debit amount per charge, in minor units.
        public var maxAmount: Int?
        /// Unix timestamp when the token/mandate expires.
        public var expireAt: Date?
        /// Billing frequency for the mandate.
        public var frequency: Frequency?
        /// Authentication type for eMandate/NACH (e.g. `netbanking`, `debitcard`, `aadhaar`, `physical`).
        public var authType: AuthType?
        /// Bank account details for eMandate or NACH registration.
        public var bankAccount: BankAccount?
        /// NACH paper mandate options.
        public var nach: NACH?
        /// Day of the month/week for recurring debits.
        public var recurringValue: Int?
        /// Rule for when the recurring debit occurs relative to ``recurringValue``.
        public var recurringType: RecurringType?

        /// Mandate frequency. See https://razorpay.com/docs/api/payments/recurring-payments/.
        public struct Frequency: RazorpayStringEnum {
            public let rawValue: String
            public init(rawValue: String) { self.rawValue = rawValue }
            public static let asPresented: Self = "as_presented"
            public static let daily: Self = "daily"
            public static let weekly: Self = "weekly"
            public static let biMonthly: Self = "bimonthly"
            public static let monthly: Self = "monthly"
            public static let quarterly: Self = "quarterly"
            public static let halfYearly: Self = "half_yearly"
            public static let yearly: Self = "yearly"
            public static let oneTime: Self = "one_time"
        }

        /// Authentication type for eMandate / NACH orders. See https://razorpay.com/docs/api/payments/recurring-payments/.
        public struct AuthType: RazorpayStringEnum {
            public let rawValue: String
            public init(rawValue: String) { self.rawValue = rawValue }
            public static let netbanking: Self = "netbanking"
            public static let debitcard: Self = "debitcard"
            public static let aadhaar: Self = "aadhaar"
            public static let physical: Self = "physical"
        }

        /// Recurring debit timing rule. See https://razorpay.com/docs/api/payments/recurring-payments/.
        public struct RecurringType: RazorpayStringEnum {
            public let rawValue: String
            public init(rawValue: String) { self.rawValue = rawValue }
            public static let before: Self = "before"
            public static let on: Self = "on"
            public static let after: Self = "after"
        }

        /// Customer bank account details for eMandate/NACH registration.
        /// See https://razorpay.com/docs/api/payments/recurring-payments/emandate/.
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

        /// Paper NACH mandate configuration.
        /// See https://razorpay.com/docs/api/payments/recurring-payments/nach/.
        public struct NACH: Sendable, Hashable, Encodable {
            public var formReference1: String?
            public var formReference2: String?
            public var description: String?
            public var notes: Notes
            public var createForm: Bool?

            public init(formReference1: String? = nil, formReference2: String? = nil, description: String? = nil,
                        notes: Notes = [:], createForm: Bool? = nil) {
                self.formReference1 = formReference1
                self.formReference2 = formReference2
                self.description = description
                self.notes = notes
                self.createForm = createForm
            }

            enum CodingKeys: String, CodingKey {
                case formReference1 = "form_reference1", formReference2 = "form_reference2"
                case description, notes, createForm = "create_form"
            }

            public func encode(to encoder: any Encoder) throws {
                var c = encoder.container(keyedBy: CodingKeys.self)
                try c.encodeIfPresent(formReference1, forKey: .formReference1)
                try c.encodeIfPresent(formReference2, forKey: .formReference2)
                try c.encodeIfPresent(description, forKey: .description)
                if !notes.isEmpty { try c.encode(notes, forKey: .notes) }
                try c.encodeIfPresent(createForm, forKey: .createForm)
            }
        }

        public init(maxAmount: Int? = nil, expireAt: Date? = nil, frequency: Frequency? = nil, authType: AuthType? = nil,
                    bankAccount: BankAccount? = nil, nach: NACH? = nil, recurringValue: Int? = nil, recurringType: RecurringType? = nil) {
            self.maxAmount = maxAmount
            self.expireAt = expireAt
            self.frequency = frequency
            self.authType = authType
            self.bankAccount = bankAccount
            self.nach = nach
            self.recurringValue = recurringValue
            self.recurringType = recurringType
        }

        enum CodingKeys: String, CodingKey {
            case maxAmount = "max_amount", expireAt = "expire_at", frequency, authType = "auth_type"
            case bankAccount = "bank_account", nach
            case recurringValue = "recurring_value", recurringType = "recurring_type"
        }
    }

    /// Pre-debit notification request for `orders.notify(_:_:options:)`.
    /// See https://razorpay.com/docs/api/payments/recurring-payments/upi/create-authorization-transaction/#pre-debit-notification.
    public struct Notification: Sendable, Hashable, Encodable {
        /// Token ID to notify for the upcoming debit.
        public var tokenID: String?
        /// Earliest timestamp at which the debit may be attempted.
        public var paymentAfter: Date?

        public init(tokenID: String? = nil, paymentAfter: Date? = nil) {
            self.tokenID = tokenID
            self.paymentAfter = paymentAfter
        }

        enum CodingKeys: String, CodingKey {
            case tokenID = "token_id", paymentAfter = "payment_after"
        }
    }

    /// Response returned by `POST /v1/orders/{id}/notify`.
    /// See https://razorpay.com/docs/api/payments/recurring-payments/.
    public struct NotificationResult: Sendable, Hashable, Codable {
        public let id: String?
        public let orderID: Order.ID?
        public let tokenID: String?
        public let status: String?
        public let paymentAfter: Date?
        public let createdAt: Date?
        public let errorCode: String?
        public let errorDescription: String?

        enum CodingKeys: String, CodingKey {
            case id, orderID = "order_id", tokenID = "token_id", status
            case paymentAfter = "payment_after", createdAt = "created_at"
            case errorCode = "error_code", errorDescription = "error_description"
        }
    }

    /// The body for `orders.create(_:options:)`.
    public struct Create: Sendable, Hashable, Encodable {
        public var amount: Money
        public var receipt: String?
        public var notes: Notes
        public var partialPayment: Bool?
        /// Minimum first payment when ``partialPayment`` is `true`.
        public var firstPaymentMinAmount: Int?
        /// Payment method for recurring mandate orders (e.g. `.emandate`, `.upi`, `.nach`, `.card`).
        public var method: Payment.Method?
        /// Customer ID for recurring mandate / tokenised orders.
        public var customerID: CustomerID?
        /// Mandate and token authorisation options for recurring payment orders.
        public var token: TokenOptions?

        public init(amount: Money, receipt: String? = nil, notes: Notes = [:], partialPayment: Bool? = nil,
                    firstPaymentMinAmount: Int? = nil, method: Payment.Method? = nil,
                    customerID: CustomerID? = nil, token: TokenOptions? = nil) {
            self.amount = amount
            self.receipt = receipt
            self.notes = notes
            self.partialPayment = partialPayment
            self.firstPaymentMinAmount = firstPaymentMinAmount
            self.method = method
            self.customerID = customerID
            self.token = token
        }

        enum CodingKeys: String, CodingKey {
            case amount, currency, receipt, notes, method, token
            case partialPayment = "partial_payment", firstPaymentMinAmount = "first_payment_min_amount"
            case customerID = "customer_id"
        }

        public func encode(to encoder: any Encoder) throws {
            let validAmount = token != nil ? amount.amount >= 0 : amount.amount > 0
            guard validAmount else {
                throw EncodingError.invalidValue(amount, .init(codingPath: [CodingKeys.amount], debugDescription: "order amount must be positive"))
            }
            var c = encoder.container(keyedBy: CodingKeys.self)
            try c.encode(amount.amount, forKey: .amount)
            try c.encode(amount.currency, forKey: .currency)
            try c.encodeIfPresent(receipt, forKey: .receipt)
            if !notes.isEmpty { try c.encode(notes, forKey: .notes) }
            try c.encodeIfPresent(partialPayment, forKey: .partialPayment)
            try c.encodeIfPresent(firstPaymentMinAmount, forKey: .firstPaymentMinAmount)
            try c.encodeIfPresent(method, forKey: .method)
            try c.encodeIfPresent(customerID, forKey: .customerID)
            try c.encodeIfPresent(token, forKey: .token)
        }
    }

    enum CodingKeys: String, CodingKey {
        case id, amount, currency, receipt, status, attempts, notes
        case amountPaid = "amount_paid", amountDue = "amount_due", offerID = "offer_id", createdAt = "created_at"
    }

    public init(from decoder: any Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        let currency = try c.decode(Currency.self, forKey: .currency)
        id = try c.decode(ID.self, forKey: .id)
        amount = try c.decodeMoney(.amount, currency: currency)
        amountPaid = try c.decodeMoneyIfPresent(.amountPaid, currency: currency) ?? Money(amount: 0, currency: currency)
        amountDue = try c.decodeMoneyIfPresent(.amountDue, currency: currency) ?? Money(amount: amount.amount - amountPaid.amount, currency: currency)
        receipt = try c.decodeIfPresent(String.self, forKey: .receipt)
        offerID = try c.decodeIfPresent(String.self, forKey: .offerID)
        status = try c.decode(Status.self, forKey: .status)
        attempts = try c.decodeIfPresent(Int.self, forKey: .attempts) ?? 0
        notes = try NotesCoding.decode(c, .notes)
        createdAt = try c.decode(Date.self, forKey: .createdAt)
    }
}

extension Order: WebhookEntity { public static var payloadKey: String { "order" } }

extension RazorpayWebhook.Name {
    public static let orderPaid: Self = "order.paid"
    public static let orderNotificationDelivered: Self = "order.notification.delivered"
    public static let orderNotificationFailed: Self = "order.notification.failed"
}

extension Order {
    /// Encodes Razorpay's wire shape, so a decoded order round-trips.
    public func encode(to encoder: any Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(id, forKey: .id)
        try c.encodeMoney(amount, .amount)
        try c.encode(amount.currency, forKey: .currency)
        try c.encodeMoney(amountPaid, .amountPaid)
        try c.encodeMoney(amountDue, .amountDue)
        try c.encodeIfPresent(receipt, forKey: .receipt)
        try c.encodeIfPresent(offerID, forKey: .offerID)
        try c.encode(status, forKey: .status)
        try c.encode(attempts, forKey: .attempts)
        try c.encode(notes, forKey: .notes)
        try c.encode(createdAt, forKey: .createdAt)
    }
}
