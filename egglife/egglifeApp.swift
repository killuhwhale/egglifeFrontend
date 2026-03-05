import SwiftUI
import Firebase


@main
struct egglifeApp: App {
    @StateObject private var userManager = UserManager()
//    @UIApplicationDelegateAdaptor(AppDelegate.self) var appDelegate
    
    init() {
        FirebaseApp.configure()
        WatchSessionManager.shared
        print("Firebase configured successfully")
        
    }
   
    
    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(userManager)
        }
    }
}
