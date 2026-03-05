import Foundation
import FirebaseAuth
import Combine

class AuthStateManager: ObservableObject {
    @Published var isSignedIn: Bool = false

    // Singleton instance
    static let shared = AuthStateManager()

    // Private initializer to restrict instantiation
    private init() {
        // Check the initial sign-in state
        self.isSignedIn = Auth.auth().currentUser != nil
        print("User is signed in? \(self.isSignedIn) - \(Auth.auth().currentUser?.uid)")

        // Listen for authentication state changes
        Auth.auth().addStateDidChangeListener { [weak self] _, user in
            DispatchQueue.main.async {
                self?.isSignedIn = (user != nil)
            }
        }
    }

    func signOut() {
        do {
            try Auth.auth().signOut()
            self.isSignedIn = false
            print("User signed out successfully")
        } catch {
            print("Failed to sign out: \(error.localizedDescription)")
        }
    }
}
