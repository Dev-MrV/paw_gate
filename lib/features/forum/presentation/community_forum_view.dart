import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_back_scope.dart';
import '../../../core/widgets/app_photo.dart';
import '../../../core/models/forum_post.dart';
import '../../../core/providers/app_provider.dart';

class CommunityForumView extends StatefulWidget {
  const CommunityForumView({super.key, this.onBack});

  final VoidCallback? onBack;

  @override
  State<CommunityForumView> createState() => _CommunityForumViewState();
}

class _CommunityForumViewState extends State<CommunityForumView> {
  String _activeCategory = 'all'; // 'all' | 'nutrition' | 'grooming' | 'behavior' | 'health'
  String _searchQuery = '';
  String? _expandedPostId; // ID of post which has comments drawer expanded
  AppBackScope? _backScope;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _backScope = AppBackScope.maybeOf(context);
    _backScope?.onRegister(3, _handleBackPressed);
  }

  @override
  void dispose() {
    _backScope?.onUnregister(3);
    super.dispose();
  }

  bool _handleBackPressed() {
    if (_expandedPostId != null) {
      setState(() => _expandedPostId = null);
      return true;
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.bgBase,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: widget.onBack != null
            ? IconButton(
                icon: const Icon(Icons.arrow_back, color: AppTheme.primaryCharcoal),
                tooltip: 'Back',
                onPressed: widget.onBack,
              )
            : null,
        title: Text(
          'Care Advice Feed',
          style: AppTheme.headingStyle(fontSize: 18),
        ),
        actions: [
          // Create Post Plus Button
          IconButton(
            icon: const Icon(Icons.add_circle, color: AppTheme.brandOrange, size: 28),
            onPressed: () => _openCreatePostDialog(context),
            tooltip: 'Publish Tip',
          ),
          const SizedBox(width: 8),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1.0),
          child: Container(color: AppTheme.borderGray, height: 1.0),
        ),
      ),
      body: Consumer<AppProvider>(
        builder: (context, provider, child) {
          final filtered = provider.forumPosts.where((post) {
            final matchCat = _activeCategory == 'all' || post.category == _activeCategory;
            final matchQuery = post.title.toLowerCase().contains(_searchQuery.toLowerCase()) ||
                post.content.toLowerCase().contains(_searchQuery.toLowerCase());
            return matchCat && matchQuery;
          }).toList();

          return Column(
            children: [
              // Search Advice & Category Pills
              Container(
                color: Colors.white,
                padding: const EdgeInsets.all(12.0),
                child: Column(
                  children: [
                    TextField(
                      onChanged: (val) => setState(() => _searchQuery = val),
                      style: AppTheme.bodyStyle(fontSize: 12),
                      decoration: InputDecoration(
                        hintText: 'Search puppy chewing habits, raw beef diets...',
                        hintStyle: AppTheme.bodyStyle(fontSize: 12, color: Colors.grey.shade400),
                        prefixIcon: const Icon(Icons.search, size: 18, color: Colors.grey),
                        filled: true,
                        fillColor: AppTheme.bgBase,
                        contentPadding: const EdgeInsets.symmetric(vertical: 8),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      physics: const BouncingScrollPhysics(),
                      child: Row(
                        children: [
                          _buildCategoryPill('all', '💬 All Feed'),
                          _buildCategoryPill('nutrition', '🍖 Diet Advice'),
                          _buildCategoryPill('grooming', '✂️ Styling Set'),
                          _buildCategoryPill('behavior', '🐕 Habits'),
                          _buildCategoryPill('health', '🏥 Medical'),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Container(color: AppTheme.borderGray, height: 1.0),

              // Forum Feed
              Expanded(
                child: filtered.isEmpty
                    ? _buildEmptyState()
                    : ListView.builder(
                        padding: const EdgeInsets.all(12),
                        physics: const BouncingScrollPhysics(),
                        itemCount: filtered.length,
                        itemBuilder: (context, idx) {
                          final post = filtered[idx];
                          final commentsExpanded = _expandedPostId == post.id;
                          return _buildPostCard(context, post, commentsExpanded, provider);
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }

  // --- Category Filters ---
  Widget _buildCategoryPill(String category, String label) {
    final active = _activeCategory == category;
    return GestureDetector(
      onTap: () {
        setState(() {
          _activeCategory = category;
          _expandedPostId = null;
        });
      },
      child: Container(
        margin: const EdgeInsets.only(right: 6.0),
        padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 8.0),
        decoration: BoxDecoration(
          color: active ? AppTheme.primaryCharcoal : Colors.white,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: active ? AppTheme.primaryCharcoal : AppTheme.borderGray,
          ),
        ),
        child: Text(
          label,
          style: AppTheme.bodyStyle(
            fontSize: 10,
            color: active ? Colors.white : Colors.grey.shade600,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.help_outline, size: 48, color: Colors.grey.shade300),
            const SizedBox(height: 8),
            Text('No advice posts found.', style: AppTheme.headingStyle(fontSize: 14)),
            Text('Share your experiences by clicking the plus icon.', style: AppTheme.bodyStyle(fontSize: 11)),
          ],
        ),
      ),
    );
  }

  // --- Forum Post Card Widget ---
  Widget _buildPostCard(BuildContext context, ForumPost post, bool commentsExpanded, AppProvider provider) {
    final userHasLiked = post.likedBy.contains('current_user');
    
    // Category Label Details
    Color categoryBg = Colors.grey.shade100;
    Color categoryText = Colors.grey.shade800;
    if (post.category == 'nutrition') {
      categoryBg = Colors.amber.shade50;
      categoryText = Colors.amber.shade800;
    } else if (post.category == 'grooming') {
      categoryBg = Colors.green.shade50;
      categoryText = Colors.green.shade800;
    } else if (post.category == 'behavior') {
      categoryBg = Colors.blue.shade50;
      categoryText = Colors.blue.shade800;
    } else if (post.category == 'health') {
      categoryBg = Colors.indigo.shade50;
      categoryText = Colors.indigo.shade800;
    }

    final commentController = TextEditingController();

    return Card(
      margin: const EdgeInsets.only(bottom: 12.0),
      child: Padding(
        padding: const EdgeInsets.all(14.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Header Profile Info
            Row(
              children: [
                ClipOval(
                  child: AppPhoto(post.authorAvatar, size: 32),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(post.author, style: AppTheme.headingStyle(fontSize: 12)),
                          if (post.author == 'You (Pet Owner)') ...[
                            const SizedBox(width: 4),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                              decoration: BoxDecoration(color: AppTheme.bgBase, border: Border.all(color: AppTheme.borderGray), borderRadius: BorderRadius.circular(4)),
                              child: Text('Me', style: AppTheme.monoStyle(fontSize: 7, color: Colors.grey)),
                            ),
                          ],
                        ],
                      ),
                      Text(
                        post.createdAt.split('T')[0],
                        style: AppTheme.monoStyle(fontSize: 8, color: Colors.grey.shade400),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(color: categoryBg, borderRadius: BorderRadius.circular(4)),
                  child: Text(
                    post.category.toUpperCase(),
                    style: TextStyle(fontSize: 8, fontWeight: FontWeight.bold, color: categoryText),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),

            // Subject Info
            Text(post.title, style: AppTheme.headingStyle(fontSize: 13)),
            const SizedBox(height: 4),
            Text(
              post.content,
              style: AppTheme.bodyStyle(fontSize: 11, color: Colors.grey.shade600),
            ),
            const SizedBox(height: 12),
            const Divider(),

            // Actions Bar
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                // Likes button
                TextButton.icon(
                  onPressed: () => provider.likeForumPost(post.id),
                  icon: Icon(
                    userHasLiked ? Icons.favorite : Icons.favorite_border,
                    size: 16,
                    color: userHasLiked ? Colors.red : Colors.grey,
                  ),
                  label: Text(
                    '${post.likes} Likes',
                    style: AppTheme.bodyStyle(
                      fontSize: 11,
                      color: userHasLiked ? Colors.red : Colors.grey.shade600,
                      fontWeight: userHasLiked ? FontWeight.bold : FontWeight.normal,
                    ),
                  ),
                ),
                // Comments trigger
                TextButton.icon(
                  onPressed: () {
                    setState(() {
                      _expandedPostId = commentsExpanded ? null : post.id;
                    });
                  },
                  icon: const Icon(Icons.chat_bubble_outline, size: 16, color: Colors.grey),
                  label: Text(
                    '${post.comments.length} Comments / Thread',
                    style: AppTheme.bodyStyle(fontSize: 11, color: Colors.grey.shade600),
                  ),
                ),
              ],
            ),

            // Expanded comments drawer tray
            if (commentsExpanded) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppTheme.bgBase,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppTheme.borderGray),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text('DISCUSSION REPLIES', style: AppTheme.monoStyle(fontSize: 8, color: Colors.grey.shade400, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),

                    if (post.comments.isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Text(
                          'No comments posted yet. Start the advice sequence below!',
                          style: AppTheme.bodyStyle(fontSize: 10, color: Colors.grey.shade400, fontWeight: FontWeight.bold),
                        ),
                      )
                    else
                      ...post.comments.map((comment) {
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 8.0),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              ClipOval(
                                child: AppPhoto(comment.authorAvatar, size: 24),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Container(
                                  padding: const EdgeInsets.all(8),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(color: AppTheme.borderGray),
                                  ),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                        children: [
                                          Text(comment.author, style: AppTheme.headingStyle(fontSize: 10)),
                                          Text(comment.createdAt.split('T')[0], style: AppTheme.monoStyle(fontSize: 7, color: Colors.grey)),
                                        ],
                                      ),
                                      const SizedBox(height: 2),
                                      Text(comment.content, style: AppTheme.bodyStyle(fontSize: 10)),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        );
                      }),

                    // Add reply Input Form
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Expanded(
                          child: SizedBox(
                            height: 36,
                            child: TextField(
                              controller: commentController,
                              style: AppTheme.bodyStyle(fontSize: 11),
                              decoration: InputDecoration(
                                hintText: 'Share your pet tip / answer...',
                                hintStyle: AppTheme.bodyStyle(fontSize: 11, color: Colors.grey.shade400),
                                contentPadding: const EdgeInsets.symmetric(horizontal: 10),
                                filled: true,
                                fillColor: Colors.white,
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(8),
                                  borderSide: const BorderSide(color: AppTheme.borderGray),
                                ),
                                enabledBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(8),
                                  borderSide: const BorderSide(color: AppTheme.borderGray),
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        SizedBox(
                          height: 36,
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppTheme.primaryCharcoal,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                              padding: const EdgeInsets.symmetric(horizontal: 12),
                            ),
                            onPressed: () {
                              if (commentController.text.trim().isEmpty) return;
                              provider.addForumComment(post.id, commentController.text.trim());
                              commentController.clear();
                            },
                            child: const Icon(Icons.send, color: Colors.white, size: 14),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  // --- Create Post Dialog Overlay ---
  void _openCreatePostDialog(BuildContext context) {
    String selectedCategory = 'nutrition';
    final titleController = TextEditingController();
    final contentController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: Text('Share Pet Care Advice', style: AppTheme.headingStyle(fontSize: 15)),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    DropdownButtonFormField<String>(
                      initialValue: selectedCategory,
                      decoration: const InputDecoration(labelText: 'Tip Category'),
                      items: const [
                        DropdownMenuItem(value: 'nutrition', child: Text('🍖 Culinary & Nutritional diets')),
                        DropdownMenuItem(value: 'grooming', child: Text('✂️ Grooming & Styling tips')),
                        DropdownMenuItem(value: 'behavior', child: Text('🐕 Habit & Behavior therapies')),
                        DropdownMenuItem(value: 'health', child: Text('🏥 Medical & Vaccine info')),
                      ],
                      onChanged: (val) {
                        if (val != null) {
                          setDialogState(() => selectedCategory = val);
                        }
                      },
                    ),
                    const SizedBox(height: 6),
                    TextField(
                      controller: titleController,
                      maxLength: 100,
                      decoration: const InputDecoration(labelText: 'Discussion Title', hintText: 'E.g., Easy trick to clean teeth safely'),
                      style: AppTheme.bodyStyle(fontSize: 12),
                    ),
                    const SizedBox(height: 6),
                    TextField(
                      controller: contentController,
                      maxLines: 4,
                      decoration: const InputDecoration(
                        labelText: 'Advice Content / Instructions',
                        hintText: 'Provide details about your experiment, medical clinic advice, or daily routines...',
                      ),
                      style: AppTheme.bodyStyle(fontSize: 12),
                    ),
                    const SizedBox(height: 12),
                    Consumer<AppProvider>(
                      builder: (context, provider, child) {
                        return Container(
                          padding: const EdgeInsets.all(8),
                          width: double.infinity,
                          decoration: BoxDecoration(color: AppTheme.bgPeach, borderRadius: BorderRadius.circular(6)),
                          child: Text(
                            '🐾 Author credit: ${provider.petProfile.name}\'s Owner',
                            textAlign: TextAlign.center,
                            style: AppTheme.bodyStyle(fontSize: 9, color: AppTheme.brandOrange, fontWeight: FontWeight.bold),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(backgroundColor: AppTheme.primaryCharcoal),
                  onPressed: () {
                    if (titleController.text.trim().isEmpty || contentController.text.trim().isEmpty) return;
                    context.read<AppProvider>().addForumPost(
                          titleController.text.trim(),
                          contentController.text.trim(),
                          selectedCategory,
                        );
                    Navigator.pop(context);
                  },
                  child: const Text('Publish Post', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                ),
              ],
            );
          },
        );
      },
    );
  }
}
