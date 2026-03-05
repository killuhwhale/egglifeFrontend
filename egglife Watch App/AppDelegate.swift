import Foundation
import WatchKit
import Firebase
import FirebaseAuth
import UserNotifications
import FirebaseCore

class AppDelegate: NSObject, WKApplicationDelegate, UNUserNotificationCenterDelegate {
    
    // Computed property for userId
    private var userId: String {
        return Auth.auth().currentUser?.uid ?? "USER0"
    }
    
    func applicationDidFinishLaunching() {
        // Configure Firebase
        
        print("Firebase configured in AppDelegate.")
        WatchSessionManager.shared
        
      
        requestNotificationAuthorization()
        registerForRemoteNotifications()
    }

    private func requestNotificationAuthorization() {
        let center = UNUserNotificationCenter.current()
        center.delegate = self
        center.requestAuthorization(options: [.alert, .sound, .badge]) { granted, error in
            if let error = error {
                print("Failed to request notification authorization: \(error.localizedDescription)")
            } else {
                print("Notification authorization granted: \(granted)")
            }
        }
    }

    private func registerForRemoteNotifications() {
        WKExtension.shared().registerForRemoteNotifications()
    }

    func didRegisterForRemoteNotifications(withDeviceToken deviceToken: Data) {
        let token = deviceToken.map { String(format: "%02.2hhx", $0) }.joined()
        print("Watch App registered for remote notifications with token: \(token)")
        
        // Save the token to Firebase RTDB
        saveDeviceTokenToFirebase(token: token)
    }

    func didFailToRegisterForRemoteNotificationsWithError(_ error: Error) {
        print("Failed to register for remote notifications: \(error.localizedDescription)")
    }

    private func saveDeviceTokenToFirebase(token: String) {
        // Step 1: Get the Firebase Auth token
        getFirebaseAuthToken { [weak self] firebaseAuthToken in
            guard let self = self, let firebaseAuthToken = firebaseAuthToken else {
                print("Failed to fetch Firebase Auth token.")
                return
            }
            
            // Step 2: Construct the API endpoint
            let urlPath = "\(baseURL)/APNTokens/\(self.userId).json?auth=\(firebaseAuthToken)"
            guard let url = URL(string: urlPath) else {
                print("Invalid URL for saving device token.")
                return
            }

            // Step 3: Create the JSON payload
            let payload: [String: String] = [
                token: token // Using UUID as a key to store the token
            ]
            
            // Serialize the payload to JSON
            guard let jsonData = try? JSONSerialization.data(withJSONObject: payload, options: []) else {
                print("Failed to serialize token payload.")
                return
            }

            // Step 4: Create the HTTP request
            var request = URLRequest(url: url)
            request.httpMethod = "PATCH" // Use PATCH to append the token instead of overwriting the path
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
            request.httpBody = jsonData

            // Step 5: Execute the HTTP request
            URLSession.shared.dataTask(with: request) { data, response, error in
                if let error = error {
                    print("Failed to save device token: \(error.localizedDescription)")
                    return
                }
                
                guard let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode == 200 else {
                    print("Failed to save device token. HTTP response: \(String(describing: response))")
                    return
                }

                print("Device token saved successfully to Firebase.")
            }.resume()
        }
    }
    

    // Handle incoming notifications
    func userNotificationCenter(_ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse, withCompletionHandler completionHandler: @escaping () -> Void) {
        print("Notification received: \(response.notification.request.content.userInfo)")
        completionHandler()
    }
  
    // Async alternative for handling notifications (for watchOS 10 and later)
    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification
    ) async -> UNNotificationPresentationOptions {
        print("Async Notification received while app is in foreground: \(notification.request.content.userInfo)")
        return [.alert, .sound, .badge]
    }
    
    
    
    
}
