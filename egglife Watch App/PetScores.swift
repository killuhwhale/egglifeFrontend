import Combine
import FirebaseAuth


var DRIVE_BASE_URL = "https://drive.usercontent.google.com/download?id="
var STORAGE_BASE_URL = "https://storage.googleapis.com/YOUR_FIREBASE_STORAGE_BUCKET/"

class PetScores: ObservableObject {
    
    static let shared = PetScores()
    
    @Published var foodScore: Int = 0
    @Published var waterScore: Int = 0
    @Published var playScore: Int = 0
    @Published var sleepScore: Int = 0
    @Published var age: Int = 0
    @Published var petName: String = ""
    @Published var currentPet: String = "PET0"
    @Published var allPetNames: [String: String] = [:]
    
    @Published var image: String = "\(DRIVE_BASE_URL)1_jyyQsAIyZGzV1VivSMoyjG9SOUsoCxj" // Default pet image
    private let POLL_INTERVAL =  10 // 30 *  60 seconds
    
    private var selectedImages: [String: String] = [:]
    
    // Cost of points for each category
    let categoryWeights: [FirebasePath: Int] = [
        .food: 3,
        .sleep: 1,
        .play: 4,
        .water: 2
    ]
    private let SCORE_LIM_MULTI = 1
    private let SCORE_THRESH_FOOD = 10
    private let SCORE_THRESH_WATER = 10
    private let SCORE_THRESH_PLAY = 10
    private let SCORE_THRESH_SLEEP = 10
    
    // Define the score limits/ threshold for good state, falls below these limits, notify user.
    private lazy var scoreLimits: [FirebasePath: Int] = [
        .food: SCORE_THRESH_FOOD * SCORE_LIM_MULTI,
        .water: SCORE_THRESH_WATER * SCORE_LIM_MULTI,
        .play: SCORE_THRESH_PLAY * SCORE_LIM_MULTI,
        .sleep: SCORE_THRESH_SLEEP * SCORE_LIM_MULTI
    ]
    
    private let pollManager = PollManager()
    private let points = Points.shared // Use the shared Points instance
    
    
    private var userId: String {
        Auth.auth().currentUser?.uid ?? "USER0" // Default to USER0 for testing
    }
    
    private init() {
        fetchSelectedImages()
        fetchAllPetNames()
    }
    
    /// Start polling all scores
    func startPollingScores() {
        startPolling(path: .food, keyPath: \.foodScore)
        startPolling(path: .water, keyPath: \.waterScore)
        startPolling(path: .play, keyPath: \.playScore)
        startPolling(path: .sleep, keyPath: \.sleepScore)
        startPolling(path: .age, keyPath: \.age)
        startPolling(path: .petName, keyPath: \.petName)
        stopPolling(path: .petName)
    }
    
    /// Stop polling all scores
    func stopPollingScores() {
        stopPolling(path: .food)
        stopPolling(path: .water)
        stopPolling(path: .play)
        stopPolling(path: .sleep)
        stopPolling(path: .age)
        
    }
    
    /// Start polling a specific path
    private func startPolling<T>(path: FirebasePath, keyPath: ReferenceWritableKeyPath<PetScores, T>) where T: Decodable {
        pollManager.listenToDocument(path: path, userId: userId, pet: currentPet, interval: TimeInterval(self.POLL_INTERVAL), decodingType: T.self) { [weak self] result in
            switch result {
            case .success(let value):
                DispatchQueue.main.async {
                    //                    print("Polling update.... \(path) - \(value)")
                    self?[keyPath: keyPath] = value
                    self?.updateImage()
                }
            case .failure(let error):
                print("Failed to fetch \(path.rawValue): \(error.localizedDescription)")
            }
        }
    }
    
    /// Stop polling a specific path
    private func stopPolling(path: FirebasePath) {
        pollManager.stopListeningToDocument(path: path)
    }
    
    /// Change to a new pet
    func changePet(pet: String) {
        print("Changing to Pet: \(pet)")
        // Stop polling for the current pet
        stopPollingScores()
        currentPet = pet
        
        
        // 1.
        fetchSelectedImages()
        
        self.startPollingScores()
        
    }
    
    /// Increment a specific score
    func incrementScore(path: FirebasePath, amount: Int) {
        print("Inc score: \(path), \(userId), \(amount)")
        pollManager.increment(path: path, userId: userId, pet: currentPet, amount: amount) { result in
            switch result {
            case .success(let updatedValue):
                DispatchQueue.main.async {
                    print("\(path.rawValue) incremented successfully. Updated val: \(updatedValue)")
                    if let weight = self.categoryWeights[path] {
                        self.points.decreasePoints(by: 1) // Need Points as an arg to this calss inti
                    } else {
                        print("Category \(path.rawValue) does not have an associated weight.")
                    }
                    
                    self.setScoreValue(for: path, to: updatedValue)
                    self.updateImage()
                }
                
            case .failure(let error):
                print("Failed to increment \(path.rawValue): \(error.localizedDescription)")
            }
        }
    }
    
    /// Update the pet name in Firebase
    func updatePetName(newName: String) {
        pollManager.update(path: .petName, userId: userId, pet: currentPet, value: newName) { result in
            switch result {
            case .success:
                print("Pet name updated successfully.")
                DispatchQueue.main.async {
                    self.petName = newName
                }
            case .failure(let error):
                print("Failed to update pet name:  \(error.localizedDescription)")
            }
        }
    }
    
    /// Fetch all pet names for the user
    func fetchAllPetNames() {
        let session = URLSession.shared
        var fetchedPetNames: [String: String] = [:] // Temporary dictionary to store fetched pet names
        let dispatchGroup = DispatchGroup() // Use a DispatchGroup to synchronize tasks

        let path = "NAME/\(userId)/PETS.json" // Firebase REST API endpoint
        guard let url = URL(string: "\(baseURL)/\(path)") else {
            print("Invalid URL for path: \(path)")
            return
        }

        dispatchGroup.enter() // Enter the group before starting the network request

        // Perform the HTTP GET request
        session.dataTask(with: url) { data, response, error in
            defer { dispatchGroup.leave() } // Leave the group once the task is complete

            if let error = error {
                print("Failed to fetch pet names: \(error.localizedDescription)")
                return
            }

            guard let data = data else {
                print("No data received from server")
                return
            }

            // Debugging: Print raw data as string
            if let jsonString = String(data: data, encoding: .utf8) {
                print("Raw JSON response: \(jsonString)")
            } else {
                print("Unable to convert data to string")
            }

            // Attempt to parse JSON
            do {
                // Expect a flat map [String: String]
                let json = try JSONSerialization.jsonObject(with: data, options: []) as? [String: String]
                if let json = json {
                    fetchedPetNames = json
                    print("Fetched pet names: \(fetchedPetNames)")
                } else {
                    print("Failed to cast JSON to expected format")
                }
            } catch {
                print("Error deserializing JSON: \(error.localizedDescription)")
            }
        }.resume()

        // Notify the main thread after the request is complete
        dispatchGroup.notify(queue: .main) {
            self.allPetNames = fetchedPetNames // Update the allPetNames dictionary
            print("All pet names have been fetched: \(fetchedPetNames)")
        }
    }



    
    // Fetch selected images for each state
    func fetchSelectedImages() {
        let states = ["PLAY", "FOOD", "SLEEP", "WATER", "HAPPY", "SAD"]
        let session = URLSession.shared
        var fetchedImages: [String: String] = [:] // Temporary dictionary to store fetched images
        let dispatchGroup = DispatchGroup() // Use a DispatchGroup to synchronize tasks
        
        for state in states {
            let path = "\(state)_IMGS/\(userId)/PETS/\(currentPet).json"
            guard let url = URL(string: "\(baseURL)/\(path)") else {
                print("Invalid URL for state \(state)")
                continue
            }
            
            dispatchGroup.enter() // Enter the group before starting the network request
            
            // Perform the HTTP GET request
            session.dataTask(with: url) { data, response, error in
                defer { dispatchGroup.leave() } // Leave the group once the task is complete
                
                if let error = error {
                    print("Failed to fetch selected image for \(state): \(error.localizedDescription)")
                    return
                }
                
                guard let data = data,
                      let json = try? JSONSerialization.jsonObject(with: data, options: []) as? [String: Any],
                      let selectedDict = json["selected"] as? [String: String], // Extract the "selected" dictionary
                      let selectedURL = selectedDict.values.first // Extract the first value (URL)
                else {
                    print("Failed to parse selected image data for \(state)")
                    return
                }
                
                fetchedImages[state] = selectedURL // Store the URL in the temporary dictionary
                print("Fetched selected image for \(state): \(selectedURL)")
            }.resume()
        }
        
        // Notify the main thread after all requests are complete
        dispatchGroup.notify(queue: .main) {
            self.selectedImages = fetchedImages // Update the selectedImages dictionary
            print("All selected images have been fetched: \(fetchedImages)")
            self.updateImage() // Trigger the updateImage function after all images are fetched
        }
    }
    
    ///   Sad, Thirsty,  Hungry, Tired,    Bored, HAPPY
    ///       WATER, FOOD, SLEEP, PLAY,
    /// Update the pet's image based on the scores with precedence and "SadPet" for all below limits
    private func updateImage() {
        print("Updating Image....")
        let state: String
        
        let isAllBelowLimits =
        foodScore <= ((scoreLimits[.food] ?? 7) - 7 ?? 0) &&
        waterScore <= ((scoreLimits[.water] ?? 7) - 7 ?? 0) &&
        sleepScore <= ((scoreLimits[.sleep] ?? 7) - 7 ?? 0) &&
        playScore <= ((scoreLimits[.play] ?? 7) - 7 ?? 0)
        
        // If all scores are below their limits, show "SadPet"
        if isAllBelowLimits {
            //            image = "Sad"
            state = "SAD"
        } else if foodScore < (scoreLimits[.food] ?? 0) {
            //            image = "Hungry" // Food is the highest precedence
            state = "FOOD"
        } else if waterScore < (scoreLimits[.water] ?? 0) {
            //            image = "Thirsty" // Water is the next highest precedence
            state = "WATER"
        }  else if playScore < (scoreLimits[.play] ?? 0) {
            //            image = "Bored" // Play is the lowest precedence
            state = "PLAY"
        } else if sleepScore < (scoreLimits[.sleep] ?? 0) {
            //            image = "Tired" // Sleep is the third precedence
            state = "SLEEP"
        } else {
            //            image = "Happy" // All scores are above limits
            state = "HAPPY"
        }
        
        if let selectedImageID = selectedImages[state] {
            let isStorageImage = selectedImageID.starts(with: "UGC/")
            let baseURL = isStorageImage ? STORAGE_BASE_URL : DRIVE_BASE_URL
            let tmp = "\(baseURL)\(selectedImageID)"
            if tmp != image {
                image = tmp
                print("Image (allBelow:\(isAllBelowLimits))")
                print("Updated Image for \(state) state - \(image)")
            }else{
                
//                print("DIDNT Updated Image for \(state) state - \(tmp) - \(image)")
            }
        }
        
        
        
//        print("Selected: \(selectedImages)")
    }
    
    
    /// Get the current score value for a given path
    private func getScoreValue(for path: FirebasePath) -> Int {
        switch path {
        case .food: return foodScore
        case .water: return waterScore
        case .play: return playScore
        case .sleep: return sleepScore
        default: return 0
        }
    }
    
    /// Set the score value for a given path
    private func setScoreValue(for path: FirebasePath, to value: Int) {
        print("Setting score....")
        switch path {
        case .food: foodScore = value
        case .water: waterScore = value
        case .play: playScore = value
        case .sleep: sleepScore = value
        default: break
        }
    }
}
