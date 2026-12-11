import Foundation

/// Errors surfaced by the networking layer, each with a message that is
/// safe to show directly to the user.
enum APIError: Error, Equatable {
    case invalidURL
    case network(URLError)
    case badStatus(Int)
    case decoding
    case unknown

    var userMessage: String {
        switch self {
        case .invalidURL:
            return "Something went wrong building the request."
        case .network(let urlError):
            switch urlError.code {
            case .notConnectedToInternet, .networkConnectionLost, .dataNotAllowed:
                return "You appear to be offline. Check your connection and try again."
            case .timedOut:
                return "The server took too long to respond. Please try again."
            case .cannotFindHost, .cannotConnectToHost, .dnsLookupFailed:
                return "Couldn't reach the recipe server. Please try again later."
            default:
                return "A network error occurred. Please try again."
            }
        case .badStatus(let code) where (500...599).contains(code):
            return "The recipe server is having trouble (\(code)). Please try again later."
        case .badStatus(let code):
            return "The request failed with status \(code)."
        case .decoding:
            return "We received data we couldn't read. Please try again later."
        case .unknown:
            return "Something unexpected happened. Please try again."
        }
    }

    /// Converts any error into a user-facing message.
    static func message(for error: Error) -> String {
        if let apiError = error as? APIError { return apiError.userMessage }
        if let urlError = error as? URLError { return APIError.network(urlError).userMessage }
        return APIError.unknown.userMessage
    }
}

extension Error {
    /// True for task cancellation, which should never be shown as an error
    /// (e.g. a search superseded by newer typing, or a view disappearing).
    var isCancellation: Bool {
        if self is CancellationError { return true }
        if let urlError = self as? URLError, urlError.code == .cancelled { return true }
        if let apiError = self as? APIError,
           case .network(let urlError) = apiError,
           urlError.code == .cancelled {
            return true
        }
        return false
    }
}
