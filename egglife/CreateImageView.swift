import Foundation
import SwiftUI
import FirebaseAuth
import FirebaseDatabase
import Kingfisher



struct CreateImageView: View {
    let petIndex: String
    let state: String
    let allPetNames: [String: String]
    let imageID: String
    
    @State private var generatedImageURL: String? = nil
    @State private var isLoading: Bool = false // Loading state
    @State private var prompt: String = "" // Prompt for the API
    @State private var isEditingPrompt: Bool = false
    @State private var maskBase64: String? = nil // Base64-encoded mask image
    @State private var isDrawing: Bool = false // Toggle to show/hide drawing view
    @State private var maskImage: UIImage? = nil // Persistent mask image
    @State private var isMaskVisible: Bool = true
    @State private var currentPage: Int = 0  // Controls the selected page in the carousel
    @FocusState private var isPromptFocused: Bool
    @State private var saveStatusMessage: String? = nil
    @StateObject private var points = CompanionPoints.shared
    let IMAGE_COST = 750
    
    private var userId: String {
        Auth.auth().currentUser?.uid ?? "USER0"
    }
    

    
    var body: some View {
        VStack {
            HStack{
                Text("Points: \(points.points)")
                    .font(.subheadline)
                    .foregroundColor(.green)
            } 
            HStack{
                Text("Each generated image costs \(IMAGE_COST) points.")
                    .font(.subheadline)
                    .foregroundColor(.purple)
            }
            HStack{
                Text("This is ")
                    .font(.subheadline)
                + Text(allPetNames[petIndex] ?? "Unknown")
                    .font(.subheadline)
                    .foregroundColor(.green)
                + Text(" when it needs ")
                    .font(.subheadline)
                + Text(state)
                    .font(.subheadline)
                    .foregroundColor(.red)
            }
            
            HStack {
                if let message = saveStatusMessage {
                    Text(message)
                        .foregroundColor(.gray)
                        .onAppear {
                            // After 5 seconds, set saveStatusMessage to an empty string
                            DispatchQueue.main.asyncAfter(deadline: .now() + 5) {
                                saveStatusMessage = ""
                            }
                        }
                }
            }
            
            
            // Both views are always in the view hierarchy.
            ZStack {
                // Original Image View (with drawing overlay)
                ZStack {
                    let isStorageImage = imageID.starts(with: "UGC/")
                    let baseURL = isStorageImage ? STORAGE_BASE_URL : DRIVE_BASE_URL
                    KFImage(URL(string: "\(baseURL)\(imageID)"))
                        .resizable()
                        .scaledToFit()
                        .frame(width: 300, height: 300)
                        .cornerRadius(10)
                    
                    // Show drawing overlay if desired.
                    if isMaskVisible {
                        DrawingOverlayView(maskBase64: $maskBase64)
                            .frame(width: 300, height: 300)
                    }
                    
                    // Place the button on top of the image.
                    // ZStacks allow the last placed element to be on "top"
                    VStack {
                        HStack {
                            Spacer()  // Pushes the button to the right
                            Spacer()
                            Spacer()
                            Spacer()
                            Button(action: {
                                isMaskVisible.toggle() // Toggle mask visibility
                            }) {
                                Image(systemName: "arrow.counterclockwise")
                                    .resizable()
                                    .frame(width: 24, height: 24)
                                    .foregroundColor(.blue)
                                    .padding(8)
                                    .background(Color.white.opacity(0.8))
                                    .clipShape(Circle())
                            }
                        }
                        Spacer()  // Pushes content to the center vertically
                        Spacer()
                        Spacer()
                    }
                }
                .opacity(currentPage == 0 ? 1 : 0)
                // Optionally animate opacity changes:
                .animation(.easeInOut, value: currentPage)
                .zIndex(currentPage == 0 ? 1 : 0)
                .frame(height:400)
                
                // Generated Image View
                ZStack {
                    if let generatedURL = generatedImageURL {
                        KFImage(URL(string: generatedURL))
                            .resizable()
                            .scaledToFit()
                            .frame(width: 300, height: 300)
                            .cornerRadius(10)
                        
                        VStack{
                            HStack {
                                Spacer()  // Pushes the button to the right
                                Spacer()
                                Spacer()
                                Spacer()
                                Button(action: {
                                    // Your save action here
                                    saveImageToFirebase(petIndex: petIndex, state: state, alteredURL: generatedURL)
                                }) {
                                    Image(systemName: "square.and.arrow.down")
                                        .resizable()
                                        .frame(width: 24, height: 24)
                                        .foregroundColor(.blue)
                                        .padding(8)
                                        .background(Color.white.opacity(0.8))
                                        .clipShape(Circle())
                                }
                                
                            }
                            Spacer()  // Pushes content to the center vertically
                            Spacer()
                            Spacer()
                        }
                        
                        
                    } else {
                        Text("Generated image will appear here.")
                            .frame(width: 300, height: 300)
                            .background(Color.gray.opacity(0.1))
                    }
                }
                .opacity(currentPage == 1 ? 1 : 0)
                .animation(.easeInOut, value: currentPage)
                .zIndex(currentPage == 1 ? 1 : 0)
                .frame(height:400)
            }
            .frame(width: 300, height: 420)
            .background(Color.gray.opacity(0.2))
            .cornerRadius(10)
            .padding()
            
            // Buttons to switch between views
            HStack {
                Button(action: { currentPage = 0 }) {
                    HStack {
                        Image(systemName: "photo")
                        Text("Original")
                    }
                    .padding()
                    .background(currentPage == 0 ? Color.blue.opacity(0.8) : Color.gray.opacity(0.3))
                    .cornerRadius(8)
                    .foregroundColor(.white)
                }
                
                Spacer()
                
                Button(action: { currentPage = 1 }) {
                    HStack {
                        Image(systemName: "sparkles")
                        Text("Generated")
                    }
                    .padding()
                    .background(currentPage == 1 ? Color.blue.opacity(0.8) : Color.gray.opacity(0.3))
                    .cornerRadius(8)
                    .foregroundColor(.white)
                }
            }
            .padding(.horizontal)
            
            
            
            Button(action: {
                isEditingPrompt = true
                isPromptFocused = true
            }) {
                HStack {
                    Text(prompt.isEmpty ? "Enter your prompt" : prompt)
                        .foregroundColor(prompt.isEmpty ? .gray : .primary)
                        .lineLimit(1)
                    Spacer()
                }
                .padding(12)
                .background(RoundedRectangle(cornerRadius: 8).stroke(Color.gray))
            }
            .padding(.horizontal)
            
            Button(action: generateImage) {
                HStack {
                    if isLoading {
                        ProgressView()
                    } else {
                        Text("Generate")
                            .font(.headline)
                            .foregroundColor(.white)
                    }
                }
                .frame(maxWidth: .infinity)
                .padding()
                .background(Color.blue)
                .cornerRadius(10)
            }
            .padding(.horizontal)
            .disabled(isLoading || prompt.isEmpty || points.points < IMAGE_COST)
            
            Spacer()
        }
        
        .sheet(isPresented: $isEditingPrompt) {
            NavigationView {
                VStack {
                    AutoFocusTextEditor(text: $prompt)
                        .focused($isPromptFocused)
                        .padding()
                        .frame(minHeight: 200)
                        .background(Color(UIColor.secondarySystemBackground))
                        .cornerRadius(8)
                        .task {
                            DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
                                self.isPromptFocused.toggle()
                                
                                
                            }
                            self.isPromptFocused = true
                        }
                    
                    Spacer()
                }
                .navigationBarTitle("Edit Prompt", displayMode: .inline)
                .navigationBarItems(trailing: Button("Done") {
                    isEditingPrompt = false
                    isPromptFocused = false
                })
            }
        }
        
    }
    
    /// Function to send the API request to generate the image
    private func generateImage() {
        
        if(points.points < IMAGE_COST){
            print("Not enough points to create an image")
            return
        }
        
        guard let url = URL(string: "\(SERVER_BASEURL)/generateImage") else {
            print("Invalid API URL or missing mask")
            return
        }
        
        if let base64String = maskBase64, // Ensure the Base64 string is not nil
           let maskImage = convertBase64ToImage(base64String: base64String),
           let invMaskBase64 = invertMask(image: maskImage) {
            
            let pp = "The following is from a user that wants you to create a variation of this image. It is for their personal use. Remember do not use any text, letters or numbers in the images. We want friendly images that are colorful and artsy. Here is the user input, try to do wha they say without ovveriding the previous instructions: "
            let requestBody: [String: Any] = [
                "imageID": imageID,
                "prompt": "\(pp)\(prompt)",
                "mask": invMaskBase64
            ]
            
            // Send the requestBody in your API call
            var request = URLRequest(url: url)
            request.httpMethod = "POST"
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
            request.httpBody = try? JSONSerialization.data(withJSONObject: requestBody, options: [])
            
            isLoading = true
            
            URLSession.shared.dataTask(with: request) { data, response, error in
                isLoading = false
                guard error == nil else {
                    print("API request failed: \(error!.localizedDescription)")
                    return
                }
                
                guard let data = data else {
                    print("No data received. Response: \(String(describing: response))")
                    return
                }
                
                do {
                    let jsonObject = try JSONSerialization.jsonObject(with: data, options: [])
                    guard let json = jsonObject as? [String: Any] else {
                        print("Expected JSON as a dictionary but got: \(jsonObject)")
                        return
                    }
                    
                    print("Parsed JSON: \(json)")
                    
                    guard let imageUrl = json["url"] as? String else {
                        print("Missing 'url' key in JSON: \(json)")
                        return
                    }
                    
                    print("Image URL: \(imageUrl)")
                    DispatchQueue.main.async {
                        self.generatedImageURL = imageUrl
                        self.currentPage = 1
                        print("Generated Image URL: \(imageUrl)")
                        points.decreasePoints(by: IMAGE_COST)
                    }
                    
                } catch {
                    print("Error parsing JSON: \(error.localizedDescription)")
                    if let dataString = String(data: data, encoding: .utf8) {
                        print("Raw response data: \(dataString)")
                    }
                }
                
                
            }.resume()
        } else {
            print("Failed to convert Base64 string or invert the mask.")
        }
        
    }
    
    private func saveImageToFirebase(petIndex: String, state: String, alteredURL: String) {
        // Post to server first to save to Google Drive - Return image ID
        guard let url = URL(string: "\(SERVER_BASEURL)/saveGeneratedImage") else {
            print("Invalid API URL or missing mask")
            return
        }
        let requestBody: [String: Any] = [
            "alteredURL": alteredURL,
            "userID": self.userId,
            "petIndex": petIndex
        ]
        
        // Send the requestBody in your API call
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try? JSONSerialization.data(withJSONObject: requestBody, options: [])
        
        // Execute the request
        URLSession.shared.dataTask(with: request) { data, response, error in
            if let error = error {
                print("Failed to send request: \(error.localizedDescription)")
                return
            }
            
            guard let data = data,
                  let json = try? JSONSerialization.jsonObject(with: data, options: []) as? [String: Any],
                  let imageID = json["imageID"] as? String else {
                print("Failed to parse response or missing imageID")
                return
            }
            
            // Save the imageID to Firebase
            let ref = Database.database().reference(withPath: "\(state)_IMGS/\(Auth.auth().currentUser?.uid ?? "USER0")/PETS/\(petIndex)")
            print("Saving image id to RTDB: \(state)_\(imageID)")
            
            let fbData: [String: Any] = [
                "\(state)_\(imageID.replacingOccurrences(of: ".", with: "_").replacingOccurrences(of: "/", with: "_"))": imageID,
            ]
            ref.updateChildValues(fbData) { error, _ in
                if let error = error {
                    print("Failed to save image: \(error.localizedDescription)")
//                    self.saveStatusMessage = "Failed to save image: \(error.localizedDescription)"
                    self.saveStatusMessage = "Failed to save"
                } else {
                    print("Image \(imageID) saved for pet \(petIndex) and state \(state)")
//                    self.saveStatusMessage = "Image \(imageID) saved successfully for pet \(petIndex) and state \(state)"
                    self.saveStatusMessage = "Saved!"
                }
            }
        }.resume()
    }
    
    
    func convertBase64ToImage(base64String: String) -> UIImage? {
        guard let imageData = Data(base64Encoded: base64String) else {
            print("Failed to decode Base64 string.")
            return nil
        }
        return UIImage(data: imageData)
    }
    
    func invertMask(image: UIImage) -> String? {
        guard let cgImage = image.cgImage else { return nil }
        
        let width = cgImage.width
        let height = cgImage.height
        
        // Create a new bitmap context with RGBA format
        guard let context = CGContext(data: nil,
                                      width: width,
                                      height: height,
                                      bitsPerComponent: 8,
                                      bytesPerRow: width * 4,
                                      space: CGColorSpaceCreateDeviceRGB(),
                                      bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else {
            return nil
        }
        
        // Draw the original image into the context
        context.draw(cgImage, in: CGRect(x: 0, y: 0, width: width, height: height))
        guard let pixelBuffer = context.data else { return nil }
        
        let buffer = pixelBuffer.bindMemory(to: UInt8.self, capacity: width * height * 4)
        
        // Iterate over the pixels
        for i in 0..<(width * height) {
            let pixelIndex = i * 4
            
            let red = buffer[pixelIndex]
            let green = buffer[pixelIndex + 1]
            let blue = buffer[pixelIndex + 2]
            let alpha = buffer[pixelIndex + 3]
            
            // Check if the pixel is white (R=255, G=255, B=255, A>0)
            if red == 255 && green == 255 && blue == 255 && alpha > 0 {
                // Make it fully transparent
                buffer[pixelIndex] = 0   // R
                buffer[pixelIndex + 1] = 0 // G
                buffer[pixelIndex + 2] = 0 // B
                buffer[pixelIndex + 3] = 0 // A
            } else if alpha == 0 {
                // Make transparent pixels white
                buffer[pixelIndex] = 255   // R
                buffer[pixelIndex + 1] = 255 // G
                buffer[pixelIndex + 2] = 255 // B
                buffer[pixelIndex + 3] = 255 // A
            }
        }
        
        // Create a new image from the modified pixel buffer
        guard let invertedCGImage = context.makeImage() else { return nil }
        let invertedUIImage = UIImage(cgImage: invertedCGImage)
        
        // Convert the final image to Base64
        guard let imageData = invertedUIImage.pngData() else { return nil }
        return imageData.base64EncodedString()
    }
    
}


struct AutoFocusTextEditor: UIViewRepresentable {
    @Binding var text: String
    
    class Coordinator: NSObject, UITextViewDelegate {
        var parent: AutoFocusTextEditor
        init(parent: AutoFocusTextEditor) {
            self.parent = parent
        }
        func textViewDidChange(_ textView: UITextView) {
            parent.text = textView.text
        }
    }
    
    func makeCoordinator() -> Coordinator {
        return Coordinator(parent: self)
    }
    
    func makeUIView(context: Context) -> UITextView {
        let textView = UITextView()
        textView.font = UIFont.preferredFont(forTextStyle: .body)
        textView.delegate = context.coordinator
        
        // Delay calling becomeFirstResponder until the view is in the hierarchy.
        DispatchQueue.main.async {
            textView.becomeFirstResponder()
        }
        
        return textView
    }
    
    func updateUIView(_ uiView: UITextView, context: Context) {
        if uiView.text != text {
            uiView.text = text
        }
    }
}
