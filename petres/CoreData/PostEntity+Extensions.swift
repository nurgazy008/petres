//
//  PostEntity+Extensions.swift
//  petres
//
//  Created by Nurgazy Zhangozy on 25.11.2025.
//

import Foundation
import CoreData

/// Расширение для PostEntity с дополнительными методами
extension PostEntity {
    
    /// Преобразование PostEntity в PostViewModel
    func toViewModel() -> PostViewModel {
        let post = Post(id: Int(id), userId: Int(userId), title: title ?? "", body: body ?? "")
        let user = User(id: Int(userId), name: userName ?? "User \(userId)", username: "", email: "")
        var viewModel = PostViewModel(post: post, user: user, isLiked: isLiked)
        return viewModel
    }
}

