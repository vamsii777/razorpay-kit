import Foundation
import RazorpayCore

private struct TokenValueBody: Encodable, Sendable {
    let token: String
}

#if compiler(>=6.0)
extension RazorpayClient.Tokens {
    /// Creates a new token (card tokenisation, UPI, or eMandate).
    /// See https://razorpay.com/docs/api/payments/tokens/create-token/.
    public func create(_ token: Token.Create, options: RequestOptions = .init()) async throws(RazorpayError) -> Token {
        try await handler.perform(.POST, "/v1/tokens", body: token, options: options)
    }

    /// Lists a customer's saved tokens. The endpoint isn't paginated.
    public func list(for customer: CustomerID, options: RequestOptions = .init()) async throws(RazorpayError) -> [Token] {
        let page: RazorpayCollection<Token> = try await handler.perform(.GET, "/v1/customers/\(customer.pathComponent().get())/tokens", options: options)
        return page.items
    }

    /// Fetches one of a customer's tokens.
    public func fetch(_ id: Token.ID, for customer: CustomerID, options: RequestOptions = .init()) async throws(RazorpayError) -> Token {
        try await handler.perform(.GET, "/v1/customers/\(customer.pathComponent().get())/tokens/\(id.pathComponent().get())", options: options)
    }

    /// Deletes a customer's token. Recurring payments on it stop working.
    @discardableResult
    public func delete(_ id: Token.ID, for customer: CustomerID, options: RequestOptions = .init()) async throws(RazorpayError) -> DeletionResult {
        try await handler.perform(.DELETE, "/v1/customers/\(customer.pathComponent().get())/tokens/\(id.pathComponent().get())", options: options)
    }

    /// Cancels a customer's recurring token.
    /// See https://razorpay.com/docs/api/payments/recurring-payments/upi/cancel-token/.
    public func cancel(_ id: Token.ID, for customer: CustomerID, options: RequestOptions = .init()) async throws(RazorpayError) -> Token {
        try await handler.perform(.POST, "/v1/customers/\(customer.pathComponent().get())/tokens/\(id.pathComponent().get())/cancel", options: options)
    }

    /// Pauses a customer's recurring token.
    /// See https://razorpay.com/docs/api/payments/recurring-payments/upi/pause-token/.
    public func pause(_ id: Token.ID, for customer: CustomerID, options: RequestOptions = .init()) async throws(RazorpayError) -> Token {
        try await handler.perform(.POST, "/v1/customers/\(customer.pathComponent().get())/tokens/\(id.pathComponent().get())/pause", options: options)
    }

    /// Resumes a paused recurring token.
    /// See https://razorpay.com/docs/api/payments/recurring-payments/upi/resume-token/.
    public func resume(_ id: Token.ID, for customer: CustomerID, options: RequestOptions = .init()) async throws(RazorpayError) -> Token {
        try await handler.perform(.POST, "/v1/customers/\(customer.pathComponent().get())/tokens/\(id.pathComponent().get())/resume", options: options)
    }

    /// Fetches a token by its token value (TokenHQ / card tokenisation).
    /// See https://razorpay.com/docs/api/payments/tokens/fetch-token/.
    public func fetch(token: String, options: RequestOptions = .init()) async throws(RazorpayError) -> Token {
        try await handler.perform(.POST, "/v1/tokens/fetch", body: TokenValueBody(token: token), options: options)
    }

    /// Deletes a token by its token value (TokenHQ / card tokenisation).
    /// See https://razorpay.com/docs/api/payments/tokens/delete-token/.
    @discardableResult
    public func delete(token: String, options: RequestOptions = .init()) async throws(RazorpayError) -> DeletionResult {
        try await handler.perform(.POST, "/v1/tokens/delete", body: TokenValueBody(token: token), options: options)
    }

    /// Fetches transactional data (cryptogram, ECI, expiry) for a service provider network token.
    /// See https://razorpay.com/docs/api/payments/tokens/fetch-token-transactional-data/.
    public func transactionalData(_ request: Token.TransactionalDataRequest, options: RequestOptions = .init()) async throws(RazorpayError) -> Token.TransactionalData {
        try await handler.perform(.POST, "/v1/tokens/service_provider_tokens/token_transactional_data", body: request, options: options)
    }
}
#else
extension RazorpayClient.Tokens {
    /// Creates a new token (card tokenisation, UPI, or eMandate).
    /// See https://razorpay.com/docs/api/payments/tokens/create-token/.
    public func create(_ token: Token.Create, options: RequestOptions = .init()) async throws -> Token {
        try await handler.perform(.POST, "/v1/tokens", body: token, options: options)
    }

    /// Lists a customer's saved tokens. The endpoint isn't paginated.
    public func list(for customer: CustomerID, options: RequestOptions = .init()) async throws -> [Token] {
        let page: RazorpayCollection<Token> = try await handler.perform(.GET, "/v1/customers/\(customer.pathComponent().get())/tokens", options: options)
        return page.items
    }

    /// Fetches one of a customer's tokens.
    public func fetch(_ id: Token.ID, for customer: CustomerID, options: RequestOptions = .init()) async throws -> Token {
        try await handler.perform(.GET, "/v1/customers/\(customer.pathComponent().get())/tokens/\(id.pathComponent().get())", options: options)
    }

    /// Deletes a customer's token. Recurring payments on it stop working.
    @discardableResult
    public func delete(_ id: Token.ID, for customer: CustomerID, options: RequestOptions = .init()) async throws -> DeletionResult {
        try await handler.perform(.DELETE, "/v1/customers/\(customer.pathComponent().get())/tokens/\(id.pathComponent().get())", options: options)
    }

    /// Cancels a customer's recurring token.
    /// See https://razorpay.com/docs/api/payments/recurring-payments/upi/cancel-token/.
    public func cancel(_ id: Token.ID, for customer: CustomerID, options: RequestOptions = .init()) async throws -> Token {
        try await handler.perform(.POST, "/v1/customers/\(customer.pathComponent().get())/tokens/\(id.pathComponent().get())/cancel", options: options)
    }

    /// Pauses a customer's recurring token.
    /// See https://razorpay.com/docs/api/payments/recurring-payments/upi/pause-token/.
    public func pause(_ id: Token.ID, for customer: CustomerID, options: RequestOptions = .init()) async throws -> Token {
        try await handler.perform(.POST, "/v1/customers/\(customer.pathComponent().get())/tokens/\(id.pathComponent().get())/pause", options: options)
    }

    /// Resumes a paused recurring token.
    /// See https://razorpay.com/docs/api/payments/recurring-payments/upi/resume-token/.
    public func resume(_ id: Token.ID, for customer: CustomerID, options: RequestOptions = .init()) async throws -> Token {
        try await handler.perform(.POST, "/v1/customers/\(customer.pathComponent().get())/tokens/\(id.pathComponent().get())/resume", options: options)
    }

    /// Fetches a token by its token value (TokenHQ / card tokenisation).
    /// See https://razorpay.com/docs/api/payments/tokens/fetch-token/.
    public func fetch(token: String, options: RequestOptions = .init()) async throws -> Token {
        try await handler.perform(.POST, "/v1/tokens/fetch", body: TokenValueBody(token: token), options: options)
    }

    /// Deletes a token by its token value (TokenHQ / card tokenisation).
    /// See https://razorpay.com/docs/api/payments/tokens/delete-token/.
    @discardableResult
    public func delete(token: String, options: RequestOptions = .init()) async throws -> DeletionResult {
        try await handler.perform(.POST, "/v1/tokens/delete", body: TokenValueBody(token: token), options: options)
    }

    /// Fetches transactional data (cryptogram, ECI, expiry) for a service provider network token.
    /// See https://razorpay.com/docs/api/payments/tokens/fetch-token-transactional-data/.
    public func transactionalData(_ request: Token.TransactionalDataRequest, options: RequestOptions = .init()) async throws -> Token.TransactionalData {
        try await handler.perform(.POST, "/v1/tokens/service_provider_tokens/token_transactional_data", body: request, options: options)
    }
}
#endif
