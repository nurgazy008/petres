//
//  PostsViewModel.swift
//  petres
//
//  Created by Nurgazy Zhangozy on 25.11.2025.
//

import Foundation

/// Протокол для обновления UI
protocol PostsViewModelDelegate: AnyObject {
    func didUpdatePosts()
    func didFailWithError(_ error: Error)
    func didStartLoading()
    func didFinishLoading()
}

/// ViewModel для экрана с постами
final class PostsViewModel {
    
    weak var delegate: PostsViewModelDelegate?
    
    private(set) var posts: [PostViewModel] = []
    private let networkService = NetworkService.shared
    private let coreDataManager = CoreDataManager.shared
    
    private var currentPage = 1
    private let postsPerPage = 20
    private var isLoading = false
    private var hasMorePages = true
    
    // MARK: - Public Methods
    
    /// Загрузка постов (сначала из CoreData, потом из сети)
    func loadPosts(forceRefresh: Bool = false) {
        // Если не принудительное обновление, сначала показываем данные из CoreData
        if !forceRefresh {
            loadPostsFromCache()
        }
        
        // Загружаем из сети
        loadPostsFromNetwork(page: 1, isRefresh: forceRefresh)
    }
    
    /// Загрузка следующей страницы (пагинация)
    func loadNextPage() {
        guard !isLoading && hasMorePages else { return }
        currentPage += 1
        loadPostsFromNetwork(page: currentPage, isRefresh: false)
    }
    
    /// Переключение лайка для поста
    func toggleLike(for postId: Int) {
        let newLikeStatus = coreDataManager.toggleLike(for: postId)
        
        // Обновляем модель
        if let index = posts.firstIndex(where: { $0.id == postId }) {
            posts[index].isLiked = newLikeStatus
            delegate?.didUpdatePosts()
        }
    }
    
    /// Проверка, есть ли еще страницы для загрузки
    var canLoadMore: Bool {
        return hasMorePages && !isLoading
    }
    
    // MARK: - Private Methods
    
    private func loadPostsFromCache() {
        let cachedPosts = coreDataManager.fetchPosts()
        if !cachedPosts.isEmpty {
            self.posts = cachedPosts
            delegate?.didUpdatePosts()
        }
    }
    
    /// Загрузка постов из сети
    /// - Parameters:
    ///   - page: Номер страницы для пагинации
    ///   - isRefresh: true если это обновление (pull-to-refresh), false если обычная загрузка
    private func loadPostsFromNetwork(page: Int, isRefresh: Bool) {
        // Защита от повторных запросов
        guard !isLoading else { return }
        
        isLoading = true
        delegate?.didStartLoading()
        
        // DispatchGroup позволяет дождаться завершения нескольких асинхронных операций
        // Это нужно, чтобы загрузить посты и пользователей параллельно (быстрее)
        let group = DispatchGroup()
        var fetchedPosts: [Post] = []
        var fetchedUsers: [User] = []
        var networkError: Error?
        
        // Загружаем посты
        group.enter() // Говорим группе: "Сейчас начнется операция"
        networkService.fetchPosts(page: page, limit: postsPerPage) { result in
            switch result {
            case .success(let posts):
                fetchedPosts = posts
            case .failure(let error):
                networkError = error
            }
            group.leave() // Говорим группе: "Операция завершена"
        }
        
        // Загружаем пользователей (параллельно с постами)
        group.enter()
        networkService.fetchUsers { result in
            switch result {
            case .success(let users):
                fetchedUsers = users
            case .failure:
                // Если не удалось загрузить пользователей, продолжаем без них
                // Имена будут "User 1", "User 2" и т.д.
                break
            }
            group.leave()
        }
        
        // Этот блок выполнится только когда ВСЕ операции в группе завершатся
        group.notify(queue: .main) {
            self.isLoading = false
            self.delegate?.didFinishLoading()
            
            if let error = networkError {
                // Если есть ошибка и нет кэшированных данных, показываем ошибку
                if self.posts.isEmpty {
                    self.delegate?.didFailWithError(error)
                }
                return
            }
            
            // Проверяем, есть ли еще страницы для загрузки
            // Если получили меньше постов, чем запрашивали - значит это последняя страница
            self.hasMorePages = fetchedPosts.count == self.postsPerPage
            
            // Создаем словарь [userId: User] для быстрого поиска пользователя по ID
            // Это эффективнее, чем искать в массиве каждый раз
            let usersDict = Dictionary(uniqueKeysWithValues: fetchedUsers.map { ($0.id, $0) })
            
            // Преобразуем посты из API в ViewModel для отображения в UI
            // Для каждого поста находим пользователя и проверяем статус лайка в CoreData
            let viewModels = fetchedPosts.map { post -> PostViewModel in
                let user = usersDict[post.userId] // Находим пользователя по ID
                let isLiked = self.coreDataManager.isLiked(postId: post.id) // Проверяем лайк
                return PostViewModel(post: post, user: user, isLiked: isLiked)
            }
            
            if isRefresh || page == 1 {
                // Если это обновление или первая страница - заменяем все посты
                self.posts = viewModels
                // Сохраняем в CoreData (заменяем все старые посты)
                self.coreDataManager.savePosts(fetchedPosts, users: usersDict)
            } else {
                // Если это пагинация - добавляем новые посты к существующим
                self.posts.append(contentsOf: viewModels)
                // Сохраняем новые посты в CoreData (добавляем к существующим)
                self.coreDataManager.addPosts(fetchedPosts, users: usersDict)
            }
            
            // Уведомляем ViewController, что данные обновились
            self.delegate?.didUpdatePosts()
        }
    }
}

