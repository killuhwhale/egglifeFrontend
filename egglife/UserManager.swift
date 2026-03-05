import Foundation
import Combine
import FirebaseAuth
import WatchConnectivity

//var SERVER_BASEURL = "http://localhost:3005" // idk if this works  but itd be nice
var SERVER_BASEURL = "YOUR_SERVER_BASEURL"

class UserManager: ObservableObject {
    @Published var isSignedIn: Bool = false

    init() {
        // Check the current user's authentication state
        self.isSignedIn = Auth.auth().currentUser != nil

        // Listen for authentication state changes
        Auth.auth().addStateDidChangeListener { [weak self] _, user in
            DispatchQueue.main.async {
                self?.isSignedIn = (user != nil)
            }
        }
    }
    
    
    
    func sendTokenToWatch(token: String) {
        WatchSessionManager.shared.sendTokenToWatch(token)
    }
    
    
    func createTokenOnServer() {
        guard let user = Auth.auth().currentUser else {
            print("User is not authenticated.")
            return
        }

        // Get the Firebase ID token
        user.getIDTokenForcingRefresh(true)  { idToken, error in
            if let error = error {
                print("Error fetching ID token: \(error.localizedDescription)")
                return
            }

            guard let idToken = idToken else {
                print("Failed to retrieve ID token.")
                return
            }

            // Prepare the server URL
            let serverURL = URL(string: "\(SERVER_BASEURL)/generateCustomToken")!

            // Prepare the request
            var request = URLRequest(url: serverURL)
            request.httpMethod = "POST"
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")

            // Create the request body
            let requestBody: [String: Any] = ["idToken": idToken]
            guard let httpBody = try? JSONSerialization.data(withJSONObject: requestBody) else {
                print("Failed to encode request body.")
                return
            }
            request.httpBody = httpBody

            // Send the request
            let task = URLSession.shared.dataTask(with: request) { data, response, error in
                if let error = error {
                    print("Error sending token to server: \(error.localizedDescription)")
                    return
                }

                guard let data = data, let httpResponse = response as? HTTPURLResponse else {
                    print("No response from server.")
                    return
                }

                if httpResponse.statusCode == 200 {
                    // Parse the server response
                    if let responseBody = try? JSONSerialization.jsonObject(with: data, options: []) as? [String: Any],
                       let customToken = responseBody["customToken"] as? String {
                        print("Successfully received custom token: \(customToken)")
                        self.sendTokenToWatch(token: customToken)
                        // You can now send this customToken to your Watch app using WCSession
                    } else {
                        print("Failed to parse server response.")
                    }
                } else {
                    print("Server returned an error: \(httpResponse.statusCode)")
                    if let responseBody = String(data: data, encoding: .utf8) {
                        print("Error response body: \(responseBody)")
                    }
                }
            }
            task.resume()
        }
    }

    func signOut() {
        do {
            try Auth.auth().signOut()
            isSignedIn = false
        } catch {
            print("Error signing out: \(error.localizedDescription)")
        }
    }
}
