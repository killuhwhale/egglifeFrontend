import Foundation
import SwiftUI
import Kingfisher


struct CustomAsyncImageView: View {
    let imageURL: String
    @State private var loadedImage: Image? = nil
    
    var body: some View {
        ZStack {
            if let url = URL(string: imageURL) {
                KFImage(url)
                    .resizable()
                    .placeholder {
                        ProgressView() // Show a loading indicator while the image is loading
                            .frame(width: 100, height: 100)
                    }
                    .onSuccess { result in
                        print("Image successfully loaded: \(result.cacheType)")
                    }
                    .onFailure { error in
                        print("Failed to load image: \(error.localizedDescription)")
                    }
                    .scaledToFit()
                    .cornerRadius(20)
            } else {
                Color.gray // Fallback if the URL is invalid
                    .frame(width: 100, height: 100)
            }
        }
        .frame(width: 100, height: 100) // Adjust the frame as needed
        .onChange(of: imageURL) {  _, newURL  in // oldVal, newVal
            print("Detected Image change, calling loadImage: \(newURL)")
            loadImage(from: newURL)
        }
        .onAppear {
            loadImage(from: imageURL)
        }
        .frame(width: 100, height: 100) // Adjust the frame as needed
    }
    
    private func loadImage(from url: String) {
        guard let imageURL = URL(string: url) else {
            print("Invalid URL: \(url)")
            return
        }
        
        URLSession.shared.dataTask(with: imageURL) { data, response, error in
            if let data = data, let uiImage = UIImage(data: data) {
                print("Loaded Img: \(imageURL)")
                DispatchQueue.main.async {
                    self.loadedImage = Image(uiImage: uiImage)
                }
            } else {
                print("Failed to load image: \(error) - \(response) - \(imageURL) ")
            }
        }.resume()
    }
}
