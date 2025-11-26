//
//  ImageCache.swift
//  petres
//
//  Created by Nurgazy Zhangozy on 25.11.2025.
//

import UIKit

/// Simple image cache
final class ImageCache {
    
    static let shared = ImageCache()
    
    private let cache = NSCache<NSString, UIImage>()
    
    private init() {
        // Limit cache size (50 MB)
        cache.totalCostLimit = 50 * 1024 * 1024
        cache.countLimit = 100
    }
    
    /// Get image from cache
    func image(for key: String) -> UIImage? {
        return cache.object(forKey: key as NSString)
    }
    
    /// Save image to cache
    func setImage(_ image: UIImage, for key: String) {
        cache.setObject(image, forKey: key as NSString)
    }
    
    /// Load image from URL with caching
    func loadImage(from urlString: String, completion: @escaping (UIImage?) -> Void) {
        guard let url = URL(string: urlString) else {
            completion(nil)
            return
        }
        
        // Check cache
        if let cachedImage = image(for: urlString) {
            DispatchQueue.main.async {
                completion(cachedImage)
            }
            return
        }
        
        // Load from network
        URLSession.shared.dataTask(with: url) { [weak self] data, _, _ in
            guard let data = data, let image = UIImage(data: data) else {
                DispatchQueue.main.async {
                    completion(nil)
                }
                return
            }
            
            // Save to cache
            self?.setImage(image, for: urlString)
            
            DispatchQueue.main.async {
                completion(image)
            }
        }.resume()
    }
}

