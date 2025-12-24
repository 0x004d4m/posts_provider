import 'package:flutter/material.dart';

class EmptyView extends StatelessWidget {
  final String? searchQuery;

  const EmptyView({super.key, this.searchQuery});

  @override
  Widget build(BuildContext context) {
    final String message = searchQuery == null || searchQuery!.isEmpty
        ? 'No posts available yet.'
        : 'No posts found for "$searchQuery".';

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Text(
          message,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodyLarge,
        ),
      ),
    );
  }
}


