//
//  PostsViewController.swift
//  petres
//
//  Created by Nurgazy Zhangozy on 25.11.2025.
//

import UIKit

/// Главный экран с лентой постов
final class PostsViewController: UIViewController {
    
    // MARK: - Properties
    
    private let viewModel = PostsViewModel()
    
    private let tableView: UITableView = {
        let tableView = UITableView(frame: .zero, style: .plain)
        tableView.translatesAutoresizingMaskIntoConstraints = false
        tableView.rowHeight = UITableView.automaticDimension
        tableView.estimatedRowHeight = 150
        tableView.separatorStyle = .none
        return tableView
    }()
    
    private let loadingIndicator: UIActivityIndicatorView = {
        let indicator = UIActivityIndicatorView(style: .large)
        indicator.translatesAutoresizingMaskIntoConstraints = false
        indicator.hidesWhenStopped = true
        return indicator
    }()
    
    private let errorLabel: UILabel = {
        let label = UILabel()
        label.translatesAutoresizingMaskIntoConstraints = false
        label.textAlignment = .center
        label.numberOfLines = 0
        label.textColor = .systemRed
        label.isHidden = true
        return label
    }()
    
    private let refreshControl = UIRefreshControl()
    
    // MARK: - Lifecycle
    
    override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
        setupViewModel()
        loadPosts()
    }
    
    // MARK: - Setup
    
    private func setupUI() {
        view.backgroundColor = .systemBackground
        title = "Лента постов"
        
        view.addSubview(tableView)
        view.addSubview(loadingIndicator)
        view.addSubview(errorLabel)
        
        tableView.delegate = self
        tableView.dataSource = self
        tableView.register(PostTableViewCell.self, forCellReuseIdentifier: "PostCell")
        
        // Pull-to-refresh
        refreshControl.addTarget(self, action: #selector(refreshPosts), for: .valueChanged)
        tableView.refreshControl = refreshControl
        
        NSLayoutConstraint.activate([
            tableView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            tableView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            tableView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            tableView.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            
            loadingIndicator.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            loadingIndicator.centerYAnchor.constraint(equalTo: view.centerYAnchor),
            
            errorLabel.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            errorLabel.centerYAnchor.constraint(equalTo: view.centerYAnchor),
            errorLabel.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 32),
            errorLabel.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -32)
        ])
    }
    
    private func setupViewModel() {
        viewModel.delegate = self
    }
    
    // MARK: - Actions
    
    private func loadPosts() {
        viewModel.loadPosts(forceRefresh: false)
    }
    
    @objc private func refreshPosts() {
        viewModel.loadPosts(forceRefresh: true)
    }
}

// MARK: - UITableViewDataSource

extension PostsViewController: UITableViewDataSource {
    
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return viewModel.posts.count
    }
    
    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "PostCell", for: indexPath) as! PostTableViewCell
        let post = viewModel.posts[indexPath.row]
        cell.configure(with: post)
        
        cell.onLikeTapped = { [weak self] in
            self?.viewModel.toggleLike(for: post.id)
            // Анимация кнопки лайка
            cell.animateLikeButton()
        }
        
        return cell
    }
}

// MARK: - UITableViewDelegate

extension PostsViewController: UITableViewDelegate {
    
    /// Вызывается перед отображением ячейки
    /// Используется для реализации пагинации (подгрузки следующей страницы)
    func tableView(_ tableView: UITableView, willDisplay cell: UITableViewCell, forRowAt indexPath: IndexPath) {
        // Пагинация: загружаем следующую страницу, когда пользователь дошел до последних 3 ячеек
        // Это создает плавный UX - следующая страница загружается заранее
        let lastRow = viewModel.posts.count - 1
        if indexPath.row >= lastRow - 2 && viewModel.canLoadMore {
            viewModel.loadNextPage()
        }
    }
}

// MARK: - PostsViewModelDelegate

extension PostsViewController: PostsViewModelDelegate {
    
    func didUpdatePosts() {
        DispatchQueue.main.async { [weak self] in
            self?.tableView.reloadData()
            self?.refreshControl.endRefreshing()
        }
    }
    
    func didFailWithError(_ error: Error) {
        DispatchQueue.main.async { [weak self] in
            self?.errorLabel.text = "Ошибка загрузки: \(error.localizedDescription)\n\nПроверьте подключение к интернету"
            self?.errorLabel.isHidden = false
            self?.refreshControl.endRefreshing()
        }
    }
    
    func didStartLoading() {
        DispatchQueue.main.async { [weak self] in
            if self?.viewModel.posts.isEmpty == true {
                self?.loadingIndicator.startAnimating()
            }
            self?.errorLabel.isHidden = true
        }
    }
    
    func didFinishLoading() {
        DispatchQueue.main.async { [weak self] in
            self?.loadingIndicator.stopAnimating()
        }
    }
}

