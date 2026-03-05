import Foundation
import SwiftUI
import Kingfisher

struct CompanionAsyncImageView: View {
    let imageURL: String
    @State private var loadedImage: Image? = nil

    var body: some View {
        ZStack {
            if let url = URL(string: imageURL) {
                KFImage(url)
                    .resizable()
                    .placeholder {
                        ProgressView() // Show a loading indicator while the image is loading
                            .frame(width: 350, height: 350)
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
                Color.gray // Fallback view if the URL is invalid
                    .frame(width: 350, height: 350)
            }
        }
        .frame(width: 350, height: 350) // Overall frame for the view
        .onChange(of: imageURL) { _, newURL in
            print("Detected image change, calling loadImage: \(newURL)")
            loadImage(from: newURL)
        }
        .onAppear {
            loadImage(from: imageURL)
        }
    }
    
    private func loadImage(from url: String) {
        guard let imageURL = URL(string: url) else {
            print("Invalid URL: \(url)")
            return
        }
        
        URLSession.shared.dataTask(with: imageURL) { data, response, error in
            if let data = data, let uiImage = UIImage(data: data) {
                print("Loaded image: \(imageURL)")
                DispatchQueue.main.async {
                    self.loadedImage = Image(uiImage: uiImage)
                }
            } else {
                print("Failed to load image: \(error?.localizedDescription ?? "Unknown error") - \(response.debugDescription) - \(imageURL)")
            }
        }.resume()
    }
}
//
//struct CustomAsyncImageView_Previews: PreviewProvider {
//    static var previews: some View {
//        CustomAsyncImageView(imageURL: "https://via.placeholder.com/100")
//    }
//}
