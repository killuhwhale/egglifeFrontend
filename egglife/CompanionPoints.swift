import Foundation
import FirebaseDatabase
import FirebaseAuth
import Combine


class CompanionPoints: ObservableObject {
    static let shared = CompanionPoints()
    
    
    @Published var points: Int = 0
    private var ref: DatabaseReference?
    
    private var listenerHandle: DatabaseHandle? // Listener handle for cleanup
    
    init() {
        listenForPoints() // Start listening when the class is initialized
    }
    
    func tryListenForPoints(){
        self.listenForPoints()
    }
    
    /// Start listening for points in Firebase RTDB
    private func listenForPoints() {
        guard let userId = Auth.auth().currentUser?.uid else {
            print("User not authenticated. Cannot listen for points.")
            return
        }
        
        // Define the path to the user's points
        let pointsPath = "POINTS/\(userId)"
        ref = Database.database().reference(withPath: pointsPath)
        
        // Add a listener to the path
        listenerHandle = ref?.observe(.value, with: { [weak self] snapshot in
            guard let self = self else { return }
            
            if let value = snapshot.value as? Int {
                DispatchQueue.main.async {
                    self.points = value
                    WatchSessionManager.shared.sendPointsToWatch()
                    print("Updated points: \(value)")
                }
            } else {
                print("Failed to decode points value.")
            }
        })
    }
    
    /// Add points to the user's current total in Firebase RTDB
    func addPoints(amount: Int) {
        guard let userId = Auth.auth().currentUser?.uid else {
            print("User not authenticated. Cannot add points.")
            return
        }
        
        // Define the path to the user's points
        let pointsPath = "POINTS/\(userId)"
        ref = Database.database().reference(withPath: pointsPath)
        
        // Perform a transaction to safely increment the points
        ref?.runTransactionBlock({ (currentData) -> TransactionResult in
            var currentPoints = currentData.value as? Int ?? 0
            currentPoints += amount
            currentData.value = currentPoints
            return .success(withValue: currentData)
        }, andCompletionBlock: { [weak self] error, _, snapshot in
            if let error = error {
                print("Failed to add points: \(error.localizedDescription)")
            } else if let updatedPoints = snapshot?.value as? Int {
                DispatchQueue.main.async {
                    self?.points = updatedPoints
                    print("Points successfully added. New total: \(updatedPoints)")
                }
            }
        })
    }
    
    /// Decrease points from the user's current total in Firebase RTDB
    func decreasePoints(by amount: Int) {
        guard let userId = Auth.auth().currentUser?.uid else {
            print("User not authenticated. Cannot decrease points.")
            return
        }
        
        // Define the path to the user's points
        let pointsPath = "POINTS/\(userId)"
        ref = Database.database().reference(withPath: pointsPath)
        
        // Perform a transaction to safely decrement the points.
        // Optionally, you can ensure that points do not drop below zero.
        ref?.runTransactionBlock({ (currentData) -> TransactionResult in
            var currentPoints = currentData.value as? Int ?? 0
            currentPoints = max(0, currentPoints - amount)
            currentData.value = currentPoints
            return .success(withValue: currentData)
        }, andCompletionBlock: { [weak self] error, _, snapshot in
            if let error = error {
                print("Failed to decrease points: \(error.localizedDescription)")
            } else if let updatedPoints = snapshot?.value as? Int {
                DispatchQueue.main.async {
                    self?.points = updatedPoints
                    print("Points successfully decreased. New total: \(updatedPoints)")
                }
            }
        })
    }
    
    /// Stop listening for points
    func stopListening() {
        if let handle = listenerHandle {
            ref?.removeObserver(withHandle: handle)
            listenerHandle = nil
        }
    }
}
