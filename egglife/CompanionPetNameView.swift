import SwiftUI
import Foundation

struct CompanionPetNameView: View {
    @ObservedObject private var petScores = PetScores.shared // Observe changes in PetScores
    
    // Use UIScreen for device sizing instead of WKInterfaceDevice.
    private let screenBounds = UIScreen.main.bounds
    private let isSmallDevice = UIScreen.main.bounds.width < 375 // e.g. iPhone SE size
    
    var body: some View {
        VStack {
            if petScores.allPetNames.isEmpty {
                Text("Loading pet names...")
                    .onAppear {
//                        petScores.fetchAllPetNames()
                    }
            } else {
                ScrollViewReader { scrollProxy in
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 10) {
                            ForEach(petScores.allPetNames.keys.sorted(), id: \.self) { petID in
                                let petName = petScores.allPetNames[petID] ?? petID
                                
                                Text(petName)
                                    .font(.system(size: isSmallDevice ? 8 : 14))
                                    .padding(4)
                                    .background(
                                        petScores.currentPet == petID
                                            ? Color.blue.opacity(0.6)
                                            : Color.gray.opacity(0.42 )
                                    )
                                    .cornerRadius(8)
                                    .onTapGesture {
                                        petScores.changePet(pet: petID)
                                    }
                            }
                        }
                        .padding()
                    }
                    .onChange(of: petScores.currentPet) { newPet in
                        withAnimation {
                            scrollProxy.scrollTo(newPet, anchor: .center)
                        }
                    }
                }
                .frame(height: 35) // Adjust the height as needed
            }
        }
        .onAppear {
            petScores.fetchAllPetNames()
        }
    }
}


