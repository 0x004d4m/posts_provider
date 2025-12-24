import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../posts/ui/posts_page.dart';
import 'login_page.dart';
import '../providers/auth_provider.dart';

/// Wrapper widget that handles authentication routing
/// Shows login page if unauthenticated, posts page if authenticated
class AuthWrapper extends StatelessWidget {
  const AuthWrapper({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<AuthProvider>(
      builder: (BuildContext context, AuthProvider authProvider, _) {
        final AuthState state = authProvider.state;

        if (state is AuthLoading || state is AuthInitial) {
          return const Scaffold(
            body: Center(
              child: CircularProgressIndicator(),
            ),
          );
        }

        if (state is AuthAuthenticated) {
          return const PostsPage();
        }

        // AuthUnauthenticated or AuthError
        return const LoginPage();
      },
    );
  }
}


