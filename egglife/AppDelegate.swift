import Foundation
import UIKit
import Firebase
import FirebaseDatabase
import FirebaseAuth
import UserNotifications


class AppDelegate: NSObject, UIApplicationDelegate {
    func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
    ) -> Bool {
        // Configure Firebase
        
        
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) { granted, error in
           print("Permissions fired?!?!?!?!?")
            if granted {
               DispatchQueue.main.async {
                   UIApplication.shared.registerForRemoteNotifications()
               }
           } else {
               print("Push notification permission denied.")
           }
       }
        return true
    }
    
    // Handle device token registration
    func application(_ application: UIApplication, didRegisterForRemoteNotificationsWithDeviceToken deviceToken: Data) {
        let tokenParts = deviceToken.map { data in String(format: "%02.2hhx", data) }.joined()
        print("Device Token: \(tokenParts)")
        // Send this token to your Node.js server
//        self.storeDeviceTokenInFirebase(token: tokenParts)
    }

    // Handle registration error
    func application(_ application: UIApplication, didFailToRegisterForRemoteNotificationsWithError error: Error) {
        print("Failed to register for remote notifications:", error)
    }
    
    
    /// Function to store the device token in Firebase Realtime Database
//    private func storeDeviceTokenInFirebase(token: String) {
//        guard let userId = Auth.auth().currentUser?.uid else {
//            print("User not authenticated. Cannot store token.")
//            return
//        }
//        
//        // Path in the database: APNTokens/USER0
//        let ref = Database.database().reference().child("APNTokens").child(userId)
//        
//        // Use the token as a key in the dictionary
//        ref.child(token).setValue(true) { error, _ in
//            if let error = error {
//                print("Failed to save device token: \(error.localizedDescription)")
//            } else {
//                print("Device token added successfully: \(token)")
//            }
//        }
//    }

    
    
}
