import Foundation
import Combine
import FirebaseAuth





import Foundation
import Combine
import FirebaseAuth

class Points: ObservableObject {
    static let shared = Points() // Singleton instance
    
    @Published var points: Int = 0 // Points value for the user
    private let pollManager = PollManager() // PollManager instance

    private var userId: String {
        Auth.auth().currentUser?.uid ?? "USER0" // Replace USER0 dynamically for testing
    }

    init() {
        startPollingPoints()
    }
    
    deinit {
        stopPollingPoints() // Stop polling when the instance is deallocated
    }
    
    func startPollingPoints() {
        pollManager.listenToDocument(
            path: .points,
            userId: userId,
            pet: "", //Points not tied to a pet
            interval: 10, // Adjust interval as needed
            decodingType: Int.self
        ) { [weak self] result in
            switch result {
            case .success(let value):
                DispatchQueue.main.async {
                    self?.points = value
//                    print("Polling update points.... Points - \(value)")
                }
            case .failure(let error):
                print("Failed to poll Points: \(self?.userId) :: \(error.localizedDescription)")
                self?.stopPollingPoints()
            }
        }
    }

      /// Stop polling for points
    func stopPollingPoints() {
          pollManager.stopListeningToDocument(path: .points)
    }


    /// Fetch the user's points from Firebase
    func fetchPoints() {
        
        let urlPath = "\(baseURL)/POINTS/\(self.userId).json"
        guard let url = URL(string: urlPath) else { return }

        URLSession.shared.dataTask(with: url) { data, response, error in
            if let error = error {
                print("Failed to fetch points: \(error.localizedDescription)")
                return
            }

            // Debug: Print the raw data as a string
           if let data = data, let rawString = String(data: data, encoding: .utf8) {
               print("Raw points response: \(baseURL): \(self.userId) \n \(rawString)")
           }
            
            guard let data = data, let value = try? JSONDecoder().decode(Int.self, from: data) else {
                print("Failed to decode fetched points response. \(String(describing: data))")
                return
            }

            DispatchQueue.main.async {
                self.points = value
                print("Fetched points: \(value)")
            }
        }.resume()
    }

    /// Add points to the user's existing amount
    func addPoints(_ amount: Int) {
        guard amount > 0 else { return }
        updatePoints(by: amount)
    }

    /// Decrease points by a specified amount
    func decreasePoints(by amount: Int) {
        guard amount > 0 else { return }
        updatePoints(by: -amount)
    }

    /// Update points in Firebase
    private func updatePoints(by amount: Int) {
        getFirebaseAuthToken { [weak self] token in
            guard let self = self, let token = token else { return }
            let urlPath = "\(baseURL)/POINTS/\(self.userId).json?auth=\(token)"
            guard let url = URL(string: urlPath) else { return }

            // First, fetch the current points
            URLSession.shared.dataTask(with: url) { data, response, error in
                if let error = error {
                    print("Failed to fetch current points: \(error.localizedDescription)")
                    return
                }

                guard let data = data, let currentPoints = try? JSONDecoder().decode(Int.self, from: data) else {
                    print("Failed to decode current points. \(data)")
                    return
                }

                let newPoints = max(currentPoints + amount, 0) // Ensure points don't go below 0

                // Now update the points in Firebase
                var request = URLRequest(url: url)
                request.httpMethod = "PUT"
                request.setValue("application/json", forHTTPHeaderField: "Content-Type")
                request.httpBody = "\(newPoints)".data(using: .utf8)

                URLSession.shared.dataTask(with: request) { _, response, error in
                    if let error = error {
                        print("Failed to update points: \(error.localizedDescription)")
                        return
                    }

                    DispatchQueue.main.async {
                        self.points = newPoints
                        print("Updated points to: \(newPoints)")
                    }
                }.resume()
            }.resume()
        }
    }

    /// Get Firebase Auth token
    private func getFirebaseAuthToken(completion: @escaping (String?) -> Void) {
        guard let user = Auth.auth().currentUser else {
            print("User not authenticated. (Watch Points getFirebaseAuthToken)")
            completion(nil)
            return
        }

        user.getIDToken { idToken, error in
            if let error = error {
                print("Error fetching ID token: \(error.localizedDescription)")
                completion(nil)
                return
            }

            completion(idToken)
        }
    }
}

