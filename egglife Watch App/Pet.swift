import Foundation
import SwiftUI
import UserNotifications

class Pet: ObservableObject {
    @Published var feed: Int = 50
    @Published var water: Int = 50
    @Published var play: Int = 50
    @Published var sleep: Int = 50
    @Published var age: Int = 0
    @Published var image: String = "HappyPet"

    
    private func decreaseMetrics() {
    
        feed = max(0, feed - 2)
        water = max(0, water - 3)
        play = max(0, play - 4)
        sleep = max(0, sleep - 1)
        
        if feed == 0 || water == 0 || play == 0 || sleep == 0 {
            sendNotification(message: "Your pet needs attention!")
        }
       
    }

    private func updateImage() {
        if feed < 20 || water < 20 || play < 20 || sleep < 20 {
            image = "SadPet"
        } else {
            image = "HappyPet"
        }
    }

    func ageUp() {
        age += 1
        sendNotification(message: "Happy Birthday to your pet! It's now \(age) years old!")
    }

    func feedPet() {
       feed = min(100, feed + 20)
       updateImage()
   }

   func waterPet() {
       water = min(100, water + 20)
       updateImage()
   }

   func playWithPet() {
       play = min(100, play + 20)
       updateImage()
   }

   func putPetToSleep() {
       sleep = min(100, sleep + 20)
       updateImage()
   }
    
    func hasPetDied()  {
        if(feed == 0 && water == 0 && play == 0 && sleep == 0){
            // Send pet died notification
            sendNotification(message: "Your pet has fainted!")
        }
    }

    private func sendNotification(message: String) {
        let content = UNMutableNotificationContent()
        content.title = "Pet Alert"
        content.body = message
        content.sound = .default

        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 1, repeats: false)
        let request = UNNotificationRequest(identifier: UUID().uuidString, content: content, trigger: trigger)
        UNUserNotificationCenter.current().add(request)
    }
    
    
}

