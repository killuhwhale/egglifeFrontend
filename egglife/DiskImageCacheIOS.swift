import Foundation
import UIKit

class DiskImageCache {
    static let shared = DiskImageCache()
    private let fileManager = FileManager.default
    private let cacheDirectory: URL
    
    init() {
        // Create a directory for cached images
        let directories = fileManager.urls(for: .cachesDirectory, in: .userDomainMask)
        self.cacheDirectory = directories[0].appendingPathComponent("ImageCache")
        if !fileManager.fileExists(atPath: cacheDirectory.path) {
            try? fileManager.createDirectory(at: cacheDirectory, withIntermediateDirectories: true, attributes: nil)
        }
    }
    
    func getImage(forKey key: String) -> UIImage? {
        let fileURL = cacheDirectory.appendingPathComponent(key)
        if let data = try? Data(contentsOf: fileURL) {
            return UIImage(data: data)
        }
        return nil
    }
    
    func setImage(_ image: UIImage, forKey key: String) {
        let fileURL = cacheDirectory.appendingPathComponent(key)
        if let data = image.pngData() {
            try? data.write(to: fileURL)
        }
    }
}
