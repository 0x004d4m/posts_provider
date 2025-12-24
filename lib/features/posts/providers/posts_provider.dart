import 'package:flutter/foundation.dart';

import '../../../core/config/app_config.dart';
import '../models/post.dart';
import '../services/posts_api_service.dart';

/// Base state class for posts
/// All states extend this for type safety
abstract class PostsState {
  const PostsState();
}

/// Initial state - app just started
class PostsInitial extends PostsState {
  const PostsInitial();
}

/// Loading state - fetching posts for the first time
class PostsLoading extends PostsState {
  const PostsLoading();
}

/// Success state - posts loaded successfully
class PostsSuccess extends PostsState {
  final List<Post> posts;
  final bool hasMore;
  final bool isLoadingMore;
  final String? currentSearchQuery;

  const PostsSuccess({
    required this.posts,
    required this.hasMore,
    this.isLoadingMore = false,
    this.currentSearchQuery,
  });

  /// Create a copy with updated fields
  PostsSuccess copyWith({
    List<Post>? posts,
    bool? hasMore,
    bool? isLoadingMore,
    String? currentSearchQuery,
  }) {
    return PostsSuccess(
      posts: posts ?? this.posts,
      hasMore: hasMore ?? this.hasMore,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      currentSearchQuery: currentSearchQuery ?? this.currentSearchQuery,
    );
  }
}

/// Error state - something went wrong
class PostsError extends PostsState {
  final String message;

  const PostsError(this.message);
}

/// Empty state - no posts found
class PostsEmpty extends PostsState {
  final String? searchQuery;

  const PostsEmpty([this.searchQuery]);
}

/// PostsProvider - manages posts state and business logic using ChangeNotifier
///
/// Responsibilities:
/// - Load initial posts
/// - Handle search with query
/// - Load more posts (pagination)
/// - Handle errors and retry
class PostsProvider extends ChangeNotifier {
  final PostsApiService _apiService;
  int _currentPage = 1;
  String? _currentSearchQuery;

  PostsState _state = const PostsInitial();

  PostsProvider({PostsApiService? apiService})
      : _apiService = apiService ?? PostsApiService();

  PostsState get state => _state;

  void _setState(PostsState newState) {
    _state = newState;
    notifyListeners();
  }

  /// Load initial posts (page 1)
  /// Resets pagination and search
  Future<void> load() async {
    _setState(const PostsLoading());
    _currentPage = 1;
    _currentSearchQuery = null;

    try {
      final response = await _apiService.getPosts(
        page: _currentPage,
        perPage: AppConfig.defaultPerPage,
      );

      if (response.posts.isEmpty) {
        _setState(const PostsEmpty());
      } else {
        _setState(
          PostsSuccess(
            posts: response.posts,
            hasMore: response.hasMore,
          ),
        );
      }
    } catch (e) {
      _setState(PostsError(e.toString()));
    }
  }

  /// Search posts with query
  /// Resets to page 1 and replaces current list
  Future<void> search(String query) async {
    // If query is empty, just load normally
    if (query.trim().isEmpty) {
      await load();
      return;
    }

    _setState(const PostsLoading());
    _currentPage = 1;
    _currentSearchQuery = query.trim();

    try {
      final response = await _apiService.getPosts(
        page: _currentPage,
        perPage: AppConfig.defaultPerPage,
        search: _currentSearchQuery,
      );

      if (response.posts.isEmpty) {
        _setState(PostsEmpty(_currentSearchQuery));
      } else {
        _setState(
          PostsSuccess(
            posts: response.posts,
            hasMore: response.hasMore,
            currentSearchQuery: _currentSearchQuery,
          ),
        );
      }
    } catch (e) {
      _setState(PostsError(e.toString()));
    }
  }

  /// Load more posts (next page)
  /// Appends to existing list
  /// Does nothing if already loading or no more pages
  Future<void> loadMore() async {
    final currentState = _state;

    // Only load more if we're in success state
    if (currentState is! PostsSuccess) return;

    // Don't load if already loading more or no more pages
    if (currentState.isLoadingMore || !currentState.hasMore) return;

    // Emit loading more state
    _setState(currentState.copyWith(isLoadingMore: true));

    try {
      _currentPage++;
      final response = await _apiService.getPosts(
        page: _currentPage,
        perPage: AppConfig.defaultPerPage,
        search: _currentSearchQuery,
      );

      // Append new posts to existing list
      final updatedPosts = <Post>[
        ...currentState.posts,
        ...response.posts,
      ];

      _setState(
        PostsSuccess(
          posts: updatedPosts,
          hasMore: response.hasMore,
          isLoadingMore: false,
          currentSearchQuery: _currentSearchQuery,
        ),
      );
    } catch (e) {
      // On error, revert to previous state (keep existing posts)
      _setState(currentState.copyWith(isLoadingMore: false));
      // Re-throw to allow UI to show snackbar
      throw e;
    }
  }

  /// Retry loading after error
  /// Reloads current page with current search query
  Future<void> retry() async {
    if (_currentSearchQuery != null) {
      await search(_currentSearchQuery!);
    } else {
      await load();
    }
  }
}


