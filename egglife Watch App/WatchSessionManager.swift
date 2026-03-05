import Foundation
import WatchConnectivity

import Security



class WatchSessionManager: NSObject, ObservableObject, WCSessionDelegate {
    static let shared = WatchSessionManager()
    
    @Published var token: String?
    
    private override init() {
        super.init()
        if WCSession.isSupported() {
            let session = WCSession.default
            session.delegate = self
            session.activate()
        }
    }
    
    // MARK: - WCSessionDelegate Methods
    
    func session(_ session: WCSession, activationDidCompleteWith activationState: WCSessionActivationState, error: Error?) {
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
    
    // Receive a message from the iPhone app
    func session(_ session: WCSession, didReceiveMessage message: [String: Any], replyHandler: @escaping ([String: Any]) -> Void) {
        if let receivedToken = message["token"] as? String {
            DispatchQueue.main.async {
                self.token = receivedToken
                print("Received token on Watch: \(receivedToken)")
                TokenManager.shared.storeToken(receivedToken)
                
                
                // Send a confirmation back to the iPhone
                replyHandler(["confirmation": "Token received successfully"])
            }
        } else if let updatePoints = message["pointsUpdate"] as? Int {
            DispatchQueue.main.async {
                
                print("Received update points")
                Points.shared.fetchPoints()
                // Send a confirmation back to the iPhone
                replyHandler(["confirmation": "Recv'd request to fetch points for update."])
            }
        } else if let updateSelectedImgs = message["selectedImgsUpdate"] as? Int {
            DispatchQueue.main.async {
                print("Received updateSelectedImgs")
                // Call PetScores update Images....
                PetScores.shared.fetchSelectedImages()
                // Send a confirmation back to the iPhone
                replyHandler(["confirmation": "Recv'd request to fetch points for update."])
            }
        } else if let updateSelectedImgs = message["petNames"] as? Int {
            DispatchQueue.main.async {
                print("Received update PetNames")
                // Call PetScores update Images....
                PetScores.shared.fetchAllPetNames()
                // Send a confirmation back to the iPhone
                replyHandler(["confirmation": "Recv'd request to fetch points for update."])
            }
        }
        else if let updateSelectedImgs = message["PETS"] as? Int {
            DispatchQueue.main.async {
                print("Received update Pets, refresh pets!")
                // Call PetScores update Images....
                PetScores.shared.fetchSelectedImages()
                PetScores.shared.fetchAllPetNames()
                // Send a confirmation back to the iPhone
                replyHandler(["confirmation": "Recv'd request to fetch points for update."])
            }
        }
        else {
            // Respond with an error message if the token is invalid
            replyHandler(["confirmation": "Invalid token received"])
        }
    }
}
