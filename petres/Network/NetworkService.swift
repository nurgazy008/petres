//
//  NetworkService.swift
//  petres
//
//  Created by Nurgazy Zhangozy on 25.11.2025.
//

import Foundation
import Alamofire

/// Service for network requests
/// Uses Alamofire for HTTP requests
final class NetworkService {
    
    // Singleton - one instance for the app
    static let shared = NetworkService()
    
    // Base API URL (JSONPlaceholder - free test API)
    private let baseURL = "https://jsonplaceholder.typicode.com"
    
    // Private init - cannot create another instance
    private init() {}
    
    /// Load posts with pagination
    /// - Parameters:
    ///   - page: Page number (starts from 1)
    ///   - limit: Number of posts per page
    ///   - completion: Closure called after request completes
    ///                 Returns Result - success with posts array or error
    func fetchPosts(page: Int = 1, limit: Int = 20, completion: @escaping (Result<[Post], Error>) -> Void) {
        let url = "\(baseURL)/posts"
        
        // Parameters for pagination (JSONPlaceholder supports _page and _limit)
        let parameters: [String: Any] = [
            "_page": page,
            "_limit": limit
        ]
        
        // AF.request - Alamofire method to create request
        // .validate() - checks if response is successful (status 200-299)
        // .responseDecodable - converts JSON to our models (Post)
        AF.request(url, parameters: parameters)
            .validate()
            .responseDecodable(of: [Post].self) { response in
                // Handle request result
                switch response.result {
                case .success(let posts):
                    // If success - return posts array
                    completion(.success(posts))
                case .failure(let error):
                    // If error - return error
                    completion(.failure(error))
                }
            }
    }
    
    /// Load all users
    /// Needed to get user names for posts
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
    
    /// Load one user by ID
    /// (Not used in current version, but may be useful)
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

