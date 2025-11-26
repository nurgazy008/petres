//
//  PostsViewModel.swift
//  petres
//
//  Created by Nurgazy Zhangozy on 25.11.2025.
//

import Foundation

/// Protocol for UI updates
protocol PostsViewModelDelegate: AnyObject {
    func didUpdatePosts()
    func didFailWithError(_ error: Error)
    func didStartLoading()
    func didFinishLoading()
}

/// ViewModel for posts screen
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
    
    /// Load posts (first from CoreData, then from network)
    func loadPosts(forceRefresh: Bool = false) {
        // If not force refresh, show CoreData data first
        if !forceRefresh {
            loadPostsFromCache()
        }
        
        // Load from network
        loadPostsFromNetwork(page: 1, isRefresh: forceRefresh)
    }
    
    /// Load next page (pagination)
    func loadNextPage() {
        guard !isLoading && hasMorePages else { return }
        currentPage += 1
        loadPostsFromNetwork(page: currentPage, isRefresh: false)
    }
    
    /// Toggle like for post
    func toggleLike(for postId: Int) {
        let newLikeStatus = coreDataManager.toggleLike(for: postId)
        
        // Update model
        if let index = posts.firstIndex(where: { $0.id == postId }) {
            posts[index].isLiked = newLikeStatus
            delegate?.didUpdatePosts()
        }
    }
    
    /// Check if there are more pages to load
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
    
    /// Load posts from network
    /// - Parameters:
    ///   - page: Page number for pagination
    ///   - isRefresh: true if this is refresh (pull-to-refresh), false if normal load
    private func loadPostsFromNetwork(page: Int, isRefresh: Bool) {
        // Prevent duplicate requests
        guard !isLoading else { return }
        
        isLoading = true
        delegate?.didStartLoading()
        
        // DispatchGroup waits for all async operations to finish
        // This loads posts and users in parallel (faster)
        let group = DispatchGroup()
        var fetchedPosts: [Post] = []
        var fetchedUsers: [User] = []
        var networkError: Error?
        
        // Load posts
        group.enter() // Tell group: operation starts
        networkService.fetchPosts(page: page, limit: postsPerPage) { result in
            switch result {
            case .success(let posts):
                fetchedPosts = posts
            case .failure(let error):
                networkError = error
            }
            group.leave() // Tell group: operation finished
        }
        
        // Load users (in parallel with posts)
        group.enter()
        networkService.fetchUsers { result in
            switch result {
            case .success(let users):
                fetchedUsers = users
            case .failure:
                // If failed to load users, continue without them
                // Names will be "User 1", "User 2", etc.
                break
            }
            group.leave()
        }
        
        // This block runs only when ALL operations in group finish
        group.notify(queue: .main) {
            self.isLoading = false
            self.delegate?.didFinishLoading()
            
            if let error = networkError {
                // If error and no cached data, show error
                if self.posts.isEmpty {
                    self.delegate?.didFailWithError(error)
                }
                return
            }
            
            // Check if there are more pages to load
            // If got fewer posts than requested - this is last page
            self.hasMorePages = fetchedPosts.count == self.postsPerPage
            
            // Create dictionary [userId: User] for fast user search by ID
            // This is faster than searching in array each time
            let usersDict = Dictionary(uniqueKeysWithValues: fetchedUsers.map { ($0.id, $0) })
            
            // Convert posts from API to ViewModel for UI display
            // For each post find user and check like status in CoreData
            let viewModels = fetchedPosts.map { post -> PostViewModel in
                let user = usersDict[post.userId] // Find user by ID
                let isLiked = self.coreDataManager.isLiked(postId: post.id) // Check like
                return PostViewModel(post: post, user: user, isLiked: isLiked)
            }
            
            if isRefresh || page == 1 {
                // If refresh or first page - replace all posts
                self.posts = viewModels
                // Save to CoreData (replace all old posts)
                self.coreDataManager.savePosts(fetchedPosts, users: usersDict)
            } else {
                // If pagination - add new posts to existing ones
                self.posts.append(contentsOf: viewModels)
                // Save new posts to CoreData (add to existing ones)
                self.coreDataManager.addPosts(fetchedPosts, users: usersDict)
            }
            
            // Notify ViewController that data updated
            self.delegate?.didUpdatePosts()
        }
    }
}

