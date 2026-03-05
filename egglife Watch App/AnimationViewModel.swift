import Foundation
import Combine
import SwiftUI

// Create Map to Hold FrameCounts and ge based on STATE

class AnimationViewModel: ObservableObject {
    @Published var frameIndex: Int = 0
    private var timer: Timer?
    private var frameCount: Int
    private let interval: TimeInterval

    init(interval: TimeInterval = 0.1) {
        self.frameCount = frameCountMap[currentState] ?? 0
        self.interval = interval
    }
    
    /// Map holding the frame count for each state
   private let frameCountMap: [String: Int] = [
       "Hungry": 8,
       "Tired":11,
       "Thirsty":20,
       "Bored":11,
       "Happy":30,
       "Sad":31,
   ]

    private(set) var currentState: String = "Hungry" // Default state

    /// Updates the current animation state and frame count
   func updateState(to newState: String) {
       stopAnimation() // Stop the current animation
       currentState = newState
       self.frameCount = frameCountMap[newState] ?? 0 // Update the frame count based on the new state
       startAnimation() // Restart animation with the new state
   }

    /// Starts the animation
    func startAnimation() {
        stopAnimation() // Ensure no duplicate timers are running
        frameIndex = 0
        timer = Timer.scheduledTimer(withTimeInterval: interval, repeats: true) { [weak self] _ in
            guard let self = self else { return }
            if self.frameIndex < self.frameCount - 1 {
                self.frameIndex += 1
            } else {
//                self.stopAnimation()
                self.frameIndex = 0
            }
        }
    }

    /// Stops the animation
    func stopAnimation() {
        timer?.invalidate()
        timer = nil
    }
}
