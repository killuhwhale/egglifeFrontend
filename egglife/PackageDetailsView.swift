import Foundation
import SwiftUI
import Kingfisher
import FirebaseDatabase
import FirebaseAuth

// [AGE, FOOD,FOOD_IMGS, HAPPY_IMGS, NAME,PLAY,PLAY_IMGS,POITNS,SAD_IMGS,SLEEP,SLEEP_IMGS,WATER,WATER_IMGS]

struct PackageDetailsView: View {
    let package: ImagePackage
    @State private var isAdding: Bool = false // Show loading indicator
    @State private var userPetsCount: Int? = nil // Number of existing pets
    @State private var isPackageAdded: Bool = false // Tracks if the package has been added
    private let states = ["PLAY", "FOOD", "SLEEP", "WATER", "HAPPY", "SAD"]
    
    @StateObject private var points = CompanionPoints.shared
    
    private var userId: String {
        Auth.auth().currentUser?.uid ?? "USER0"
    }
    
    var body: some View {

        ScrollView {
            VStack(spacing: 16) {
                Text(package.name)
                    .font(.largeTitle)
                    .fontWeight(.bold)
                    .padding()
                
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 100))], spacing: 16) {
                    ForEach(package.imageURLs.keys.sorted().filter { $0.lowercased() != "cost" }, id: \.self) { state in
                        if let imageID = package.imageURLs[state]{
                            KFImage(URL(string: imageID))
                                .placeholder {
                                    ProgressView()
                                        .frame(width: 50, height: 50)
                                }
                                .resizable()
                                .scaledToFit()
                                .frame(width: 100, height: 100)
                                .cornerRadius(10)
                        }
                    }
                }
                .padding()
                
                // ADD Button
                Button(action: addPackageToFirebase) {
                    HStack {
                        if isAdding {
                            ProgressView()
                        } else if isPackageAdded {
                            Text("Added!")
                                .font(.headline)
                                .foregroundColor(.white)
                        } else {
                            Text("Add Package - \(package.cost) points")
                                .font(.headline)
                                .foregroundColor(.white)
                        }
                    }
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(isPackageAdded ? Color.green : Color.blue)
                    .cornerRadius(10)
                    .disabled(points.points < package.cost)
                }
                .disabled(isAdding || isPackageAdded)
                .padding()
            }
        }
        
        
        .onAppear {
            fetchPetsCount()
            checkIfPackageAdded()
        }
    }
    
    private func fetchPetsCount() {
        // Look at the pet names path instead of the image paths.
        let ref = Database.database().reference(withPath: "NAME/\(userId)/PETS")
        
        ref.observeSingleEvent(of: .value) { snapshot in
            if let pets = snapshot.children.allObjects as? [DataSnapshot] {
                var maxIndex = -1
                for pet in pets {
                    let key = pet.key  // e.g. "PET0", "PET1", etc.
                    if key.hasPrefix("PET") {
                        let indexString = key.replacingOccurrences(of: "PET", with: "")
                        if let index = Int(indexString) {
                            maxIndex = max(maxIndex, index)
                        }
                    }
                }
                
                DispatchQueue.main.async {
                    // Set userPetsCount to the next available index.
                    self.userPetsCount = maxIndex + 1
                    print("Largest pet index found: \(maxIndex), next pet index: \(self.userPetsCount)")
                }
            } else {
                DispatchQueue.main.async {
                    self.userPetsCount = 0
                    print("No pets found, starting with PET0")
                }
            }
        }
    }
    
    /// Check if the package has already been added
    private func checkIfPackageAdded() {
        guard let firstState = states.first else { return }
        let ref = Database.database().reference(withPath: "\(firstState)_IMGS/\(userId)/PETS")
        
        ref.observeSingleEvent(of: .value) { snapshot in
            if let pets = snapshot.children.allObjects as? [DataSnapshot] {
                for pet in pets {
                    if let petData = pet.value as? [String: Any], petData[package.name] != nil {
                        DispatchQueue.main.async {
                            self.isPackageAdded = true
                        }
                        return
                    }
                }
            }
        }
    }
    
    /// Add the package to Firebase under each state path
    private func addPackageToFirebase() {
        if(points.points < package.cost){
            print("Not enough points to get package.")
            return
        }
        
        
        guard let userPetsCount = userPetsCount else {
            print("Pets count not available. Unable to add package.")
            return
        }
        
        let petIndex = "PET\(userPetsCount)" // New pet index
        let ref = Database.database().reference()
        
        isAdding = true
        
        let dispatchGroup = DispatchGroup()
        
        for (state, imageURL) in package.imageURLs {
            let imageID = imageURL.replacingOccurrences(of: DRIVE_BASE_URL, with: "") // Extract the image ID

            let statePath = "\(state)_IMGS/\(userId)/PETS/\(petIndex)"
            let data: [String: Any] = [
                package.name: String(imageID), // Add only the image ID under the package name
                "selected": [package.name: String(imageID)] // Mark the image as selected
            ]
            
            dispatchGroup.enter()
            ref.child(statePath).updateChildValues(data) { error, _ in
                if let error = error {
                    print("Failed to add package to \(state): \(error.localizedDescription)")
                } else {
                    print("Added package to \(state) under \(petIndex)")
                }
                dispatchGroup.leave()
            }
            
         
            
    
            if state != "HAPPY" &&
                state != "SAD"{
                    
                // Add a new pet score entry for the state
                let scorePath = "\(state)/\(userId)/PETS/\(petIndex)"
                
                dispatchGroup.enter()
                ref.child(scorePath).setValue(0) { error, _ in
                    if let error = error {
                        print("Failed to create pet score for \(state): \(error.localizedDescription)")
                    } else {
                        print("Created pet score for \(state) under \(petIndex)")
                    }
                    dispatchGroup.leave()
                }
                
            }
            
            
        }
        
        // Add a new pet score entry for the state
        let agePath = "AGE/\(userId)/PETS/\(petIndex)"
        let ageData: Int = 0
        
        dispatchGroup.enter()
        ref.child(agePath).setValue(ageData) { error, _ in
            if let error = error {
                print("Failed to create pet age for \(petIndex): \(error.localizedDescription)")
            } else {
                print("Created pet age for  \(petIndex)")
            }
            dispatchGroup.leave()
        }
        
        // Add a new pet score entry for the state
        let namePath = "NAME/\(userId)/PETS/\(petIndex)"
        
        dispatchGroup.enter()
        ref.child(namePath).setValue(petIndex) { error, _ in
            if let error = error {
                print("Failed to create pet name for \(petIndex): \(error.localizedDescription)")
            } else {
                print("Created pet name for  \(petIndex)")
            }
            dispatchGroup.leave()
        }
        
        
        // When all updates are complete
        dispatchGroup.notify(queue: .main) {
            isAdding = false
            isPackageAdded = true
            print("All images added for package: \(package.name)")
            WatchSessionManager.shared.sendUpdatePetsToWatch()
            points.decreasePoints(by: package.cost)
        }
    }
    
    
    

    func deleteAllNodes(completion: @escaping (Error?) -> Void) {
        guard let userId = Auth.auth().currentUser?.uid else {
            print("No user is currently logged in.")
            completion(NSError(domain: "", code: 401, userInfo: [NSLocalizedDescriptionKey: "No user is logged in."]))
            return
        }

        let topLevelPaths = [
            "AGE",
            "FOOD",
            "FOOD_IMGS",
            "HAPPY_IMGS",
            "NAME",
            "PLAY",
            "PLAY_IMGS",
            "POINTS",
            "SAD_IMGS",
            "SLEEP",
            "SLEEP_IMGS",
            "WATER",
            "WATER_IMGS"
        ]

        let ref = Database.database().reference()
        let dispatchGroup = DispatchGroup()

        for path in topLevelPaths {
            let nodePath = "\(path)/\(userId)"
            dispatchGroup.enter()
            
            ref.child(nodePath).removeValue { error, _ in
                if let error = error {
                    print("Failed to delete \(nodePath): \(error.localizedDescription)")
                } else {
                    print("Successfully deleted \(nodePath)")
                }
                dispatchGroup.leave()
            }
        }

        // Notify completion once all deletions are done
        dispatchGroup.notify(queue: .main) {
            completion(nil)
        }
    }
}
