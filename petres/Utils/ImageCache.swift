//
//  ImageCache.swift
//  petres
//
//  Created by Nurgazy Zhangozy on 25.11.2025.
//

import UIKit

/// Простой кеш для изображений
final class ImageCache {
    
    static let shared = ImageCache()
    
    private let cache = NSCache<NSString, UIImage>()
    
    private init() {
        // Ограничиваем размер кеша (50 МБ)
        cache.totalCostLimit = 50 * 1024 * 1024
        cache.countLimit = 100
    }
    
    /// Получить изображение из кеша
    func image(for key: String) -> UIImage? {
        return cache.object(forKey: key as NSString)
    }
    
    /// Сохранить изображение в кеш
    func setImage(_ image: UIImage, for key: String) {
        cache.setObject(image, forKey: key as NSString)
    }
    
    /// Загрузить изображение по URL с кешированием
    func loadImage(from urlString: String, completion: @escaping (UIImage?) -> Void) {
        guard let url = URL(string: urlString) else {
            completion(nil)
            return
        }
        
        // Проверяем кеш
        if let cachedImage = image(for: urlString) {
            DispatchQueue.main.async {
                completion(cachedImage)
            }
            return
        }
        
        // Загружаем из сети
        URLSession.shared.dataTask(with: url) { [weak self] data, _, _ in
            guard let data = data, let image = UIImage(data: data) else {
                DispatchQueue.main.async {
                    completion(nil)
                }
                return
            }
            
            // Сохраняем в кеш
            self?.setImage(image, for: urlString)
            
            DispatchQueue.main.async {
                completion(image)
            }
        }.resume()
    }
}

