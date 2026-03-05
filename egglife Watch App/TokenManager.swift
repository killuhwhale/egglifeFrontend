import Foundation
import Security
import FirebaseAuth

//TokenManager.shared.deleteToken()


//if let token = TokenManager.shared.getToken() {
//    print("Retrieved token: \(token)")
//} else {
//    print("No token found.")
//}



func isSignedIn() -> Bool {
    return Auth.auth().currentUser != nil
}



class TokenManager {
    static let shared = TokenManager() // Singleton instance

    private let key = "authToken" // Key for the token in Keychain

    
    private init() {
//        deleteToken()
    } // Private initializer to enforce singleton

    
    
    func authenticateWithStoredToken() {
        if Auth.auth().currentUser != nil {
            return
        }
        
        print("authWToken user: \(Auth.auth().currentUser)")
        
        if let token = TokenManager.shared.getToken() {
//            let credential = OAuthProvider.credential(
//                withProviderID: "apple.com",
//                idToken: token,
//                rawNonce: ""
//            )
            
            print("Signing in to FB w/ stored token: \(token)")
            Auth.auth().signIn(withCustomToken: token) { result, error in
                if let error = error {
                    print("Authentication failed: \(error.localizedDescription) - \(token)")
                    AuthStateManager.shared.signOut()
                    
                    
                } else {
                    print("Authenticated successfully with custom token.")
                    if let user = result?.user {
                        print("User ID: \(user.uid)")
                    }
                }
            }
        } else {
            print("No token available for authentication.")
        }
    }

    
    
    // MARK: - Store Token
    func storeToken(_ token: String) {
        let tokenData = token.data(using: .utf8)!

        // Delete any existing token
        let deleteQuery: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrAccount as String: key
        ]
        SecItemDelete(deleteQuery as CFDictionary)

        // Add new token
        let addQuery: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrAccount as String: key,
            kSecValueData as String: tokenData
        ]

        let status = SecItemAdd(addQuery as CFDictionary, nil)
        if status == errSecSuccess {
            print("Token successfully stored in Keychain.")
            authenticateWithStoredToken()
        } else {
            print("Failed to store token in Keychain: \(status)")
        }
    }

    // MARK: - Retrieve Token
    func getToken() -> String? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrAccount as String: key,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]

        var item: CFTypeRef?
        let status = SecItemCopyMatching(query as CFDictionary, &item)

        if status == errSecSuccess, let data = item as? Data {
            return String(data: data, encoding: .utf8)
        } else {
            print("Failed to retrieve token from Keychain: \(status)")
            return nil
        }
    }

    func logoutFB(){
        // Log out of Firebase Auth
        do {
            try Auth.auth().signOut()
            print("User successfully logged out of Firebase Auth.")
        } catch let signOutError as NSError {
            print("Error signing out of Firebase Auth: \(signOutError.localizedDescription)")
        }
    }
    
    // MARK: - Delete Token
    func deleteToken() {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrAccount as String: key
        ]

        let status = SecItemDelete(query as CFDictionary)
        if status == errSecSuccess {
            print("Token successfully deleted from Keychain.")
            logoutFB()
        } else {
            print("Failed to delete token from Keychain: \(status)")
        }
    }

}


