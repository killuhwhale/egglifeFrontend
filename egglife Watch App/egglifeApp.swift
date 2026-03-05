import SwiftUI
import Firebase


@main
struct egglife_Watch_AppApp: App {
    @WKApplicationDelegateAdaptor(AppDelegate.self) var appDelegate
    
    init(){
        FirebaseApp.configure() // Initialize Firebase
        TokenManager.shared.authenticateWithStoredToken()
    }
    
    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(AuthStateManager.shared)
        }
    }
}

