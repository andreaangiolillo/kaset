import Foundation

final class GoogleRedirectGuard: NSObject, URLSessionTaskDelegate, Sendable {
    private let requiresSameOrigin: Bool

    init(requiresSameOrigin: Bool = true) {
        self.requiresSameOrigin = requiresSameOrigin
    }

    func urlSession(
        _: URLSession, task: URLSessionTask, willPerformHTTPRedirection _: HTTPURLResponse, newRequest request: URLRequest
    ) async -> URLRequest? {
        GoogleNetwork.allowsRedirect(from: task.originalRequest?.url, to: request.url, requiresSameOrigin: self.requiresSameOrigin) ? request : nil
    }
}
