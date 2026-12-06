import Foundation
import NIOHTTP1
import RazorpayCore

extension RazorpayClient {
    /// Payment dispute endpoints (list, fetch, accept, contest).
    /// See https://razorpay.com/docs/api/disputes/.
    public var disputes: Disputes { Disputes(handler: handler) }

    /// Payment dispute endpoints (list, fetch, accept, contest).
    /// See https://razorpay.com/docs/api/disputes/.
    public struct Disputes: Sendable {
        package let handler: RazorpayAPIHandler
        package init(handler: RazorpayAPIHandler) { self.handler = handler }
    }
}

#if compiler(>=6.0)
extension RazorpayClient.Disputes {
    /// Lists disputes (`GET /v1/disputes`).
    /// See https://razorpay.com/docs/api/disputes/#fetch-all-disputes.
    public func list(_ list: ListOptions = .init(), options: RequestOptions = .init()) -> RazorpayList<Dispute> {
        RazorpayList(handler: handler, path: "/v1/disputes", options: list, request: options)
    }

    /// Fetches a dispute by ID (`GET /v1/disputes/{id}`).
    /// See https://razorpay.com/docs/api/disputes/#fetch-a-dispute-with-id.
    public func fetch(_ id: Dispute.ID, options: RequestOptions = .init()) async throws(RazorpayError) -> Dispute {
        try await handler.perform(.GET, "/v1/disputes/\(id.pathComponent().get())", options: options)
    }

    /// Accepts a dispute (`POST /v1/disputes/{id}/accept`).
    /// See https://razorpay.com/docs/api/disputes/#accept-a-dispute.
    public func accept(_ id: Dispute.ID, options: RequestOptions = .init()) async throws(RazorpayError) -> Dispute {
        try await handler.perform(.POST, "/v1/disputes/\(id.pathComponent().get())/accept", options: options)
    }

    /// Contests a dispute with evidence (`PATCH /v1/disputes/{id}/contest`).
    /// See https://razorpay.com/docs/api/disputes/#contest-a-dispute.
    public func contest(_ id: Dispute.ID, evidence: Dispute.Evidence, options: RequestOptions = .init()) async throws(RazorpayError) -> Dispute {
        try await handler.perform(.PATCH, "/v1/disputes/\(id.pathComponent().get())/contest", body: evidence, options: options)
    }
}
#else
extension RazorpayClient.Disputes {
    /// Lists disputes (`GET /v1/disputes`).
    /// See https://razorpay.com/docs/api/disputes/#fetch-all-disputes.
    public func list(_ list: ListOptions = .init(), options: RequestOptions = .init()) -> RazorpayList<Dispute> {
        RazorpayList(handler: handler, path: "/v1/disputes", options: list, request: options)
    }

    /// Fetches a dispute by ID (`GET /v1/disputes/{id}`).
    /// See https://razorpay.com/docs/api/disputes/#fetch-a-dispute-with-id.
    public func fetch(_ id: Dispute.ID, options: RequestOptions = .init()) async throws -> Dispute {
        try await handler.perform(.GET, "/v1/disputes/\(id.pathComponent().get())", options: options)
    }

    /// Accepts a dispute (`POST /v1/disputes/{id}/accept`).
    /// See https://razorpay.com/docs/api/disputes/#accept-a-dispute.
    public func accept(_ id: Dispute.ID, options: RequestOptions = .init()) async throws -> Dispute {
        try await handler.perform(.POST, "/v1/disputes/\(id.pathComponent().get())/accept", options: options)
    }

    /// Contests a dispute with evidence (`PATCH /v1/disputes/{id}/contest`).
    /// See https://razorpay.com/docs/api/disputes/#contest-a-dispute.
    public func contest(_ id: Dispute.ID, evidence: Dispute.Evidence, options: RequestOptions = .init()) async throws -> Dispute {
        try await handler.perform(.PATCH, "/v1/disputes/\(id.pathComponent().get())/contest", body: evidence, options: options)
    }
}
#endif
