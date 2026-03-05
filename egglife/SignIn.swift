import Foundation
import SwiftUI
import AuthenticationServices
import FirebaseAuth

struct SignInView: View {
    @State private var errorMessage = ""
    @EnvironmentObject var userManager: UserManager

    var body: some View {
        VStack {
            SignInWithAppleButton(.signIn) { request in
                request.requestedScopes = [.fullName, .email] // Request name and email
            } onCompletion: { result in
                switch result {
                case .success(let authResults):
                    if let appleIDCredential = authResults.credential as? ASAuthorizationAppleIDCredential {
                        handleAppleCredential(appleIDCredential)
                    }
                case .failure(let error):
                    errorMessage = error.localizedDescription
                }
            }
            .signInWithAppleButtonStyle(.black)
            .frame(height: 50)
            .padding()

            if !errorMessage.isEmpty {
                Text(errorMessage)
                    .foregroundColor(.red)
                    .padding()
            }
        }
    }

    private func handleAppleCredential(_ credential: ASAuthorizationAppleIDCredential) {
        guard let identityToken = credential.identityToken,
              let idTokenString = String(data: identityToken, encoding: .utf8) else {
            errorMessage = "Unable to fetch identity token."
            return
        }

        let firebaseCredential = OAuthProvider.credential(
            withProviderID: "apple.com",
            idToken: idTokenString,
            rawNonce: ""
        )

        Auth.auth().signIn(with: firebaseCredential) { authResult, error in
            if let error = error {
                errorMessage = error.localizedDescription
            } else {
                print("Signed in successfully with Apple: \(authResult?.user.email ?? "")")
                
                userManager.createTokenOnServer()
//                userManager.sendTokenToWatch()
            }
        }
    }

   
}
