import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:get/get.dart';

import '../../core/constants/app_colors.dart';
import '../../core/utils/api_error_parser.dart';
import '../../data/repositories/company_repository.dart';

class FeedController extends GetxController {
  final CompanyRepository _repo = CompanyRepository();
  static const _storage = FlutterSecureStorage();

  final loading = true.obs;
  final posts = <Map<String, dynamic>>[].obs;
  final selectedFilter = 0.obs; // 0: All Posts, 1: My Posts
  final savedWorkIds = <String>{}.obs;
  final currentUserId = RxnString();

  final commentsLoading = false.obs;
  final comments = <Map<String, dynamic>>[].obs;

  @override
  void onInit() {
    super.onInit();
    _initUserAndLoad();
  }

  Future<void> _initUserAndLoad() async {
    currentUserId.value = await _storage.read(key: 'userId');
    await loadPosts();
  }

  Future<void> loadPosts() async {
    loading.value = true;
    try {
      if (currentUserId.value == null || currentUserId.value!.isEmpty) {
        currentUserId.value = await _storage.read(key: 'userId');
      }
      final data = await _repo.getFeedPosts();
      posts.assignAll(data);
    } catch (_) {
      // keep existing posts on transient error
    } finally {
      loading.value = false;
    }
  }

  List<Map<String, dynamic>> get visiblePosts {
    if (selectedFilter.value == 1) {
      return posts.where(isMyPost).toList();
    }
    return posts;
  }

  bool isMyPost(Map<String, dynamic> post) {
    if (post['isMyPost'] == true || post['isMine'] == true) return true;
    final uid = currentUserId.value;
    if (uid == null || uid.isEmpty) return false;
    final author = post['author'] is Map ? post['author'] as Map : {};
    final aId = (post['authorId'] ?? post['userId'] ?? author['id'])?.toString();
    return aId == uid;
  }

  void toggleSaveWork(String id) {
    if (savedWorkIds.contains(id)) {
      savedWorkIds.remove(id);
    } else {
      savedWorkIds.add(id);
    }
  }

  Future<bool> savePost({
    String? postId,
    required String title,
    required String description,
    String? location,
    List<String>? tags,
  }) async {
    try {
      final body = <String, dynamic>{
        if (title.trim().isNotEmpty) 'title': title.trim(),
        'description': description.trim(),
        if (location != null && location.trim().isNotEmpty) 'location': location.trim(),
        if (tags != null && tags.isNotEmpty) 'tags': tags,
        'visibility': 'PUBLIC',
      };
      if (postId != null && postId.isNotEmpty) {
        await _repo.updateFeedPost(postId, body);
        Get.snackbar(
          'Post Updated',
          'Your post has been updated.',
          backgroundColor: AppColors.success,
          colorText: Colors.white,
          snackPosition: SnackPosition.BOTTOM,
        );
      } else {
        await _repo.createFeedPost(body);
        Get.snackbar(
          'Posted',
          'Your update is now live on the feed.',
          backgroundColor: AppColors.success,
          colorText: Colors.white,
          snackPosition: SnackPosition.BOTTOM,
        );
      }
      await loadPosts();
      return true;
    } catch (e) {
      Get.snackbar(
        'Failed',
        ApiErrorParser.extractMessage(e, fallback: 'Unable to publish post.'),
        backgroundColor: AppColors.error,
        colorText: Colors.white,
        snackPosition: SnackPosition.BOTTOM,
      );
      return false;
    }
  }

  Future<void> deletePost(String postId) async {
    try {
      await _repo.deleteFeedPost(postId);
      posts.removeWhere((p) => (p['id'] ?? '').toString() == postId);
      Get.snackbar(
        'Deleted',
        'Post removed successfully.',
        snackPosition: SnackPosition.BOTTOM,
      );
    } catch (e) {
      Get.snackbar(
        'Error',
        ApiErrorParser.extractMessage(e),
        backgroundColor: AppColors.error,
        colorText: Colors.white,
        snackPosition: SnackPosition.BOTTOM,
      );
    }
  }

  Future<void> toggleLike(String postId) async {
    final idx = posts.indexWhere((p) => (p['id'] ?? '').toString() == postId);
    if (idx != -1) {
      final cur = Map<String, dynamic>.from(posts[idx]);
      final wasLiked = cur['isLiked'] == true;
      final oldCount = (cur['likesCount'] as num?)?.toInt() ?? 0;
      cur['isLiked'] = !wasLiked;
      cur['likesCount'] = wasLiked ? (oldCount > 0 ? oldCount - 1 : 0) : oldCount + 1;
      posts[idx] = cur;
    }
    try {
      final res = await _repo.togglePostLike(postId);
      if (idx != -1 && res.containsKey('likesCount')) {
        final cur = Map<String, dynamic>.from(posts[idx]);
        cur['isLiked'] = res['isLiked'] == true;
        cur['likesCount'] = res['likesCount'];
        posts[idx] = cur;
      }
    } catch (_) {}
  }

  Future<void> loadComments(String postId) async {
    commentsLoading.value = true;
    try {
      final list = await _repo.getPostComments(postId);
      comments.assignAll(list);
    } catch (_) {
      comments.clear();
    } finally {
      commentsLoading.value = false;
    }
  }

  Future<void> addComment(String postId, String text) async {
    if (text.trim().isEmpty) return;
    try {
      await _repo.addPostComment(postId, text.trim());
      await loadComments(postId);
      final idx = posts.indexWhere((p) => (p['id'] ?? '').toString() == postId);
      if (idx != -1) {
        final cur = Map<String, dynamic>.from(posts[idx]);
        cur['commentsCount'] = ((cur['commentsCount'] as num?)?.toInt() ?? 0) + 1;
        posts[idx] = cur;
      }
    } catch (e) {
      Get.snackbar(
        'Error',
        ApiErrorParser.extractMessage(e),
        backgroundColor: AppColors.error,
        colorText: Colors.white,
        snackPosition: SnackPosition.BOTTOM,
      );
    }
  }
}
