import Foundation
import WatchConnectivity

class WatchSessionManager: NSObject, WCSessionDelegate {
    func session(_ session: WCSession, activationDidCompleteWith activationState: WCSessionActivationState, error: (any Error)?) {
        if let error = error {
            print("WCSession activation failed with error: \(error.localizedDescription)")
            return
        }

        switch activationState {
        case .activated:
            print("WCSession is activated")
        case .inactive:
            print("WCSession is inactive")
        case .notActivated:
            print("WCSession is not activated")
        @unknown default:
            print("Unknown WCSession activation state")
        }
    }
    
    func sessionDidBecomeInactive(_ session: WCSession) {
        print("WCSession did become inactive")
    }
    
    func sessionDidDeactivate(_ session: WCSession) {
        print("WCSession did deactivate")

        // Reactivate session if needed (e.g., for paired devices)
        WCSession.default.activate()
    }
    
    static let shared = WatchSessionManager()

    private override init() {
        super.init()
        if WCSession.isSupported() {
            WCSession.default.delegate = self
            WCSession.default.activate()
        }else{
            print("WCSession not supported...")
        }
    }

    func sendTokenToWatch(_ token: String) {
        guard WCSession.default.isReachable else {
            print("Watch is not reachable")
            return
        }
        print("Sending token WSM: \(token)")
        WCSession.default.sendMessage(["token": token], replyHandler: { response in
            // Handle the reply from the Watch app
            if let confirmation = response["confirmation"] as? String {
                print("Received reply from Watch: \(confirmation)")
            } else {
                print("Invalid response from Watch")
            }
        }) { error in
            print("Failed to send message: \(error.localizedDescription)")
        }
        print("Done sending token")
    }

    func sendPointsToWatch() {
        guard WCSession.default.isReachable else {
            print("Watch is not reachable")
            return
        }
        print("Sending points WSM...")
        WCSession.default.sendMessage(["pointsUpdate": 1], replyHandler: { response in
            // Handle the reply from the Watch app
            if let confirmation = response["confirmation"] as? String {
                print("Received reply from Watch: \(confirmation)")
            } else {
                print("Invalid response from Watch")
            }
        }) { error in
            print("Failed to send message: \(error.localizedDescription)")
        }
        print("Done sending points update")
    }
    
    
    func sendUpdateSelectedImgsToWatch() {
        guard WCSession.default.isReachable else {
            print("Watch is not reachable")
            return
        }
        print("Sending update selected images WSM...")
        WCSession.default.sendMessage(["selectedImgsUpdate": 1], replyHandler: { response in
            // Handle the reply from the Watch app
            if let confirmation = response["confirmation"] as? String {
                print("Received reply from Watch: \(confirmation)")
            } else {
                print("Invalid response from Watch")
            }
        }) { error in
            print("Failed to send message: \(error.localizedDescription)")
        }
        print("Done sending update selected imgs update")
    }
    
    func sendUpdatePetNamesToWatch() {
        guard WCSession.default.isReachable else {
            print("Watch is not reachable")
            return
        }
        print("Sending update pet names WSM...")
        WCSession.default.sendMessage(["petNames": 1], replyHandler: { response in
            // Handle the reply from the Watch app
            if let confirmation = response["confirmation"] as? String {
                print("Received reply from Watch: \(confirmation)")
            } else {
                print("Invalid response from Watch")
            }
        }) { error in
            print("Failed to send message: \(error.localizedDescription)")
        }
        print("Done sending update: pet names")
    }
    
    func sendUpdatePetsToWatch() {
        guard WCSession.default.isReachable else {
            print("Watch is not reachable")
            return
        }
        print("Sending update pets WSM...")
        WCSession.default.sendMessage(["PETS": 1], replyHandler: { response in
            // Handle the reply from the Watch app
            if let confirmation = response["confirmation"] as? String {
                print("Received reply from Watch: \(confirmation)")
            } else {
                print("Invalid response from Watch")
            }
        }) { error in
            print("Failed to send message: \(error.localizedDescription)")
        }
        print("Done sending update: PETS")
    }
    
    func session(_ session: WCSession, didReceiveMessage message: [String: Any]) {
        print("Received message from watch: \(message)")
    }
}
