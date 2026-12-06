import Foundation
import RazorpayCore
import RazorpayDocuments
import RazorpayPayments

/// A payment dispute (chargeback, retrieval, or fraud claim).
/// See https://razorpay.com/docs/api/disputes/.
public struct Dispute: Sendable, Codable, Hashable, Identifiable, WebhookEntity {
    public static let payloadKey = "dispute"

    /// A dispute ID (`disp_…`).
    public typealias ID = RazorpayID<Self>

    /// The lifecycle status of a dispute. Open: unknown server values are preserved in ``rawValue``.
    /// See https://razorpay.com/docs/api/disputes/.
    public struct Status: RazorpayStringEnum {
        public let rawValue: String
        public init(rawValue: String) { self.rawValue = rawValue }

        /// Dispute is open and awaiting merchant action.
        public static let open = Self(rawValue: "open")
        /// Evidence has been submitted and is under review.
        public static let underReview = Self(rawValue: "under_review")
        /// Dispute was resolved in the merchant's favour.
        public static let won = Self(rawValue: "won")
        /// Dispute was resolved in the customer's favour.
        public static let lost = Self(rawValue: "lost")
        /// Dispute is closed.
        public static let closed = Self(rawValue: "closed")
    }

    /// The dispute phase. Open: unknown server values are preserved in ``rawValue``.
    /// See https://razorpay.com/docs/api/disputes/.
    public struct Phase: RazorpayStringEnum {
        public let rawValue: String
        public init(rawValue: String) { self.rawValue = rawValue }

        public static let chargeback = Self(rawValue: "chargeback")
        public static let retrieval = Self(rawValue: "retrieval")
        public static let preArbitration = Self(rawValue: "pre_arbitration")
        public static let arbitration = Self(rawValue: "arbitration")
        public static let fraud = Self(rawValue: "fraud")
    }

    /// The reason code for a dispute. Open: unknown server values are preserved in ``rawValue``.
    /// See https://razorpay.com/docs/api/disputes/.
    public struct ReasonCode: RazorpayStringEnum {
        public let rawValue: String
        public init(rawValue: String) { self.rawValue = rawValue }

        public static let goodsOrServicesNotProvided = Self(rawValue: "goods_or_services_not_provided")
        public static let goodsOrServicesNotAsDescribed = Self(rawValue: "goods_or_services_not_as_described")
        public static let duplicate = Self(rawValue: "duplicate")
        public static let fraudulent = Self(rawValue: "fraudulent")
        public static let creditNotProcessed = Self(rawValue: "credit_not_processed")
        public static let cancelledRecurringTransaction = Self(rawValue: "cancelled_recurring_transaction")
        public static let general = Self(rawValue: "general")
    }

    /// Evidence submitted (or saved as draft) when contesting a dispute.
    /// See https://razorpay.com/docs/api/disputes/#contest-a-dispute.
    public struct Evidence: Sendable, Codable, Hashable {
        /// Whether to save the evidence as a draft or submit it for review.
        /// See https://razorpay.com/docs/api/disputes/#contest-a-dispute.
        public struct Action: RazorpayStringEnum {
            public let rawValue: String
            public init(rawValue: String) { self.rawValue = rawValue }

            /// Save evidence as a draft without submitting.
            public static let draft = Self(rawValue: "draft")
            /// Submit evidence for review.
            public static let submit = Self(rawValue: "submit")
        }

        /// Additional custom evidence document group.
        /// See https://razorpay.com/docs/api/disputes/#contest-a-dispute.
        public struct Other: Sendable, Codable, Hashable {
            /// Custom evidence type label.
            public var type: String
            /// Uploaded document IDs (`doc_…`) supporting this evidence type.
            public var documentIDs: [Document.ID]

            /// Creates a custom evidence group.
            public init(type: String, documentIDs: [Document.ID]) {
                self.type = type
                self.documentIDs = documentIDs
            }

            private enum CodingKeys: String, CodingKey {
                case type
                case documentIDs = "document_ids"
            }
        }

        /// Disputed amount being contested, in the smallest currency unit.
        public var amount: Int?
        /// Summary explanation of the evidence.
        public var summary: String?
        /// Shipping proof document IDs.
        public var shippingProof: [Document.ID]?
        /// Billing proof document IDs.
        public var billingProof: [Document.ID]?
        /// Cancellation proof document IDs.
        public var cancellationProof: [Document.ID]?
        /// Customer communication document IDs.
        public var customerCommunication: [Document.ID]?
        /// Proof of service document IDs.
        public var proofOfService: [Document.ID]?
        /// Explanation letter document IDs.
        public var explanationLetter: [Document.ID]?
        /// Refund confirmation document IDs.
        public var refundConfirmation: [Document.ID]?
        /// Access activity log document IDs.
        public var accessActivityLog: [Document.ID]?
        /// Refund and cancellation policy document IDs.
        public var refundCancellationPolicy: [Document.ID]?
        /// Terms and conditions document IDs.
        public var termAndConditions: [Document.ID]?
        /// Additional custom evidence document groups.
        public var others: [Other]?
        /// Action to take (`draft` or `submit`).
        public var action: Action?
        /// Timestamp when the evidence was submitted, if returned by Razorpay.
        public var submittedAt: Date?

        /// Creates a dispute evidence payload.
        public init(
            amount: Int? = nil,
            summary: String? = nil,
            shippingProof: [Document.ID]? = nil,
            billingProof: [Document.ID]? = nil,
            cancellationProof: [Document.ID]? = nil,
            customerCommunication: [Document.ID]? = nil,
            proofOfService: [Document.ID]? = nil,
            explanationLetter: [Document.ID]? = nil,
            refundConfirmation: [Document.ID]? = nil,
            accessActivityLog: [Document.ID]? = nil,
            refundCancellationPolicy: [Document.ID]? = nil,
            termAndConditions: [Document.ID]? = nil,
            others: [Other]? = nil,
            action: Action? = nil,
            submittedAt: Date? = nil
        ) {
            self.amount = amount
            self.summary = summary
            self.shippingProof = shippingProof
            self.billingProof = billingProof
            self.cancellationProof = cancellationProof
            self.customerCommunication = customerCommunication
            self.proofOfService = proofOfService
            self.explanationLetter = explanationLetter
            self.refundConfirmation = refundConfirmation
            self.accessActivityLog = accessActivityLog
            self.refundCancellationPolicy = refundCancellationPolicy
            self.termAndConditions = termAndConditions
            self.others = others
            self.action = action
            self.submittedAt = submittedAt
        }

        private enum CodingKeys: String, CodingKey {
            case amount, summary, others, action
            case shippingProof = "shipping_proof"
            case billingProof = "billing_proof"
            case cancellationProof = "cancellation_proof"
            case customerCommunication = "customer_communication"
            case proofOfService = "proof_of_service"
            case explanationLetter = "explanation_letter"
            case refundConfirmation = "refund_confirmation"
            case accessActivityLog = "access_activity_log"
            case refundCancellationPolicy = "refund_cancellation_policy"
            case termAndConditions = "term_and_conditions"
            case submittedAt = "submitted_at"
        }
    }

    /// Unique identifier of the dispute (`disp_…`).
    public let id: ID
    /// Entity type, typically `"dispute"`.
    public let entity: String?
    /// The disputed payment ID (`pay_…`).
    public let paymentID: Payment.ID?
    /// Disputed amount in the smallest currency unit.
    public let amount: Int
    /// Three-letter ISO currency code.
    public let currency: Currency
    /// Amount deducted from the merchant's balance, if any.
    public let amountDeducted: Int?
    /// Reason code for the dispute.
    public let reasonCode: ReasonCode?
    /// Deadline by which the merchant must respond.
    public let respondBy: Date?
    /// Current status of the dispute.
    public let status: Status
    /// Current phase of the dispute.
    public let phase: Phase?
    /// Evidence attached to the dispute, if any.
    public let evidence: Evidence?
    /// Additional comments on the dispute, if any.
    public let comments: String?
    /// Timestamp when the dispute was created.
    public let createdAt: Date?

    private enum CodingKeys: String, CodingKey {
        case id, entity, amount, currency, status, phase, evidence, comments
        case paymentID = "payment_id"
        case amountDeducted = "amount_deducted"
        case reasonCode = "reason_code"
        case respondBy = "respond_by"
        case createdAt = "created_at"
    }
}

extension RazorpayWebhook.Name {
    /// `payment.dispute.created` webhook event. See https://razorpay.com/docs/webhooks/payloads/disputes/.
    public static let paymentDisputeCreated = Self(rawValue: "payment.dispute.created")
    /// `payment.dispute.won` webhook event. See https://razorpay.com/docs/webhooks/payloads/disputes/.
    public static let paymentDisputeWon = Self(rawValue: "payment.dispute.won")
    /// `payment.dispute.lost` webhook event. See https://razorpay.com/docs/webhooks/payloads/disputes/.
    public static let paymentDisputeLost = Self(rawValue: "payment.dispute.lost")
    /// `payment.dispute.closed` webhook event. See https://razorpay.com/docs/webhooks/payloads/disputes/.
    public static let paymentDisputeClosed = Self(rawValue: "payment.dispute.closed")
    /// `payment.dispute.under_review` webhook event. See https://razorpay.com/docs/webhooks/payloads/disputes/.
    public static let paymentDisputeUnderReview = Self(rawValue: "payment.dispute.under_review")
    /// `payment.dispute.action_required` webhook event. See https://razorpay.com/docs/webhooks/payloads/disputes/.
    public static let paymentDisputeActionRequired = Self(rawValue: "payment.dispute.action_required")
}
