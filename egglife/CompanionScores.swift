import Foundation
import Combine
import FirebaseAuth
import FirebaseDatabase

// MARK: - FirebasePath Definition
// Adjust the raw values as needed to match your database structure.
enum FirebasePath: String {
    case food    = "FOOD"
    case water   = "WATER"
    case play    = "PLAY"
    case sleep   = "SLEEP"
    case age     = "AGE"
    case petName = "PETNAME"
}

// MARK: - URL Base Constants
//let DRIVE_BASE_URL = "https://drive.usercontent.google.com/download?id="
//let STORAGE_BASE_URL = "https://storage.googleapis.com/petlife-15761.firebasestorage.app/"

// MARK: - PetScores Class
class PetScores: ObservableObject {
    
    static let shared = PetScores() // Singleton instance
    
    // Published properties for UI binding
    @Published var foodScore: Int = 0
    @Published var waterScore: Int = 0
    @Published var playScore: Int = 0
    @Published var sleepScore: Int = 0
    @Published var age: Int = 0
    @Published var petName: String = ""
    @Published var currentPet: String = "PET0"
    @Published var allPetNames: [String: String] = [:]
    @Published var image: String = "\(DRIVE_BASE_URL)1_jyyQsAIyZGzV1VivSMoyjG9SOUsoCxj" // Default pet image
    
    // Poll interval from watch code (kept for reference; realtime listeners make this unnecessary)
    private let POLL_INTERVAL = 10
    
    // Dictionary to hold selected images for various states (keys such as "FOOD", "WATER", etc.)
    private var selectedImages: [String: String] = [:]
    
    // Cost (in points) for each category
    let categoryWeights: [FirebasePath: Int] = [
        .food: 3,
        .sleep: 1,
        .play: 4,
        .water: 2
    ]
    
    // Thresholds for each category
    private let SCORE_LIM_MULTI = 1
    private let SCORE_THRESH_FOOD = 60
    private let SCORE_THRESH_WATER = 75
    private let SCORE_THRESH_PLAY = 35
    private let SCORE_THRESH_SLEEP = 20
    
    // Computed limits for each score category
    private lazy var scoreLimits: [FirebasePath: Int] = [
        .food: SCORE_THRESH_FOOD * SCORE_LIM_MULTI,
        .water: SCORE_THRESH_WATER * SCORE_LIM_MULTI,
        .play: SCORE_THRESH_PLAY * SCORE_LIM_MULTI,
        .sleep: SCORE_THRESH_SLEEP * SCORE_LIM_MULTI
    ]
    
    // Dictionaries to store active database observers for each FirebasePath
    private var databaseHandles: [FirebasePath: DatabaseHandle] = [:]
    private var dbRefs: [FirebasePath: DatabaseReference] = [:]
    
    // Convenience reference to the current user id
    private var userId: String {
        Auth.auth().currentUser?.uid ?? "USER0" // Default for testing
    }
    
    // Initialize the singleton by fetching any static data
    private init() {
        fetchSelectedImages()
        fetchAllPetNames()
    }
    
    // MARK: - Polling Methods (Using Realtime Listeners)
    
    /// Start realtime listeners for all pet scores and properties.
    func startPollingScores() {
        startPolling(path: .food, keyPath: \.foodScore)
        startPolling(path: .water, keyPath: \.waterScore)
        startPolling(path: .play, keyPath: \.playScore)
        startPolling(path: .sleep, keyPath: \.sleepScore)
        startPolling(path: .age, keyPath: \.age)
        startPolling(path: .petName, keyPath: \.petName)
        // In the original watch code petName polling was stopped immediately.
        stopPolling(path: .petName)
    }
    
    /// Remove all realtime listeners.
    func stopPollingScores() {
        stopPolling(path: .food)
        stopPolling(path: .water)
        stopPolling(path: .play)
        stopPolling(path: .sleep)
        stopPolling(path: .age)
        // petName listener was already stopped.
    }
    
   
    /// Set up a realtime listener for a given Firebase path and assign the value using a key path.
        private func startPolling<T>(path: FirebasePath, keyPath: ReferenceWritableKeyPath<PetScores, T>) where T: Decodable {
            let refPath = "\(path.rawValue)/\(userId)/PETS/\(currentPet)"
            let ref = Database.database().reference(withPath: refPath)
            dbRefs[path] = ref
            let handle = ref.observe(.value) { [weak self] snapshot, _ in
                guard let self = self else { return }
                if let value = snapshot.value as? T {
                    DispatchQueue.main.async {
                        if let petScore = value as? Int {
                            print("startPolling Setting \(path) for \(self.currentPet) to \(petScore)")
                            self.setScoreValue(for: path, to: petScore)
                        }else if let petName = value as? String{
                            
                        }
                        
                        self[keyPath: keyPath] = value
                        self.updateImage()
                    }
                } else {
                    print("Failed to cast value for \(path.rawValue) to expected type.")
                    print("\(snapshot.value)")
                }
            }
            databaseHandles[path] = handle
        }

    
    /// Remove the realtime listener for a specific Firebase path.
    private func stopPolling(path: FirebasePath) {
        if let ref = dbRefs[path], let handle = databaseHandles[path] {
            ref.removeObserver(withHandle: handle)
            databaseHandles.removeValue(forKey: path)
            dbRefs.removeValue(forKey: path)
        }
    }
    
    // MARK: - Score and Pet Update Methods
    
    /// Change to a different pet by stopping current listeners, updating the pet ID, and restarting listeners.
    func changePet(pet: String) {
        print("Changing to Pet: \(pet)")
        stopPollingScores()
        currentPet = pet
        fetchSelectedImages()
        startPollingScores()
    }
    
    /// Increment a specific pet score and decrease the user’s points accordingly.
    func incrementScore(path: FirebasePath, amount: Int) {
        print("Incrementing score: \(path.rawValue) for user \(userId) by \(amount)")
        let refPath = "\(path.rawValue)/\(userId)/PETS/\(currentPet)"
        let ref = Database.database().reference(withPath: refPath)
        ref.runTransactionBlock({ (currentData) -> TransactionResult in
            var currentValue = currentData.value as? Int ?? 0
            currentValue += amount
            currentData.value = currentValue
            return TransactionResult.success(withValue: currentData)
        }) { [weak self] error, committed, snapshot in
            if let error = error {
                print("Failed to increment \(path.rawValue): \(error.localizedDescription)")
            } else if let updatedValue = snapshot?.value as? Int {
                DispatchQueue.main.async {
                    if let weight = self?.categoryWeights[path] {
                        // Assuming CompanionPoints has a decreasePoints(by:) method.
                        CompanionPoints.shared.decreasePoints(by: 1)
                    } else {
                        print("No weight defined for category \(path.rawValue)")
                    }
                    self?.setScoreValue(for: path, to: updatedValue)
                    self?.updateImage()
                }
            }
        }
    }
    
    /// Update the pet name in Firebase.
//    func updatePetName(newName: String) {
//        let refPath = "NAME/\(userId)/PETS/\(currentPet)"
//        let ref = Database.database().reference(withPath: refPath)
//        ref.setValue(newName) { error, _ in
//            if let error = error {
//                print("Failed to update pet name: \(error.localizedDescription)")
//            } else {
//                DispatchQueue.main.async {
//                    self.petName = newName
//                    print("Pet name updated successfully.")
//                }
//            }
//        }
//    }
    
    // MARK: - Data Fetching Methods
    
    /// Fetch all pet names for the user from Firebase.
    func fetchAllPetNames() {
        let refPath = "NAME/\(userId)/PETS"
        let ref = Database.database().reference(withPath: refPath)
        
        // Use observe(.value) to listen continuously for changes.
        ref.observe(.value) { snapshot in
            if let petNames = snapshot.value as? [String: String] {
                DispatchQueue.main.async {
                    self.allPetNames = petNames
                    print("Fetched pet names: \(petNames)")
                }
            } else {
                self.allPetNames = [:]
                print("Failed to fetch pet names or data not in expected format.")
            }
        }
    }
    
    /// Fetch the selected images for various pet states from Firebase.
    func fetchSelectedImages() {
        let states = ["PLAY", "FOOD", "SLEEP", "WATER", "HAPPY", "SAD"]
        var fetchedImages: [String: String] = [:]
        let group = DispatchGroup()
        
        for state in states {
            group.enter()
            let refPath = "\(state)_IMGS/\(userId)/PETS/\(currentPet)"
            let ref = Database.database().reference(withPath: refPath)
            ref.observeSingleEvent(of: .value) { snapshot in
                if let dict = snapshot.value as? [String: Any],
                   let selectedDict = dict["selected"] as? [String: String],
                   let selectedURL = selectedDict.values.first {
                    fetchedImages[state] = selectedURL
                    print("Fetched selected image for \(state): \(selectedURL)")
                } else {
                    print("Failed to parse selected image data for \(state)")
                }
                group.leave()
            }
        }
        
        group.notify(queue: .main) {
            self.selectedImages = fetchedImages
            print("All selected images have been fetched: \(fetchedImages)")
            self.updateImage()
        }
    }
    
    // MARK: - Image Update Logic
    
    /// Update the pet’s image based on current score values and predefined precedence.
    private func updateImage() {
        print("Updating Image....")
        let state: String
        
        let isAllBelowLimits =
            foodScore <= ((scoreLimits[.food] ?? 7) - 7) &&
            waterScore <= ((scoreLimits[.water] ?? 7) - 7) &&
            sleepScore <= ((scoreLimits[.sleep] ?? 7) - 7) &&
            playScore <= ((scoreLimits[.play] ?? 7) - 7)
        
        if isAllBelowLimits {
            state = "SAD"
        } else if foodScore < (scoreLimits[.food] ?? 0) {
            state = "FOOD"
        } else if waterScore < (scoreLimits[.water] ?? 0) {
            state = "WATER"
        } else if playScore < (scoreLimits[.play] ?? 0) {
            state = "PLAY"
        } else if sleepScore < (scoreLimits[.sleep] ?? 0) {
            state = "SLEEP"
        } else {
            state = "HAPPY"
        }
        
        if let selectedImageID = selectedImages[state] {
            let isStorageImage = selectedImageID.starts(with: "UGC/")
            let base = isStorageImage ? STORAGE_BASE_URL : DRIVE_BASE_URL
            let tmp = "\(base)\(selectedImageID)"
            if tmp != image {
                image = tmp
                print("Updated Image for \(state) state - \(image)")
            }
        }
    }
    
    // MARK: - Helper Methods
    
    /// Update the locally stored score value for a given Firebase path.
    private func setScoreValue(for path: FirebasePath, to value: Int) {
        print("Setting score for \(path.rawValue) to \(value)")
        switch path {
        case .food:
            foodScore = value
        case .water:
            waterScore = value
        case .play:
            playScore = value
        case .sleep:
            sleepScore = value
        default:
            break
        }
    }
    
    /// Retrieve the current score value for a given Firebase path.
    private func getScoreValue(for path: FirebasePath) -> Int {
        switch path {
        case .food: return foodScore
        case .water: return waterScore
        case .play: return playScore
        case .sleep: return sleepScore
        default: return 0
        }
    }
}
