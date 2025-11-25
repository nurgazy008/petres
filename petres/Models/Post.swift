//
//  Post.swift
//  petres
//
//  Created by Nurgazy Zhangozy on 25.11.2025.
//

import Foundation

/// Модель поста из API
struct Post: Codable {
    let id: Int
    let userId: Int
    let title: String
    let body: String
    
    enum CodingKeys: String, CodingKey {
        case id
        case userId
        case title
        case body
    }
}

/// Модель пользователя из API
struct User: Codable {
    let id: Int
    let name: String
    let username: String
    let email: String
}

/// Модель для отображения поста в UI (с объединенными данными)
struct PostViewModel {
    let id: Int
    let userId: Int
    let title: String
    let body: String
    let userName: String
    let avatarURL: String
    var isLiked: Bool
    
    init(post: Post, user: User? = nil, isLiked: Bool = false) {
        self.id = post.id
        self.userId = post.userId
        self.title = post.title
        self.body = post.body
        self.userName = user?.name ?? "User \(post.userId)"
        // Используем Lorem Picsum для аватарок
        self.avatarURL = "https://picsum.photos/seed/\(post.userId)/100/100"
        self.isLiked = isLiked
    }
}

