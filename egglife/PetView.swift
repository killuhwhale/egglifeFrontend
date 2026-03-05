import Foundation

import SwiftUI
import FirebaseAuth
import FirebaseDatabase
import Tiktoken




class ChatViewModel: ObservableObject {
    // Dictionary mapping pet index to an array of ChatMessage.
    @Published var threads: [String: [ChatMessage]] = [:]
    
    // Returns messages for a given pet index; if no thread exists, returns an empty array.
    func messages(for petIndex: String) -> [ChatMessage] {
        return threads[petIndex] ?? []
    }
    
    // Append a message to the thread for a given pet index.
    func appendMessage(_ message: ChatMessage, for petIndex: String) {
        var msgs = threads[petIndex] ?? []
        msgs.append(message)
        threads[petIndex] = msgs
    }
    
    /// Loads all chat messages for all pets of the given userID.
    func loadAllChatMessages(for userID: String, completion: @escaping () -> Void) {
        let ref = Database.database().reference(withPath: "MESSAGES/\(userID)/PETS")
        
        ref.observeSingleEvent(of: .value) { snapshot in
            var loadedThreads: [String: [ChatMessage]] = [:]
            for child in snapshot.children.allObjects as? [DataSnapshot] ?? [] {
                let petIndex = child.key
                var messages: [ChatMessage] = []
                // Each pet node's value is expected to be a dictionary of message IDs to message dictionaries.
                if let messagesData = child.value as? [String: [String: Any]] {
                    for (msgKey, msgDict) in messagesData {
                        if let content = msgDict["content"] as? String,
                           let role = msgDict["role"] as? String {
                            let isUser = role.lowercased() == "user"
                            // Try to read the timestamp; if missing, default to 0.
                            let timestamp = msgDict["timestamp"] as? TimeInterval ?? 0
                            messages.append(ChatMessage(id: msgKey, message: content, isUser: isUser, timestamp: timestamp))
                        }
                    }
                }
                // Sort messages by timestamp ascending.
                let sortedMessages = messages.sorted(by: { $0.timestamp < $1.timestamp })
                // Limit to the last 100 messages.
                let limitedMessages = sortedMessages.count > 100 ? Array(sortedMessages.suffix(100)) : sortedMessages
                loadedThreads[petIndex] = limitedMessages
            }
            DispatchQueue.main.async {
                self.threads = loadedThreads
                completion()
            }
        }
    }
    
}



// Simple model for chat messages.
struct ChatMessage: Identifiable, Equatable {
    let id: String
    let message: String
    let isUser: Bool
    let timestamp: TimeInterval  // seconds since 1970
    
    // Convenience initializer for new messages (generates a random id)
    init(message: String, isUser: Bool, timestamp: TimeInterval = Date().timeIntervalSince1970) {
        self.id = UUID().uuidString
        self.message = message
        self.isUser = isUser
        self.timestamp = timestamp
    }
    
    // Initializer for messages coming from Firebase using a given key.
    init(id: String, message: String, isUser: Bool, timestamp: TimeInterval) {
        self.id = id
        self.message = message
        self.isUser = isUser
        self.timestamp = timestamp
    }
}



struct PetView: View {
    @StateObject private var points = CompanionPoints.shared  // Singleton instance
    @StateObject private var petScores1 = PetScores.shared
    @EnvironmentObject var userManager: UserManager
    
    // New state for slider selection and chat conversation.
    @State private var sliderSelection: Int = 0  // 0 for metric panel, 1 for chat panel
    //    @State private var chatMessages: [ChatMessage] = []
    @State private var currentChatInput: String = ""
    @State private var tokenCount: Int = 0
    @StateObject private var chatViewModel = ChatViewModel()
    @State private var petPrompts: [String: String] = [:]
    
    // Instead of one chat view model, use a dictionary keyed by pet index.
    //    @State private var chatThreads: [String: ChatViewModel] = [:]
    
    @StateObject private var keyboard = VKRespond()
    
    private var SINGLE_MSG_COST = 100
    let INC_SCORE_AMOUNT = 2
    
    // Computed property for the currently selected pet's chat thread.
    //    private var currentChatViewModel: ChatViewModel {
    //        if let vm = chatThreads[petScores1.currentPet] {
    //            return vm
    //        } else {
    //            let newVM = ChatViewModel()
    //            chatThreads[petScores1.currentPet] = newVM
    //            return newVM
    //        }
    //    }
    
    // For iOS you might decide what is “small” based on the device’s width.
    // For example, we consider devices with a width less than 375 points (e.g. iPhone SE) as small.
    private var isSmallDevice: Bool {
        UIScreen.main.bounds.width < 375
    }
    
    private var userId: String {
        Auth.auth().currentUser?.uid ?? "USER0"
    }
    
    var body: some View {
        Group{
            if userManager.isSignedIn {
                if(petScores1.allPetNames.isEmpty){
                    Text("No Pets")
                }else{
                    VStack(spacing: 20) {
                        if keyboard.currentHeight < 10 {
                            // Top row: Age and Points
                            HStack {
                                Text("Age: \(petScores1.age)")
                                    .font(.system(size: isSmallDevice ? 14 : 18, weight: .bold, design: .rounded))
                                    .foregroundColor(.green)
                                Spacer()
                                Text("Points: \(points.points)")
                                    .font(.system(size: isSmallDevice ? 14 : 18, weight: .bold, design: .rounded))
                                    .foregroundColor(.green)
                            }
                            .padding([.leading, .trailing, .top])
                            
                            // Pet Name View (assumed defined elsewhere)
                            CompanionPetNameView()
                                .padding(.horizontal)
                            
                            // Pet image view
                            CompanionAsyncImageView(imageURL: petScores1.image)
                                .frame(width: 350, height: 350)
                                .onAppear {
                                    petScores1.fetchSelectedImages()
                                }
                                .padding()
                            
                        }
                        
                        
                        
                        // Horizontal slider with two panels
                        TabView(selection: $sliderSelection) {
                            // Panel 1: Metric Button Panel
                            VStack {
                                HStack(spacing: 16) {
                                    MetricButton(title: "Feed", value: petScores1.foodScore) {
                                        petScores1.incrementScore(path: .food, amount: INC_SCORE_AMOUNT)
                                    }
                                    MetricButton(title: "Water", value: petScores1.waterScore) {
                                        petScores1.incrementScore(path: .water, amount: INC_SCORE_AMOUNT)
                                    }
                                }
                                HStack(spacing: 16) {
                                    MetricButton(title: "Play", value: petScores1.playScore) {
                                        petScores1.incrementScore(path: .play, amount: INC_SCORE_AMOUNT)
                                    }
                                    MetricButton(title: "Sleep", value: petScores1.sleepScore) {
                                        petScores1.incrementScore(path: .sleep, amount: INC_SCORE_AMOUNT)
                                    }
                                }
                            }
                            .tag(0)
                            
                            // Panel 2: Chat Dialog Panel
                            VStack {
                                // Chat conversation scroll view
                                ChatScrollView(petIndex: petScores1.currentPet, chatViewModel: chatViewModel)
                                    .frame(height: keyboard.currentHeight > 0 ? 300: 200)
                                    .padding(.top, 50)
                                
                                // Chat input field and send button
                                
                                HStack {
                                    Spacer()
                                    TextField("Type a message...", text: $currentChatInput)
                                        .textFieldStyle(RoundedBorderTextFieldStyle())
                                        .onChange(of: currentChatInput) { newText in
                                            Task {
                                                let count = await countTokens(message: newText)
                                                DispatchQueue.main.async {
                                                    tokenCount = count
                                                }
                                            }
                                        }
                                    
                                    
                                    
                                    // Display the token count
                                    Text("Tokens: \(tokenCount)")
                                        .font(.caption)
                                        .foregroundColor(.gray)
                                    
                                    Button(action: {
                                        self.sendChatMessage()
                                    }) {
                                        Image(systemName: "paperplane.fill")
                                            .foregroundColor(.blue)
                                    }
                                }
                                .padding(.horizontal)
                                
                                
                                Spacer()
                                Spacer()
                                Spacer()
                                Spacer()
                                
                            }
                            .tag(1)
                            .padding(.bottom, keyboard.currentHeight > 0 ? 0: 75)
                            .animation(.easeOut(duration: 0.16), value: keyboard.currentHeight > 0 ? UIScreen.main.bounds.height * 0.1: 0)
                            
                        }
                        .frame(height: keyboard.currentHeight > 0 ? 450: 250)
                        .tabViewStyle(PageTabViewStyle(indexDisplayMode: .automatic))
                        .onChange(of: sliderSelection) { _ in
                            // Dismiss the keyboard when the tab changes.
                            UIApplication.shared.endEditing()
                        }
                        
                        
                    }
                    .onAppear {
                        petScores1.startPollingScores()
                        chatViewModel.loadAllChatMessages(for: userId) {
                            print("Chat history loaded: \(chatViewModel.threads)")
                        }
                        fetchPetPrompts()
                        
                    }
                    .onDisappear {
                        petScores1.stopPollingScores()
                    }
                    
                }
                
            } else {
                // If not signed in, prompt the user to sign in
                VStack(spacing: 8) {
                    Text("Not signed in")
                        .font(.headline)
                        .foregroundColor(.red)
                    Text("Go to the companion app to sign in")
                        .font(.subheadline)
                        .foregroundColor(.gray)
                }
                .padding()
            }
        }
    }
    
    private func fetchPetPrompts() {
        let ref = Database.database().reference(withPath: "USER_PET_PROMPTS/\(userId)/PETS/")
        
        ref.observeSingleEvent(of: .value) { snapshot in
            var fetchedPrompts: [String: String] = [:]
            
            // Iterate over each pet node.
            for child in snapshot.children.allObjects as? [DataSnapshot] ?? [] {
                // Expect the child value to be a dictionary.
                if let petData = child.value as? [String: Any],
                   let prompt = petData["prompt"] as? String {
                    fetchedPrompts[child.key] = prompt
                }
            }
            
            // Update on the main thread.
            DispatchQueue.main.async {
                self.petPrompts = fetchedPrompts
                print("Fetched pet prompts: \(fetchedPrompts)")
            }
        }
    }
    
    private func updateTokenCount(with text: String) {
        Task {
            let count = await countTokens(message: text)
            tokenCount = count
        }
    }
    
    func countTokens(message: String) async -> Int {
        do {
            let encoder = try await Tiktoken.shared.getEncoding("gpt-4")
            // Use the encoder to encode the message; if encoding fails, return 0.
            if let encodedTokens = encoder?.encode(value: message) {
                return encodedTokens.count
            } else {
                print("Encoding failed.")
                return 0
            }
        } catch {
            print("Error retrieving encoding: \(error.localizedDescription)")
            return 0
        }
    }
    
    //    private func fetchChatHistory(for petIndex: String, completion: @escaping ([ChatMessage]) -> Void) {
    //        let ref = Database.database().reference(withPath: "MESSAGES/\(userId)/PETS/\(petIndex)")
    //        ref.observeSingleEvent(of: .value) { snapshot in
    //            var messages: [ChatMessage] = []
    //            for child in snapshot.children.allObjects as? [DataSnapshot] ?? [] {
    //                if let dict = child.value as? [String: Any],
    //                   let content = dict["content"] as? String,
    //                   let role = dict["role"] as? String {
    //                    let isUser = role.lowercased() == "user"
    //                    let chatMsg = ChatMessage(id: child.key, message: content, isUser: isUser)
    //                    messages.append(chatMsg)
    //                }
    //            }
    //            DispatchQueue.main.async {
    //                completion(messages)
    //            }
    //        }
    //    }
    //
    private func sendChatMessage() {
        if(points.points < SINGLE_MSG_COST){
            print("Not enough points for message.")
            return
        }
        
        let userMessage = currentChatInput.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !userMessage.isEmpty else { return }
        
        
        let newUserMessage = ChatMessage(message: userMessage, isUser: true)
        chatViewModel.appendMessage(newUserMessage, for: petScores1.currentPet)
        currentChatInput = ""
        
        let history = chatViewModel.messages(for: petScores1.currentPet).map { msg in
            return [
                "content": msg.message,
                "role": msg.isUser ? "user" : "assistant"
            ]
        }
        
        // Prepare request to backend.
        guard let url = URL(string: "\(SERVER_BASEURL)/petChat") else {
            print("Invalid chat API URL")
            return
        }
        
        let petContext = "I am \(petScores1.allPetNames[petScores1.currentPet] ?? "" ). \(petPrompts[petScores1.currentPet] ?? "" ) My scores are: \([petScores1.foodScore, petScores1.waterScore, petScores1.playScore, petScores1.sleepScore])"
        
        print("pet history: \(history)")
        
        let requestBody: [String: Any] = [
            "userID": userId,
            "petIndex": petScores1.currentPet,  // Assuming petScores1.currentPet exists
            "message": userMessage,
            "context": petContext,
            "history": history
            
        ]
        
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try? JSONSerialization.data(withJSONObject: requestBody, options: [])
        
        URLSession.shared.dataTask(with: request) { data, response, error in
            if let error = error {
                print("Chat request failed: \(error.localizedDescription)")
                return
            }
            
            guard let data = data else {
                print("No data returned")
                return
            }
            
            do {
                let jsonObject = try JSONSerialization.jsonObject(with: data, options: [])
                guard let json = jsonObject as? [String: Any] else {
                    print("Failed to cast JSON object to [String: Any]: \(jsonObject)")
                    return
                }
                guard let petReply = json["message"] as? [String: Any] else {
                    print("Failed to cast json to [String: String]. JSON: \(json["message"] ?? "")")
                    return
                }
                // Successfully parsed petReply, continue with your code...
                print("Parsed petReply: \(petReply)")
                Task {
                    let petMessage = petReply["content"] as! String
                    
                    await  storeChatMessagesIfValid(userMessage: userMessage, assistantMessage: petMessage)
                    DispatchQueue.main.async {
                        print("petReply: \(petReply)")
                        //                        chatViewModel.appendMessage(ChatMessage(message: petMessage + " (\(numUserTokens)+\(numTokens)/\(numTokens + numUserTokens))", isUser: false), for: petScores1.currentPet)
                        points.decreasePoints(by: SINGLE_MSG_COST)
                        
                        
                    }
                }
            } catch {
                print("Error during JSON deserialization: \(error.localizedDescription)")
                if let dataString = String(data: data, encoding: .utf8) {
                    print("Raw data: \(dataString)")
                }
                return
            }
            
            
        }.resume()
    }
    
    
    private func storeChatMessagesIfValid(userMessage: String, assistantMessage: String?) async {
        // Only proceed if we have a valid assistant message.
        guard let assistantMessage = assistantMessage else {
            print("Assistant message is nil. Not storing any messages.")
            return
        }
        
//        let numTokens = await countTokens(message:  assistantMessage)
//        let numUserTokens = await countTokens(message: userMessage)
        
        
        // Create local ChatMessage objects.
        let assistantChatMessage = ChatMessage(message: assistantMessage, isUser: false)
        chatViewModel.appendMessage(assistantChatMessage, for: petScores1.currentPet)
        
        let messagesRef = Database.database().reference(withPath: "MESSAGES/\(userId)/PETS/\(petScores1.currentPet)")
        
        // Prepare data for user message with timestamp.
        let userMessageData: [String: Any] = [
            "content": userMessage,
            "refusal": -1,
            "role": "user",
            "timestamp": Date().timeIntervalSince1970
        ]
        let newUserMessageRef = messagesRef.childByAutoId()
        newUserMessageRef.setValue(userMessageData) { error, _ in
            if let error = error {
                print("Failed to store user message in Firebase: \(error.localizedDescription)")
            } else {
                print("User message stored in Firebase.")
            }
        }
        
        // Prepare data for assistant message with timestamp.
        let assistantMessageData: [String: Any] = [
            "content": assistantMessage,
            "refusal": -1,
            "role": "assistant",
            "timestamp": Date().timeIntervalSince1970
        ]
        let newReplyRef = messagesRef.childByAutoId()
        newReplyRef.setValue(assistantMessageData) { error, _ in
            if let error = error {
                print("Failed to store assistant message in Firebase: \(error.localizedDescription)")
            } else {
                print("Assistant message stored in Firebase.")
            }
        }
    }
    
    
    
}



/// A reusable button view for each pet metric.
struct MetricButton: View {
    let title: String
    let value: Int
    let action: () -> Void
    
    var body: some View {
        VStack {
            Text(title)
                .font(.system(size: 16, weight: .bold))
            Text("\(value)")
                .font(.system(size: 18))
        }.frame(width: 70)
            .padding()
            .background(Circle().fill(Color.blue.opacity(0.3)))
            .onTapGesture {
                action()
            }
    }
}



struct ChatScrollView: View {
    let petIndex: String
    @ObservedObject var chatViewModel: ChatViewModel
    @State private var scrollProxy: ScrollViewProxy? = nil
    
    
    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 8) {
                    ForEach(chatViewModel.messages(for: petIndex)) { message in
                        HStack {
                            if message.isUser {
                                Spacer()
                                Text(message.message)
                                    .padding()
                                    .background(Color.blue.opacity(0.7))
                                    .foregroundColor(.white)
                                    .cornerRadius(8)
                            } else {
                                Text(message.message)
                                    .padding()
                                    .background(Color.gray.opacity(0.4))
                                    .foregroundColor(.white)
                                    .cornerRadius(8)
                                Spacer()
                            }
                        }
                        .id(message.id)  // to scroll to this message
                    }
                }
                .padding()
            }
            .onAppear {
                // Store the proxy for later use.
                self.scrollProxy = proxy
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                    scrollToBottom(using: proxy)
                }
            }
            .onChange(of: chatViewModel.threads) { _ in
                scrollToBottom(using: proxy)
            }
        }
    }
    
    /// Helper function that scrolls to the bottom of the chat.
    private func scrollToBottom(using proxy: ScrollViewProxy) {
        if let lastMessage = chatViewModel.messages(for: petIndex).last {
            withAnimation {
                proxy.scrollTo(lastMessage.id, anchor: .bottom)
            }
        }
    }
}
