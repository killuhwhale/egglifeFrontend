import Foundation
import SwiftUI
import FirebaseAuth
import FirebaseDatabase
import Kingfisher

var DRIVE_BASE_URL = "https://drive.usercontent.google.com/download?id="
var STORAGE_BASE_URL = "https://storage.googleapis.com/YOUR_FIREBASE_STORAGE_BUCKET/"
//UGC/image_1735101306258.png

struct CompanionAppStateSelectionView: View {
    @State private var selectedPet: String = "PET0" // Default pet
    @State private var selectedState: String = "PLAY" // Default state
    @State private var selectedImages: [String: [String: String]] = [:] // Map of pets -> states -> selected image ID
    @State private var ownedImages: [String: String] = [:] // Map of owned imageID to URL
    @State private var pets: [String] = [] // List of available pets
    @State private var isDataLoaded = false // Track if user data has been loaded
    @State private var tempPetName: String = "" // Temporary name for editing
    @State private var allPetNames: [String: String] = [:]
    @State private var navigateToCreateImageView = false // Navigation trigger
    @State private var petDetailsForNavigation: (petIndex: String, state: String)? = nil // Details for navigation
    @State private var imageIDForNavigation: String? = nil // Image ID for navigation
    @State private var showDeleteConfirmation: Bool = false
    @StateObject private var petScores1 = PetScores.shared
    @State private var petPrompt: String = ""
    @State private var petPrompts: [String: String] = [:]

    @EnvironmentObject var userManager: UserManager
    
    private var userId: String {
        Auth.auth().currentUser?.uid ?? "USER0"
    }
    
    private var firebasePath: String {
        "\(selectedState)_IMGS/\(userId)/PETS/\(selectedPet)"
    }
    
    
    
    private func updateTempName(){
        tempPetName = allPetNames[selectedPet] ?? ""
    }
    
    var body: some View {
        VStack(spacing: 0) {
            if(petScores1.allPetNames.isEmpty){
                Text("No Pets")
            }else{
                
                
                // Toolbar for pet selection
                HStack {
                    Picker("Select Pet", selection: $selectedPet) {
                        if allPetNames.isEmpty {
                            ProgressView("Loading pet names...")
                        } else {
                            ForEach(pets, id: \.self) { petKey in
                                if let petName = allPetNames[petKey] {
                                    Text(petName).tag(petKey) // Show the pet name
                                } else {
                                    Text(petKey).tag(petKey) // Fallback to key if name isn't available
                                }
                            }
                        }
                    }
                    .pickerStyle(SegmentedPickerStyle())
                    .onChange(of: selectedPet) {
                        loadUserImages()
                        updateTempName()
                    }
                    .padding()
                }
                .background(Color(UIColor.systemGray6))
                .onAppear {
                    fetchAndListenForPetNames()
                }
                
                // Petname Edit TextField
                HStack {
                    TextField("Pet Name", text: $tempPetName, onCommit: {
                        updatePetName()
                    })
                    .textFieldStyle(RoundedBorderTextFieldStyle())
                    .padding()
                    
                    Button(action: {
                        showDeleteConfirmation = true
                    }) {
                        Image(systemName: "trash.fill")
                            .resizable()
                            .frame(width: 24, height: 24)
                            .foregroundColor(.red)
                            .padding(8)
                            .background(Color.white.opacity(0.8))
                            .clipShape(Circle())
                    }
                    
                }
                
                
                
                // Toolbar for state selection
                HStack {
                    Picker("Select State", selection: $selectedState) {
                        Text("Play").tag("PLAY")
                        Text("Food").tag("FOOD")
                        Text("Sleep").tag("SLEEP")
                        Text("Water").tag("WATER")
                        Text("Happy").tag("HAPPY")
                        Text("Sad").tag("SAD")
                    }
                    .pickerStyle(SegmentedPickerStyle())
                    .onChange(of: selectedState) { _ in
                        loadUserImages()
                    }
                    .padding()
                }
                .background(Color(UIColor.systemGray6))
                
                
                
                // New Section: Pet Prompt Input
                VStack(alignment: .leading, spacing: 8) {
                    Text("Enter Personality for Pet:")
                        .font(.headline)
                    TextEditor(text: $petPrompt)
                        .frame(height: 100)
                        .overlay(
                            RoundedRectangle(cornerRadius: 8)
                                .stroke(Color.gray, lineWidth: 1)
                        )
                        .padding([.leading, .trailing])
                    
                    Button(action: sendPetPrompt) {
                        Text("Update Personality")
                            .font(.headline)
                            .padding()
                            .frame(maxWidth: .infinity)
                            .background(Color.green)
                            .foregroundColor(.white)
                            .cornerRadius(10)
                    }
                    .padding([.leading, .trailing, .bottom])
                }
                
                Divider() // Divider between toolbar and content
                
                // Display Owned Images
                if isDataLoaded {
                    ScrollView(.vertical) {
                        LazyVGrid(columns: [GridItem(.adaptive(minimum: 150), spacing: 16)], spacing: 16) {
                            ForEach(ownedImages.values.sorted(), id: \.self) { imageID in
                                VStack {
                                    let isStorageImage = imageID.starts(with: "UGC/")
                                    
                                    let baseURL = isStorageImage ? STORAGE_BASE_URL : DRIVE_BASE_URL
                                    let fullURL = "\(baseURL)\(imageID)"
                                    
                                    KFImage(URL(string: fullURL))
                                        .resizable()
                                        .scaledToFit()
                                        .frame(width: 175, height: 175)
                                        .cornerRadius(10)
                                        .onLongPressGesture {
                                            navigateToCreateImageView = true
                                            petDetailsForNavigation = (selectedPet, selectedState)
                                            imageIDForNavigation = imageID
                                        }
                                        .onAppear(){
                                            print("fullURL: \(fullURL)")
                                            
                                        }
                                        .simultaneousGesture(DragGesture())
                                    
                                    if getOutlineColor(for: imageID) == .green {
                                        Button(action: {}) {
                                            Text("Selected")
                                                .font(.caption)
                                                .padding(5)
                                                .background(Color.purple)
                                                .foregroundColor(.white)
                                                .cornerRadius(5)
                                        }
                                        .disabled(true)
                                        .onLongPressGesture {
                                            navigateToCreateImageView = true
                                            petDetailsForNavigation = (selectedPet, selectedState)
                                            imageIDForNavigation = imageID
                                        }
                                        .simultaneousGesture(DragGesture())
                                    } else {
                                        Button(action: {
                                            selectImage(imageID: imageID)
                                        }) {
                                            Text("Select")
                                                .font(.caption)
                                                .padding(5)
                                                .background(Color.blue)
                                                .foregroundColor(.white)
                                                .cornerRadius(5)
                                        }
                                    }
                                }
                                .padding(4)
                                .simultaneousGesture(DragGesture())
                            }
                        }
                        .padding()
                    }
                    
                } else {
                    Spacer()
                    ProgressView("Loading images...")
                    Spacer()
                }
                
               
            }
        }
        .onAppear {
            fetchAvailablePets()
            fetchPetPrompts()
        }
        .alert(isPresented: $showDeleteConfirmation) {
            Alert(
                title: Text("Delete Pet"),
                message: Text("Are you sure you want to delete this pet? This action cannot be undone."),
                primaryButton: .destructive(Text("Delete")) {
                    // Call your delete function when the user confirms
                    deletePet(petIndex: selectedPet)
                },
                secondaryButton: .cancel()
            )
        }
        .background(
            NavigationLink(
                destination: petDetailsForNavigation != nil && imageIDForNavigation != nil ?
                AnyView(CreateImageView(
                    petIndex: petDetailsForNavigation!.petIndex,
                    state: petDetailsForNavigation!.state,
                    allPetNames: allPetNames,
                    imageID: imageIDForNavigation!
                    
                )) : nil,
                isActive: $navigateToCreateImageView,
                label: { EmptyView() }
            )
        )
    }
    
    private func fetchPetPrompts() {
        let ref = Database.database().reference(withPath: "USER_PET_PROMPTS/\(userId)/PETS/")
        
        ref.observeSingleEvent(of: .value) { snapshot in
            var fetchedPrompts: [String: String] = [:]
            
            // Iterate over each pet node.
            for child in snapshot.children.allObjects as? [DataSnapshot] ?? [] {
                // Expect the child value to be a dictionary.
                if let petData = child.value as? [String: Any],
                   let prompt = petData["prompt"] as? String {
                    fetchedPrompts[child.key] = prompt
                }
            }
            
            // Update on the main thread.
            DispatchQueue.main.async {
                self.petPrompts = fetchedPrompts
                self.petPrompt = petPrompts[self.selectedPet] ?? ""
                print("Fetched pet prompts: \(fetchedPrompts)")
            }
        }
    }
    
    /// Sends the prompt to Firebase under the path: userPetPrompts/userId/pets/petIndex/prompt
    private func sendPetPrompt() {
        let ref = Database.database().reference(withPath: "USER_PET_PROMPTS/\(userId)/PETS/\(selectedPet)/prompt")
        ref.setValue(petPrompt) { error, _ in
            if let error = error {
                print("Error sending pet prompt: \(error.localizedDescription)")
            } else {
                print("Pet prompt sent successfully.")
            }
        }
    }
    
    /// Fetch available pets
    private func fetchAvailablePets() {
        let ref = Database.database().reference(withPath: "NAME/\(userId)/PETS")
        
        ref.observeSingleEvent(of: .value) { snapshot in
            if let petsData = snapshot.children.allObjects as? [DataSnapshot] {
                DispatchQueue.main.async {
                    self.pets = petsData.map { $0.key }
                    self.selectedPet = self.pets.first ?? "PET0" // Default to the first pet
                    self.loadSelectedImages()
                }
            } else {
                print("No pets found.")
                DispatchQueue.main.async {
                    self.pets = ["PET0"] // Default to PET0 if no pets are found
                }
            }
        }
    }
    
    private func deletePet(petIndex:  String) {
        // We need to remove these 4 main paths from firebase realtime database using the ios SDK
        // Scores and Images are actually 6 paths each for each state the pet can be in.
        // We want to delete a total of 14 path based on the userid and pet index, we want to delete anything under this path
        // Remove Scores => [FOOD|HAPPY|PLAY|SAD|SLEEP|WATER]/\(userId)/PETS/\(petIndex)
        // Remove Names => NAME/\(userId)/PETS/\(petIndex)
        // Remove Age => AGE/\(userId)/PETS/\(petIndex)
        // Remove Images => [FOOD_IMGS|HAPPY_IMGS|PLAY_IMGS|SAD_IMGS|SLEEP_IMGS|WATER_IMGS]/\(userId)/PETS/\(petIndex)
        
        //TODO() Send request to backend to delete UserGenerated content at endpoint deleteUserGeneratedImages
        
        
        
        
        // Define the states for scores and images
        let scoreStates = ["FOOD", "PLAY", "SLEEP", "WATER"]
        let imageStates = ["FOOD_IMGS", "HAPPY_IMGS", "PLAY_IMGS", "SAD_IMGS", "SLEEP_IMGS", "WATER_IMGS"]
        
        // Get a reference to the root of the database
        let dbRef = Database.database().reference()
        
        // Remove score paths
        for state in scoreStates {
            let path = "\(state)/\(userId)/PETS/\(petIndex)"
            dbRef.child(path).removeValue { error, _ in
                if let error = error {
                    print("Error removing score for \(state): \(error.localizedDescription)")
                } else {
                    print("Successfully removed score for \(state)")
                }
            }
        }
        
        // Remove the pet's name
        let namePath = "NAME/\(userId)/PETS/\(petIndex)"
        dbRef.child(namePath).removeValue { error, _ in
            if let error = error {
                print("Error removing pet name: \(error.localizedDescription)")
            } else {
                print("Successfully removed pet name")
            }
        }
        
        // Remove the pet's age
        let agePath = "AGE/\(userId)/PETS/\(petIndex)"
        dbRef.child(agePath).removeValue { error, _ in
            if let error = error {
                print("Error removing pet age: \(error.localizedDescription)")
            } else {
                print("Successfully removed pet age")
            }
        }
        
        // Remove image paths
        for state in imageStates {
            let path = "\(state)/\(userId)/PETS/\(petIndex)"
            dbRef.child(path).removeValue { error, _ in
                if let error = error {
                    print("Error removing images for \(state): \(error.localizedDescription)")
                } else {
                    print("Successfully removed images for \(state)")
                }
            }
        }
        
        deleteUserGeneratedImages(petIndex: petIndex)
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
            refreshPetNamesAndSelection()
        }
    }
    
    
    private func deleteUserGeneratedImages(petIndex: String) {
        guard let url = URL(string: "\(SERVER_BASEURL)/deleteUserGeneratedImages") else {
            print("Invalid API URL for deletion")
            return
        }
        
        let requestBody: [String: Any] = [
            "userID": Auth.auth().currentUser?.uid ?? "USER0",
            "petIndex": petIndex
        ]
        
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        
        do {
            request.httpBody = try JSONSerialization.data(withJSONObject: requestBody, options: [])
        } catch {
            print("Error serializing request body: \(error.localizedDescription)")
            return
        }
        
        URLSession.shared.dataTask(with: request) { data, response, error in
            if let error = error {
                print("Failed to send delete request: \(error.localizedDescription)")
                return
            }
            
            guard let data = data else {
                print("No data received from delete request")
                return
            }
            
            do {
                if let json = try JSONSerialization.jsonObject(with: data, options: []) as? [String: Any],
                   let message = json["message"] as? String {
                    print("Delete response: \(message)")
                } else {
                    print("Unexpected response format: \(String(data: data, encoding: .utf8) ?? "N/A")")
                }
            } catch {
                print("Error parsing delete response: \(error.localizedDescription)")
            }
        }.resume()
    }
    
    
    /// Refreshes the list of available pets and updates the selected pet if necessary.
    private func refreshPetNamesAndSelection() {
        let ref = Database.database().reference(withPath: "NAME/\(userId)/PETS")
        ref.observeSingleEvent(of: .value) { snapshot in
            var newPetNames: [String: String] = [:]
            var newPets: [String] = []
            
            for child in snapshot.children.allObjects as? [DataSnapshot] ?? [] {
                newPets.append(child.key)
                if let name = child.value as? String {
                    newPetNames[child.key] = name
                }
            }
            
            DispatchQueue.main.async {
                self.allPetNames = newPetNames
                self.pets = newPets
                print("Updated pet names: \(newPetNames)")
                
                // If the currently selected pet was deleted, select the first available pet.
                if !newPets.contains(self.selectedPet) {
                    if let firstPet = newPets.first {
                        self.selectedPet = firstPet
                        self.updateTempName()
                        print("Selected pet updated to: \(firstPet)")
                    } else {
                        // If no pets remain, default to a placeholder.
                        self.selectedPet = "PET0"
                        self.tempPetName = ""
                        print("No pets available; defaulting to PET0")
                    }
                }
            }
        }
    }
    
    
    func fetchAndListenForPetNames() {
        let ref = Database.database().reference(withPath: "NAME/\(userId)/PETS")
        
        ref.observe(.value) { snapshot in
            var fetchedPetNames: [String: String] = [:]
            
            if let nameData = snapshot.children.allObjects as? [DataSnapshot] {
                print("NAMEDATA: \(nameData)")
                for petSnapshot in nameData {
                    print("petSnapshot: \(petSnapshot) -\(petSnapshot.key) -\(petSnapshot.value) - ")
                    let petID = petSnapshot.key
                    fetchedPetNames[petID] = petSnapshot.value as! String
                    print("Update fetchedPetNames: \(fetchedPetNames)")
                }
                
                DispatchQueue.main.async {
                    self.allPetNames = fetchedPetNames
                    print("fetchedPetNames: \(self.allPetNames) - \(fetchedPetNames)")
                    self.updateTempName()
                }
            } else {
                print("No pets found or failed to parse snapshot.")
                DispatchQueue.main.async {
                    self.allPetNames = ["PET0": "PET0"] // Default to PET0 if no pets are found
                }
            }
        }
    }
    
    
    private func updatePetName() {
        let ref = Database.database().reference(withPath: "NAME/\(userId)/PETS/\(selectedPet)")
        
        print("Updating pet name to \(tempPetName) for pet: \(selectedPet)")
        
        ref.setValue(tempPetName) { error, _ in
            if let error = error {
                print("Failed to update pet name: \(error.localizedDescription)")
            } else {
                print("Updated pet name to \(self.tempPetName)")
                WatchSessionManager.shared.sendUpdatePetNamesToWatch()
            }
        }
    }
    
    /// Fetch all selected images for all pets across all states
    private func loadSelectedImages() {
        let dispatchGroup = DispatchGroup()
        var tempSelectedImages: [String: [String: String]] = [:]
        
        // Define the states we want to iterate through
        let states = ["PLAY", "FOOD", "SLEEP", "WATER", "HAPPY", "SAD"]
        
        print("Loading selected images for PETS: \(pets)")
        
        for pet in pets {
            for state in states {
                let ref = Database.database().reference(withPath: "\(state)_IMGS/\(userId)/PETS/\(pet)/selected")
                
                dispatchGroup.enter()
                ref.observeSingleEvent(of: .value) { snapshot in
                    if let selectedData = snapshot.value as? [String: String] {
                        // Initialize the map for the pet if needed
                        if tempSelectedImages[pet] == nil {
                            tempSelectedImages[pet] = [:]
                        }
                        
                        // Extract the selected image ID for the state
                        if let imageID = selectedData.values.first { // Assuming there's only one value for "selected"
                            tempSelectedImages[pet]?[state] = imageID
                        } else {
                            print("No image ID found for \(state) under \(pet)")
                        }
                    } else {
                        print("No selected data found for \(state) under \(pet)")
                    }
                    dispatchGroup.leave()
                }
            }
        }
        
        // Notify the main thread once all asynchronous calls are completed
        dispatchGroup.notify(queue: .main) {
            self.selectedImages = tempSelectedImages
            print("Fetched selected images: \(self.selectedImages)")
            self.loadUserImages()
        }
    }
    
    
    
    /// Fetch owned images for the selected state and pet
    private func loadUserImages() {
        isDataLoaded = false
        let ref = Database.database().reference(withPath: firebasePath)
        
        ref.observeSingleEvent(of: .value) { snapshot in
            if let data = snapshot.value as? [String: Any] {
                DispatchQueue.main.async {
                    self.ownedImages = data.compactMapValues { $0 as? String }
                    print("Owned images for state \(self.selectedState) and pet \(self.selectedPet): \(self.ownedImages)")
                    self.isDataLoaded = true
                }
            } else {
                print("No owned images found for state \(self.selectedState) and pet \(self.selectedPet)")
                DispatchQueue.main.async {
                    self.ownedImages = [:]
                    self.isDataLoaded = true
                }
            }
        }
    }
    
    /// Set the selected image in Firebase
    private func selectImage(imageID: String) {
        print("Selecting/ updating selected img: \(selectedState) - \(imageID)")
        //        let ref = Database.database().reference(withPath: "\(selectedState)_IMGS/\(userId)/PETS/\(selectedPet)/selected")
        //        let data: [String: Any] = [
        //            selectedState: imageID // Use imageID directly
        //        ]
        //
        //        ref.updateChildValues(data) { error, _ in
        //            if let error = error {
        //                print("Failed to select image in Firebase: \(error.localizedDescription)")
        //            } else {
        //                print("Image \(imageID) selected for state \(self.selectedState) and pet \(self.selectedPet)")
        //                self.selectedImages[self.selectedPet]?[self.selectedState] = imageID
        //                WatchSessionManager.shared.sendUpdateSelectedImgsToWatch()
        //            }
        //        }
        
        
        
        let ref = Database.database().reference(withPath: "\(selectedState)_IMGS/\(userId)/PETS/\(selectedPet)/selected")
        
        // First, remove any existing data
        ref.removeValue { error, _ in
            if let error = error {
                print("Error removing previous data: \(error.localizedDescription)")
            } else {
                // Now set the new data
                let data: [String: Any] = [
                    selectedState: imageID // Use imageID directly
                ]
                ref.setValue(data) { error, _ in
                    if let error = error {
                        print("Error setting new value: \(error.localizedDescription)")
                    } else {
                        print("Image \(imageID) successfully selected for state \(self.selectedState) and pet \(self.selectedPet)")
                        self.selectedImages[self.selectedPet]?[self.selectedState] = imageID
                        WatchSessionManager.shared.sendUpdateSelectedImgsToWatch()
                    }
                }
            }
        }
    }
    
    /// Determine the outline color for an image based on ownership and selection status
    private func getOutlineColor(for imageID: String) -> Color {
        //        print("ImageID: \(imageID)")
        //        print("GetOutline Color selectedImages: \(selectedImages)")
        
        
        if let selectedForPet = selectedImages[selectedPet]?[selectedState], selectedForPet == imageID {
            return .green // Currently selected image
        } else if ownedImages.values.contains(imageID) {
            return .blue // Owned but not selected
        } else {
            return .red // Not owned
        }
    }
}
