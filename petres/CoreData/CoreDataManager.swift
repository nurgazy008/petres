//
//  CoreDataManager.swift
//  petres
//
//  Created by Nurgazy Zhangozy on 25.11.2025.
//

import Foundation
import CoreData

/// Менеджер для работы с CoreData
final class CoreDataManager {
    
    static let shared = CoreDataManager()
    
    // MARK: - Core Data stack
    
    // lazy var - создается только при первом обращении
    // NSPersistentContainer - основной класс для работы с CoreData
    lazy var persistentContainer: NSPersistentContainer = {
        let container = NSPersistentContainer(name: "PostModel")
        container.loadPersistentStores { description, error in
            if let error = error {
                // В продакшене лучше показывать ошибку пользователю, а не крашить приложение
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
                print("Ошибка сохранения CoreData: \(error.localizedDescription)")
            }
        }
    }
    
    // MARK: - Posts Operations
    
    /// Сохранение постов в CoreData (заменяет все существующие)
    func savePosts(_ posts: [Post], users: [Int: User]) {
        let context = persistentContainer.viewContext
        
        // Сохраняем статусы лайков перед обновлением
        let existingPosts = fetchPosts()
        let likedPostIds = Set(existingPosts.filter { $0.isLiked }.map { $0.id })
        
        // Удаляем старые посты (опционально, можно оставить для истории)
        // Для простоты удаляем все и сохраняем заново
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
            // Восстанавливаем статус лайка, если пост был лайкнут ранее
            entity.isLiked = likedPostIds.contains(post.id)
        }
        
        saveContext()
    }
    
    /// Добавление постов в CoreData (для пагинации, без удаления существующих)
    func addPosts(_ posts: [Post], users: [Int: User]) {
        let context = persistentContainer.viewContext
        
        for post in posts {
            // Проверяем, существует ли уже пост с таким ID
            let request: NSFetchRequest<PostEntity> = PostEntity.fetchRequest()
            request.predicate = NSPredicate(format: "id == %d", post.id)
            
            let existingPost = try? viewContext.fetch(request).first
            
            if existingPost == nil {
                // Создаем новый пост только если его еще нет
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
    
    /// Загрузка всех постов из CoreData
    func fetchPosts() -> [PostViewModel] {
        let request: NSFetchRequest<PostEntity> = PostEntity.fetchRequest()
        request.sortDescriptors = [NSSortDescriptor(key: "id", ascending: true)]
        
        do {
            let entities = try viewContext.fetch(request)
            return entities.map { $0.toViewModel() }
        } catch {
            print("Ошибка загрузки постов: \(error.localizedDescription)")
            return []
        }
    }
    
    /// Удаление всех постов
    func deleteAllPosts() {
        let request: NSFetchRequest<PostEntity> = PostEntity.fetchRequest()
        do {
            let posts = try viewContext.fetch(request)
            posts.forEach { viewContext.delete($0) }
            saveContext()
        } catch {
            print("Ошибка удаления постов: \(error.localizedDescription)")
        }
    }
    
    /// Обновление статуса лайка для поста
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
            print("Ошибка обновления лайка: \(error.localizedDescription)")
        }
        return false
    }
    
    /// Получение статуса лайка для поста
    func isLiked(postId: Int) -> Bool {
        let request: NSFetchRequest<PostEntity> = PostEntity.fetchRequest()
        request.predicate = NSPredicate(format: "id == %d", postId)
        
        do {
            if let post = try viewContext.fetch(request).first {
                return post.isLiked
            }
        } catch {
            print("Ошибка получения статуса лайка: \(error.localizedDescription)")
        }
        return false
    }
}

