import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/utils/debouncer.dart';
import '../../auth/providers/auth_provider.dart';
import '../providers/posts_provider.dart';
import 'widgets/post_card.dart';
import 'widgets/loading_view.dart';
import 'widgets/error_view.dart';
import 'widgets/empty_view.dart';

/// Main posts page
/// Displays search bar, posts list, and load more button
class PostsPage extends StatefulWidget {
  const PostsPage({super.key});

  @override
  State<PostsPage> createState() => _PostsPageState();
}

class _PostsPageState extends State<PostsPage> {
  final TextEditingController _searchController = TextEditingController();
  final Debouncer _debouncer =
      Debouncer(delay: const Duration(milliseconds: 500));

  PostsProvider get _provider => context.read<PostsProvider>();

  @override
  void initState() {
    super.initState();
    // Load initial posts
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _provider.load();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    _debouncer.dispose();
    super.dispose();
  }

  void _onSearchChanged(String query) {
    // Debounce search to avoid too many API calls
    _debouncer.call(() {
      _provider.search(query);
    });
  }

  void _onLoadMore() {
    _provider.loadMore().catchError((Object error) {
      // Show snackbar for load more errors (non-blocking)
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to load more posts: $error'),
            action: SnackBarAction(
              label: 'Retry',
              onPressed: () => _provider.loadMore(),
            ),
          ),
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Posts'),
        elevation: 0,
        actions: <Widget>[
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: _handleLogout,
            tooltip: 'Logout',
          ),
        ],
      ),
      body: Column(
        children: <Widget>[
          // Search bar
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Search posts...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: ValueListenableBuilder<TextEditingValue>(
                  valueListenable: _searchController,
                  builder: (BuildContext context, TextEditingValue value,
                      Widget? child) {
                    return value.text.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear),
                            onPressed: () {
                              _searchController.clear();
                              _provider.load();
                            },
                          )
                        : const SizedBox.shrink();
                  },
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                filled: true,
                fillColor: Colors.grey[100],
              ),
              onChanged: _onSearchChanged,
            ),
          ),
          // Posts list
          Expanded(
            child: Consumer<PostsProvider>(
              builder: (BuildContext context, PostsProvider provider, _) {
                final PostsState state = provider.state;

                if (state is PostsLoading || state is PostsInitial) {
                  return const LoadingView();
                }

                if (state is PostsError) {
                  return ErrorView(
                    message: state.message,
                    onRetry: () => provider.retry(),
                  );
                }

                if (state is PostsEmpty) {
                  return EmptyView(searchQuery: state.searchQuery);
                }

                if (state is PostsSuccess) {
                  if (state.posts.isEmpty) {
                    return EmptyView(searchQuery: state.currentSearchQuery);
                  }

                  return Column(
                    children: <Widget>[
                      // Posts list
                      Expanded(
                        child: RefreshIndicator(
                          onRefresh: () async {
                            if (state.currentSearchQuery != null) {
                              await provider.search(state.currentSearchQuery!);
                            } else {
                              await provider.load();
                            }
                          },
                          child: ListView.builder(
                            itemCount: state.posts.length,
                            itemBuilder: (BuildContext context, int index) {
                              return PostCard(post: state.posts[index]);
                            },
                          ),
                        ),
                      ),
                      // Load more button
                      if (state.hasMore)
                        Padding(
                          padding: const EdgeInsets.all(16),
                          child: SizedBox(
                            width: double.infinity,
                            child: ElevatedButton(
                              onPressed:
                                  state.isLoadingMore ? null : _onLoadMore,
                              style: ElevatedButton.styleFrom(
                                padding:
                                    const EdgeInsets.symmetric(vertical: 16),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              child: state.isLoadingMore
                                  ? const SizedBox(
                                      height: 20,
                                      width: 20,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        valueColor:
                                            AlwaysStoppedAnimation<Color>(
                                                Colors.white),
                                      ),
                                    )
                                  : const Text('Load More'),
                            ),
                          ),
                        ),
                    ],
                  );
                }

                // Fallback
                return const LoadingView();
              },
            ),
          ),
        ],
      ),
    );
  }

  void _handleLogout() {
    showDialog<void>(
      context: context,
      builder: (BuildContext context) => AlertDialog(
        title: const Text('Logout'),
        content: const Text('Are you sure you want to logout?'),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              context.read<AuthProvider>().logout();
            },
            child: const Text('Logout'),
          ),
        ],
      ),
    );
  }
}


