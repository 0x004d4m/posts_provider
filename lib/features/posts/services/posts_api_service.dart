import '../../../core/config/app_config.dart';
import '../../../core/network/dio_client.dart';
import '../models/post.dart';

/// API service for posts
/// Handles all HTTP calls related to posts
/// No business logic here, just API communication
class PostsApiService {
  final DioClient _client = DioClient.instance;

  /// Fetch paginated list of posts
  ///
  /// [page] - Page number (starts from 1)
  /// [perPage] - Number of items per page
  /// [search] - Optional search query to filter posts
  Future<PostsResponse> getPosts({
    int page = 1,
    int perPage = AppConfig.defaultPerPage,
    String? search,
  }) async {
    final Map<String, dynamic> queryParams = <String, dynamic>{
      'page': page,
      'per_page': perPage,
    };

    if (search != null && search.isNotEmpty) {
      queryParams['search'] = search;
    }

    final response = await _client.get(
      AppConfig.postsEndpoint,
      queryParameters: queryParams,
    );

    return PostsResponse.fromJson(response.data as Map<String, dynamic>);
  }
}


