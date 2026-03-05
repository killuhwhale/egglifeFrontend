import Foundation
import SwiftUI
import FirebaseAuth
import FirebaseDatabase
import Kingfisher


struct ImagePackage: Identifiable {
    let id: String
    let name: String
    let thumbnailURL: String
    let imageURLs: [String: String] // State to Image ID map
    let cost: Int
}


struct ShopView: View {
    @State private var packages: [ImagePackage] = [] // List of image packages
    @State private var addedPackages: [String: String] = [:]
    @StateObject private var petScores = PetScores.shared
    
    private var userId: String {
        Auth.auth().currentUser?.uid ?? "USER0"
    }
    
    var body: some View {
        
        List(packages.sorted { $0.name < $1.name }) { package in
            NavigationLink(destination: PackageDetailsView(package: package)) {
                HStack {
                    KFImage(URL(string: package.thumbnailURL))
                        .placeholder {
                            // Placeholder while loading
                            ProgressView()
                                .frame(width: 50, height: 50)
                        }
                        .resizable()
                        .scaledToFit()
                        .frame(width: 50, height: 50)
                        .cornerRadius(10)
                    
                    
                    Text("\(package.name) - \(package.cost) points")
                        .font(.headline)
                        .padding(.leading, 10)
                    
                    Spacer()
                    
                    // Check if for the selected pet, this package's name is present.
                    if addedPackages[package.name] != nil {
                        Text("Pet: \( petScores.allPetNames[addedPackages[package.name] ?? ""] ?? "")")
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundColor(.green)
                    }
                }
            }
        }
        .navigationTitle("Shop")
        .onAppear(perform: {
            loadPackages()
            loadAddedPackages()
        }) // Load packages on appear
    }
    
    /// Loads the added packages for the user's pets.
       private func loadAddedPackages() {
           // We'll check the PLAY_IMGS node (or change this to the appropriate state if needed).
           let ref = Database.database().reference(withPath: "PLAY_IMGS/\(Auth.auth().currentUser?.uid ?? "USER0")/PETS")
           
           ref.observeSingleEvent(of: .value) { snapshot in
               var fetched: [String: String] = [:]
               
               for child in snapshot.children.allObjects as? [DataSnapshot] ?? [] {
                   // Each child key is a pet index like "PET0", "PET1", etc.
                   let petKey = child.key
                   if let petData = child.value as? [String: Any] {
                       // Filter out "selected" and keys starting with "PLAY_UGC"
                       let packageNames = petData.keys.filter { key in
                           let lowerKey = key.lowercased()
                           return lowerKey != "selected" && !lowerKey.hasPrefix("play_ugc")
                       }
                       if(packageNames.count > 0){
                           let packageName = packageNames.first ?? ""
                           fetched[packageName] = petKey
                       }
                   }
               }
               
               DispatchQueue.main.async {
                   self.addedPackages = fetched
                   print("Fetched added packages: \(self.addedPackages)")
               }
           }
       }
    private func loadPackages() {
        let ref = Database.database().reference(withPath: "SHOP/PKGS") // Reference to your SHOP/PKGS node
        print("Loading Packages!")
        
        ref.observeSingleEvent(of: .value) { snapshot in
            print("snapshot: \(snapshot)")
            
            // Parse as [String: [String: String]]
            guard let data = snapshot.value as? [String: [String: String]] else {
                print("Failed to parse packages from RTDB.")
                return
            }
            
            var fetchedPackages: [ImagePackage] = []
            
            for (packageName, statesData) in data {
                var imageURLs: [String: String] = [:]
                let packageCost = imageURLs["cost"]
                
                for (state, imageID) in statesData {
                    // Construct the full URL for each image ID
                    let fullURL = "\(DRIVE_BASE_URL)\(imageID)"
                    imageURLs[state] = fullURL
                }
                
                // Extract a thumbnail URL (e.g., use "PLAY" as the thumbnail if available, fallback to any other state)
                let thumbnailURL = imageURLs["PLAY"] ?? imageURLs.values.first ?? ""
                
                if let intValue = Int(packageCost ?? "5000") {
                    print("The integer value is \(intValue)")
                    // Create the package object
                    let package = ImagePackage(
                        id: UUID().uuidString,
                        name: packageName,
                        thumbnailURL: thumbnailURL,
                        imageURLs: imageURLs,
                        cost: intValue
                    )
                    fetchedPackages.append(package)
                } else {
                    print("Conversion failed")
                    
                }
                
               
            }
            
            // Update the packages on the main thread
            DispatchQueue.main.async {
                self.packages = fetchedPackages
                print("Fetched packages: \(fetchedPackages)")
            }
        }
    }

}
