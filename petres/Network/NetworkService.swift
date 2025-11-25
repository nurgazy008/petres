//
//  NetworkService.swift
//  petres
//
//  Created by Nurgazy Zhangozy on 25.11.2025.
//

import Foundation
import Alamofire

/// Сервис для работы с сетью
/// Использует Alamofire для упрощения работы с HTTP-запросами
final class NetworkService {
    
    // Singleton - один экземпляр на все приложение
    static let shared = NetworkService()
    
    // Базовый URL API (JSONPlaceholder - бесплатный тестовый API)
    private let baseURL = "https://jsonplaceholder.typicode.com"
    
    // Приватный инициализатор, чтобы нельзя было создать еще один экземпляр
    private init() {}
    
    /// Загрузка постов с пагинацией
    /// - Parameters:
    ///   - page: Номер страницы (начинается с 1)
    ///   - limit: Количество постов на странице
    ///   - completion: Замыкание, которое вызывается после завершения запроса
    ///                 Возвращает Result - либо успех с массивом постов, либо ошибку
    func fetchPosts(page: Int = 1, limit: Int = 20, completion: @escaping (Result<[Post], Error>) -> Void) {
        let url = "\(baseURL)/posts"
        
        // Параметры для пагинации (JSONPlaceholder поддерживает _page и _limit)
        let parameters: [String: Any] = [
            "_page": page,
            "_limit": limit
        ]
        
        // AF.request - метод Alamofire для создания запроса
        // .validate() - проверяет, что ответ успешный (статус 200-299)
        // .responseDecodable - автоматически преобразует JSON в наши модели (Post)
        AF.request(url, parameters: parameters)
            .validate()
            .responseDecodable(of: [Post].self) { response in
                // Обрабатываем результат запроса
                switch response.result {
                case .success(let posts):
                    // Если успешно - передаем массив постов
                    completion(.success(posts))
                case .failure(let error):
                    // Если ошибка - передаем ошибку
                    completion(.failure(error))
                }
            }
    }
    
    /// Загрузка всех пользователей
    /// Нужно для получения имен пользователей для постов
    func fetchUsers(completion: @escaping (Result<[User], Error>) -> Void) {
        let url = "\(baseURL)/users"
        
        AF.request(url)
            .validate()
            .responseDecodable(of: [User].self) { response in
                switch response.result {
                case .success(let users):
                    completion(.success(users))
                case .failure(let error):
                    completion(.failure(error))
                }
            }
    }
    
    /// Загрузка одного пользователя по ID
    /// (Не используется в текущей версии, но может пригодиться)
    func fetchUser(userId: Int, completion: @escaping (Result<User, Error>) -> Void) {
        let url = "\(baseURL)/users/\(userId)"
        
        AF.request(url)
            .validate()
            .responseDecodable(of: User.self) { response in
                switch response.result {
                case .success(let user):
                    completion(.success(user))
                case .failure(let error):
                    completion(.failure(error))
                }
            }
    }
}

