import Foundation
import SwiftUI

struct PetNameView: View {
    @ObservedObject private var petScores = PetScores.shared // Observe changes in PetScores

    @State private var isEditing = false // Track whether the user is editing the name
    @State private var tempPetName = "" // Temporary name for editing
    private let screenBounds = WKInterfaceDevice.current().screenBounds
    private let isSmallWatch = WKInterfaceDevice.current().screenBounds.width < 200 // Example for 41mm
    
    var body: some View {
        VStack {
            // Horizontal scroll list for pet names
            if petScores.allPetNames.isEmpty {
                Text("Loading pet names...")
                    .onAppear {
                        petScores.fetchAllPetNames()
                    }
            } else {
                ScrollViewReader { scrollProxy in
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 10) {
                            ForEach(petScores.allPetNames.keys.sorted(), id: \.self) { petID in
                                let petName = petScores.allPetNames[petID] ?? petID
                                
                                Text(petName)
                                    .font(.system(size: isSmallWatch ? 11 : 13))
                                    .padding()
                                    .background(petScores.currentPet == petID ? Color.green.opacity(0.6) : Color.red.opacity(0.8))
                                    .cornerRadius(8)
                                    .onTapGesture {
                                        petScores.changePet(pet: petID) // Change to the selected pet
                                    }
                            }
                        }
                        .padding()
                    }
                    .onChange(of: petScores.currentPet) { newPet in
                        scrollProxy.scrollTo(newPet, anchor: .center)
                    }
                }
                .frame(height: 50) // Adjust height as needed
            }
            
            
            
        }
    }
}
