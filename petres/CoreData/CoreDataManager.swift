//
//  CoreDataManager.swift
//  petres
//
//  Created by Nurgazy Zhangozy on 25.11.2025.
//

import Foundation
import CoreData

/// Manager for CoreData operations
final class CoreDataManager {
    
    static let shared = CoreDataManager()
    
    // MARK: - Core Data stack
    
    // lazy var - created only on first access
    // NSPersistentContainer - main class for CoreData
    lazy var persistentContainer: NSPersistentContainer = {
        let container = NSPersistentContainer(name: "PostModel")
        container.loadPersistentStores { description, error in
            if let error = error {
                // In production better show error to user, not crash app
                fatalError("CoreData error: \(error.localizedDescription)")
            }
        }
        return container
    }()
    
    var viewContext: NSManagedObjectContext {
        return persistentContainer.viewContext
    }
    
    // MARK: - Core Data Saving
    
    func saveContext() {
        let context = persistentContainer.viewContext
        if context.hasChanges {
            do {
                try context.save()
            } catch {
                print("CoreData save error: \(error.localizedDescription)")
            }
        }
    }
    
    // MARK: - Posts Operations
    
    /// Save posts to CoreData (replaces all existing)
    func savePosts(_ posts: [Post], users: [Int: User]) {
        let context = persistentContainer.viewContext
        
        // Save like statuses before update
        let existingPosts = fetchPosts()
        let likedPostIds = Set(existingPosts.filter { $0.isLiked }.map { $0.id })
        
        // Delete old posts (optional, can keep for history)
        // For simplicity delete all and save again
        deleteAllPosts()
        
        for post in posts {
            let entity = PostEntity(context: context)
            entity.id = Int64(post.id)
            entity.userId = Int64(post.userId)
            entity.title = post.title
            entity.body = post.body
            
            if let user = users[post.userId] {
                entity.userName = user.name
            } else {
                entity.userName = "User \(post.userId)"
            }
            
            entity.avatarURL = "https://picsum.photos/seed/\(post.userId)/100/100"
            // Restore like status if post was liked before
            entity.isLiked = likedPostIds.contains(post.id)
        }
        
        saveContext()
    }
    
    /// Add posts to CoreData (for pagination, without deleting existing)
    func addPosts(_ posts: [Post], users: [Int: User]) {
        let context = persistentContainer.viewContext
        
        for post in posts {
            // Check if post with this ID already exists
            let request: NSFetchRequest<PostEntity> = PostEntity.fetchRequest()
            request.predicate = NSPredicate(format: "id == %d", post.id)
            
            let existingPost = try? viewContext.fetch(request).first
            
            if existingPost == nil {
                // Create new post only if it doesn't exist
                let entity = PostEntity(context: context)
                entity.id = Int64(post.id)
                entity.userId = Int64(post.userId)
                entity.title = post.title
                entity.body = post.body
                
                if let user = users[post.userId] {
                    entity.userName = user.name
                } else {
                    entity.userName = "User \(post.userId)"
                }
                
                entity.avatarURL = "https://picsum.photos/seed/\(post.userId)/100/100"
                entity.isLiked = false
            }
        }
        
        saveContext()
    }
    
    /// Load all posts from CoreData
    func fetchPosts() -> [PostViewModel] {
        let request: NSFetchRequest<PostEntity> = PostEntity.fetchRequest()
        request.sortDescriptors = [NSSortDescriptor(key: "id", ascending: true)]
        
        do {
            let entities = try viewContext.fetch(request)
            return entities.map { $0.toViewModel() }
        } catch {
            print("Error loading posts: \(error.localizedDescription)")
            return []
        }
    }
    
    /// Delete all posts
    func deleteAllPosts() {
        let request: NSFetchRequest<PostEntity> = PostEntity.fetchRequest()
        do {
            let posts = try viewContext.fetch(request)
            posts.forEach { viewContext.delete($0) }
            saveContext()
        } catch {
            print("Error deleting posts: \(error.localizedDescription)")
        }
    }
    
    /// Update like status for post
    func toggleLike(for postId: Int) -> Bool {
        let request: NSFetchRequest<PostEntity> = PostEntity.fetchRequest()
        request.predicate = NSPredicate(format: "id == %d", postId)
        
        do {
            if let post = try viewContext.fetch(request).first {
                post.isLiked.toggle()
                saveContext()
                return post.isLiked
            }
        } catch {
            print("Error updating like: \(error.localizedDescription)")
        }
        return false
    }
    
    /// Get like status for post
    func isLiked(postId: Int) -> Bool {
        let request: NSFetchRequest<PostEntity> = PostEntity.fetchRequest()
        request.predicate = NSPredicate(format: "id == %d", postId)
        
        do {
            if let post = try viewContext.fetch(request).first {
                return post.isLiked
            }
        } catch {
            print("Error getting like status: \(error.localizedDescription)")
        }
        return false
    }
}

