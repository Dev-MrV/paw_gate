class ForumComment {
  final String id;
  final String author;
  final String authorAvatar;
  final String content;
  final String createdAt;

  ForumComment({
    required this.id,
    required this.author,
    required this.authorAvatar,
    required this.content,
    required this.createdAt,
  });

  factory ForumComment.fromJson(Map<String, dynamic> json) {
    return ForumComment(
      id: json['id'] as String,
      author: json['author'] as String,
      authorAvatar: json['authorAvatar'] as String,
      content: json['content'] as String,
      createdAt: json['createdAt'] as String,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'author': author,
      'authorAvatar': authorAvatar,
      'content': content,
      'createdAt': createdAt,
    };
  }
}

class ForumPost {
  final String id;
  final String author;
  final String authorAvatar;
  final String title;
  final String content;
  final String category; // 'nutrition' | 'grooming' | 'behavior' | 'health'
  final int likes;
  final List<String> likedBy; // list of user IDs who liked
  final List<ForumComment> comments;
  final String createdAt;

  ForumPost({
    required this.id,
    required this.author,
    required this.authorAvatar,
    required this.title,
    required this.content,
    required this.category,
    required this.likes,
    required this.likedBy,
    required this.comments,
    required this.createdAt,
  });

  factory ForumPost.fromJson(Map<String, dynamic> json) {
    return ForumPost(
      id: json['id'] as String,
      author: json['author'] as String,
      authorAvatar: json['authorAvatar'] as String,
      title: json['title'] as String,
      content: json['content'] as String,
      category: json['category'] as String,
      likes: json['likes'] as int,
      likedBy: (json['likedBy'] as List<dynamic>?)
              ?.map((e) => e as String)
              .toList() ??
          [],
      comments: (json['comments'] as List<dynamic>?)
              ?.map((c) => ForumComment.fromJson(c as Map<String, dynamic>))
              .toList() ??
          [],
      createdAt: json['createdAt'] as String,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'author': author,
      'authorAvatar': authorAvatar,
      'title': title,
      'content': content,
      'category': category,
      'likes': likes,
      'likedBy': likedBy,
      'comments': comments.map((c) => c.toJson()).toList(),
      'createdAt': createdAt,
    };
  }
}
