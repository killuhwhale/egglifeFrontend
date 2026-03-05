import SwiftUI
import UserNotifications

//struct AnimatedImageView: View {
//    let state: String
//    let frameIndex: Int
//
//    var body: some View {
//        let frameName = "\(state)_frame_\(frameIndex)"
//        if let image = UIImage(named: frameName) {
//            Image(uiImage: image)
//                .resizable()
//                .scaledToFit()
//                .cornerRadius(20)
//        } else {
//            // Fallback in case image is missing
//            Color.gray.frame(width: 100, height: 100)
//        }
//    }
//}



struct ContentView: View {

    @StateObject private var points = Points.shared // Use the singleton Points instance
    @State private var token: String = "No token received"
    @StateObject private var petScores1 = PetScores.shared
//    @StateObject private var animationViewModel = AnimationViewModel() // Adjust frame count as needed
    @EnvironmentObject var authStateManager: AuthStateManager
    
    private let screenBounds = WKInterfaceDevice.current().screenBounds
    private let isSmallWatch = WKInterfaceDevice.current().screenBounds.width < 200 // Example for 41mm
    let INC_SCORE_AMOUNT = 2
    
    // Helper function to format Firestore data
    private func formatData(_ data: [String: Any]) -> String {
        return data.map { "\($0.key): \($0.value)" }.joined(separator: ", ")
    }
    
    var body: some View {
        if authStateManager.isSignedIn {
            VStack(spacing: -2) {
                // Top Row: Age and Points
                Text("Age: \(petScores1.age)")
                  .font(.system(size: isSmallWatch ? 11 : 12, weight: .bold, design: .rounded)) // Adjust font size for smaller watches
                  .foregroundColor(.green)
                Text("Points: \(points.points)")
                  .font(.system(size: isSmallWatch ? 11 : 12, weight: .bold, design: .rounded)) // Adjust font size for smaller watches
                  .foregroundColor(.green)

                  // Pet Name View
                  PetNameView()
                      
       

                CustomAsyncImageView(imageURL: petScores1.image)
                
                    .frame(width: 100, height: 100)
                    .onAppear(){
                        petScores1.fetchSelectedImages()
                    }

         
                HStack(spacing: -16) {
                    MetricButton(title: "Feed", value: petScores1.foodScore, action: {
                        petScores1.incrementScore(path: .food, amount: INC_SCORE_AMOUNT)
                    })
                    
                    MetricButton(title: "Water", value: petScores1.waterScore, action: {
                        petScores1.incrementScore(path: .water, amount: INC_SCORE_AMOUNT)
                    })

                    MetricButton(title: "Play", value: petScores1.playScore, action: {
                        petScores1.incrementScore(path: .play, amount: INC_SCORE_AMOUNT)
                    })

                    MetricButton(title: "Sleep", value: petScores1.sleepScore, action: {
                        petScores1.incrementScore(path: .sleep, amount: INC_SCORE_AMOUNT)
                    })
                }
            }
            .onAppear {
                petScores1.startPollingScores() // Start polling for scores when the view appears
                points.startPollingPoints()
            }
            .onDisappear {
                petScores1.stopPollingScores() // Stop polling for scores when the view disappears
                points.stopPollingPoints()
            }
            
        } else {
            Text("Go to companion app to sign in")
                .font(.system(size: 11, weight: .bold, design: .rounded))
                .foregroundColor(.green)
        }
      
    }
}

#Preview {
    ContentView()
}


struct MetricButton: View {
    let title: String
    let value: Int
    let action: () -> Void

    var body: some View {
        VStack {
            Text(title)
                .font(.system(size: 10, weight: .bold))
            Text("\(value)")
                .font(.system(size: 12))
        }
        .padding()
        .background(Circle().fill(Color.blue.opacity(0.3)))
        .frame(width: 60, height: 60)
        .onTapGesture {
            action()
        }
    }
}
