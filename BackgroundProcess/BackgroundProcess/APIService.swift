import Foundation

// MARK: - Response Model
struct APIResponse: Decodable {
    let message: String
    let timestamp: String?
    let status: String?
}

// MARK: - API Error
enum APIError: Error, LocalizedError {
    case invalidURL
    case noData
    case decodingFailed(Error)
    case networkError(Error)
    case cancelled

    var errorDescription: String? {
        switch self {
        case .invalidURL:        return "Invalid URL"
        case .noData:            return "No data received"
        case .decodingFailed(let e): return "Decoding failed: \(e.localizedDescription)"
        case .networkError(let e):   return "Network error: \(e.localizedDescription)"
        case .cancelled:         return "Request was cancelled"
        }
    }
}

// MARK: - API Service
final class APIService {

    // Replace with your real endpoint
    private let endpoint = "https://jsonplaceholder.typicode.com/posts/1"

    private var currentTask: URLSessionDataTask?

    // MARK: - Fetch Data
    /// Performs a network request suitable for use in a BGAppRefreshTask.
    /// - Parameter completion: Called on the main queue with the result.
    func fetchData(completion: @escaping (Result<APIResponse, APIError>) -> Void) {
        guard let url = URL(string: endpoint) else {
            DispatchQueue.main.async { completion(.failure(.invalidURL)) }
            return
        }

        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.timeoutInterval = 25   // Stay well within the ~30s background budget
        request.setValue("application/json", forHTTPHeaderField: "Accept")

        // Use a background URLSession configuration
        let config = URLSessionConfiguration.background(withIdentifier: "com.yourapp.background-session")
        config.isDiscretionary = false          // Don't delay for optimal conditions
        config.sessionSendsLaunchEvents = true  // Wake app when transfer completes

        // NOTE: For simple background refresh tasks a default session also works fine.
        // Background URLSession is more useful for large uploads/downloads.
        let session = URLSession(configuration: URLSessionConfiguration.default)

        currentTask = session.dataTask(with: request) { [weak self] data, response, error in
            self?.currentTask = nil

            // Cancelled
            if let urlError = error as? URLError, urlError.code == .cancelled {
                DispatchQueue.main.async { completion(.failure(.cancelled)) }
                return
            }

            // Network error
            if let error = error {
                DispatchQueue.main.async { completion(.failure(.networkError(error))) }
                return
            }

            guard let data = data else {
                DispatchQueue.main.async { completion(.failure(.noData)) }
                return
            }

            // Log HTTP status
            if let httpResponse = response as? HTTPURLResponse {
                print("📡 HTTP Status: \(httpResponse.statusCode)")
            }

            // Decode — JSONPlaceholder returns {userId, id, title, body}
            // We map "title" → message for the demo
            do {
                // Generic decode from JSONPlaceholder post shape
                let json = try JSONSerialization.jsonObject(with: data) as? [String: Any]
                let message = json?["title"] as? String ?? "No message"
                let apiResponse = APIResponse(message: message, timestamp: ISO8601DateFormatter().string(from: Date()), status: "ok")
                DispatchQueue.main.async { completion(.success(apiResponse)) }
            } catch {
                DispatchQueue.main.async { completion(.failure(.decodingFailed(error))) }
            }
        }

        currentTask?.resume()
    }

    // MARK: - Cancel
    /// Called by the BGTask expiration handler to abort in-flight requests.
    func cancelCurrentRequest() {
        currentTask?.cancel()
        currentTask = nil
    }
}
