import Foundation
import FirebaseAuth

class FirebaseTokenManager {
    static let shared = FirebaseTokenManager()

    func getToken(completion: @escaping (String?) -> Void) {
        guard let user = Auth.auth().currentUser else {
            completion(nil)
            return
        }

        user.getIDToken { token, error in
            if let error = error {
                print("Failed to fetch token: \(error)")
                completion(nil)
            } else {
                completion(token)
            }
        }
    }
}
