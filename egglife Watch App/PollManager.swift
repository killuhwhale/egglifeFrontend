import Foundation
import Combine
import FirebaseAuth


let baseURL = "YOUR_FIREBASE_RTDB_URL" // Replace with your database

func getFirebaseAuthToken(completion: @escaping (String?) -> Void) {
    guard let user = Auth.auth().currentUser else {
        print("User not authenticated. Watch PollManager getFirebaseAuthToken)")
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

struct StringError: Error {
    let message: String
    init(_ message: String) { self.message = message }
}


// Enum for Firebase paths
enum FirebasePath: String {
    case food = "FOOD"
    case water = "WATER"
    case play = "PLAY"
    case sleep = "SLEEP"
    case age = "AGE"
    case petName = "NAME"
    case points = "POINTS"
}

// Polling Manager to simulate Firebase listeners
class PollManager {
    private var pollingTimers: [String: Timer] = [:] // Store timers for each path
    private var cancellables: Set<AnyCancellable> = []
 
    /// Poll a specific path periodically
    func listenToDocument<T: Decodable>(
        path: FirebasePath,
        userId: String,
        pet: String,
        interval: TimeInterval,
        decodingType: T.Type,
        completion: @escaping (Result<T, Error>) -> Void
    ) {
        
        // Construct the URL differently for points and other paths
        let urlString: String
        if path == .points {
            urlString = "\(baseURL)/POINTS/\(userId).json"
            print("Polling starting for points,.... \(urlString)")
        } else {
            print("PAth is not points: \(path.rawValue)")
            urlString = "\(baseURL)/\(path.rawValue)/\(userId)/PETS/\(pet).json"
        }
        
        guard let url = URL(string: urlString) else {
            completion(.failure(PollingError.invalidURL))
            return
        }

        // Start polling
        pollingTimers[path.rawValue]?.invalidate() // Invalidate existing timer for this path
        pollingTimers[path.rawValue] = Timer.scheduledTimer(withTimeInterval: interval, repeats: true) { [weak self] _ in
            self?.fetchData(from: url, decodingType: decodingType, completion: completion)
        }

        // Perform an initial fetch
        fetchData(from: url, decodingType: decodingType, completion: completion)
    }

    /// Stop polling for a specific path
    func stopListeningToDocument(path: FirebasePath) {
        pollingTimers[path.rawValue]?.invalidate()
        pollingTimers.removeValue(forKey: path.rawValue)
    }

    /// Stop all polling
    func stopAllPolling() {
        for timer in pollingTimers.values {
            timer.invalidate()
        }
        pollingTimers.removeAll()
    }
    
    

    /// Fetch data from Firebase
    private func fetchData<T: Decodable>(
        from url: URL,
        decodingType: T.Type,
        completion: @escaping (Result<T, Error>) -> Void
    ) {
        URLSession.shared.dataTaskPublisher(for: url)
            .tryMap { output in
                guard let response = output.response as? HTTPURLResponse, response.statusCode == 200 else {
                    throw PollingError.invalidResponse
                }
                return output.data
            }
            .decode(type: T.self, decoder: JSONDecoder())
            .receive(on: DispatchQueue.main)
            .sink(receiveCompletion: { result in
                if case let .failure(error) = result {
                    completion(.failure(error))
                }
            }, receiveValue: { value in
                completion(.success(value))
            })
            .store(in: &cancellables)
    }

     

       /// Send a REST API request
    func update(
        path: FirebasePath,
        userId: String,
        pet: String,
        value: Int,
        completion: @escaping (Result<Int, Error>) -> Void
    ) {
        
        
        getFirebaseAuthToken { token in
            guard let token = token else {
                print("Failed to get auth token for poll manager.")
                completion(.failure(PollingError.invalidResponse))
                return
            }
            
            print("Updating \(path) w/ \(token) ")
            // Construct the full URL for the specific path
            guard let url = URL(string: "\(baseURL)/\(path.rawValue)/\(userId)/PETS/\(pet).json?auth=\(token)") else {
                completion(.failure(PollingError.invalidURL))
                return
            }
            
            var request = URLRequest(url: url)
            request.httpMethod = "PUT" // Use PUT to overwrite the value
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
            
            
            // Serialize the value to JSON
            if let intValue = value as? Int {
                request.httpBody = "\(intValue)".data(using: .utf8) // Send as raw integer
            } else {
                completion(.failure(PollingError.invalidResponse))
                return
            }
            
            // Execute the request
            URLSession.shared.dataTask(with: request) { data, response, error in
                if let error = error {
                    completion(.failure(error))
                    return
                }
                
                guard let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode == 200 else {
                    completion(.failure(PollingError.invalidResponse))
                    return
                }
                
                // Return the updated value
                if let intValue = value as? Int {
                    completion(.success(intValue))
                } else {
                    completion(.failure(PollingError.invalidResponse))
                }
            }.resume()
        }
    }
    
    /// Send a REST API request
    func update(
        path: FirebasePath,
        userId: String,
        pet: String,
        value: String,
        completion: @escaping (Result<String, Error>) -> Void
    ) {
        getFirebaseAuthToken { token in
            guard let token = token else {
                print("Failed to get auth token for poll manager.")
                completion(.failure(PollingError.invalidResponse))
                return
            }

            // Construct the full URL for the specific path
            guard let url = URL(string: "\(baseURL)/\(path.rawValue)/\(userId)/PETS/\(pet).json?auth=\(token)") else {
                completion(.failure(PollingError.invalidURL))
                return
            }

            var request = URLRequest(url: url)
            request.httpMethod = "PUT" // Use PUT to overwrite the value
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")

            // Wrap the string value in double quotes to meet Firebase's JSON format
            let jsonBody = "\"\(value)\""
            request.httpBody = jsonBody.data(using: .utf8)

            print("Updating pet name at URL: \(url)")
            print("Request body: \(jsonBody)")

            // Execute the request
            URLSession.shared.dataTask(with: request) { data, response, error in
                if let error = error {
                    completion(.failure(error))
                    return
                }

                guard let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode == 200 else {
                    completion(.failure(PollingError.invalidResponse))
                    return
                }

                // Return the updated string value
                completion(.success(value))
            }.resume()
        }
    }




    /// Increment a numeric value at a specific path
    func increment(
        path: FirebasePath,
        userId: String,
        pet: String,
        amount: Int,
        completion: @escaping (Result<Int, Error>) -> Void
    ) {
        let fullPath = "\(path.rawValue)/\(userId)/PETS/\(pet).json"
        guard let url = URL(string: "\(baseURL)/\(fullPath)") else {
            completion(.failure(PollingError.invalidURL))
            return
        }

        fetchData(from: url, decodingType: Int.self) { result in
            switch result {
            case .success(let currentValue):
                if(currentValue >= 100){
                    completion(.failure(StringError("\(path) is maxed out already!")))
                    return
                }
                let newValue = min(currentValue + amount, 100)
                self.update(path: path, userId: userId, pet: pet, value: newValue, completion: completion)
            case .failure(let error):
                completion(.failure(error))
            }
        }
    }


    /// Custom errors for polling
    enum PollingError: Error {
        case invalidURL
        case invalidResponse
    }
}
