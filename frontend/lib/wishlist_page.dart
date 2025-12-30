import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'services/api_service.dart';
import 'task_detail_page.dart';
import 'services/translation_service.dart';

class WishlistPage extends StatelessWidget {
  final List<dynamic> allTasks;
  final ApiService apiService;
  final VoidCallback onRefresh;

  const WishlistPage({
    super.key,
    required this.allTasks,
    required this.apiService,
    required this.onRefresh,
  });

  @override
  Widget build(BuildContext context) {
    // Filter: Check for 'Wishlist' category
    final wishlistItems = allTasks.where((t) {
      final cat = (t['category'] ?? '').toString().toLowerCase();
      final status = t['status'];
      return cat == 'wishlist' && status != 'done';
    }).toList();

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              TranslationService.get('wishlist_title'),
              style: GoogleFonts.poppins(fontWeight: FontWeight.bold),
            ),
            if (wishlistItems.isNotEmpty)
              Text(
                "${wishlistItems.length} ${TranslationService.get('dreams')}",
                style: GoogleFonts.inter(fontSize: 12, color: Colors.grey),
              ),
          ],
        ),
      ),
      body: wishlistItems.isEmpty
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.favorite_border_rounded,
                    size: 80,
                    color: Colors.pinkAccent.withOpacity(0.3),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    TranslationService.get('make_wish'),
                    style: GoogleFonts.poppins(
                      fontSize: 20,
                      fontWeight: FontWeight.w600,
                      color: Colors.grey,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    TranslationService.get('wishlist_hint'),
                    style: GoogleFonts.inter(color: Colors.grey),
                  ),
                ],
              ),
            )
          : GridView.builder(
              padding: const EdgeInsets.all(16),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 16,
                mainAxisSpacing: 16,
                childAspectRatio: 0.85,
              ),
              itemCount: wishlistItems.length,
              itemBuilder: (context, index) {
                return _buildWishCard(context, wishlistItems[index]);
              },
            ),
    );
  }

  Widget _buildWishCard(BuildContext context, dynamic item) {
    return GestureDetector(
      onTap: () async {
        final res = await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => TaskDetailPage(task: item, apiService: apiService),
          ),
        );
        if (res == true) onRefresh();
      },
      child: Container(
        decoration: BoxDecoration(
          // GRADIENT for Dreamy effect
          gradient: LinearGradient(
            colors: Theme.of(context).brightness == Brightness.dark
                ? [const Color(0xFF232526), const Color(0xFF414345)]
                : [Colors.white, const Color(0xFFFDFBFB)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: Colors.pinkAccent.withOpacity(0.15),
              blurRadius: 15,
              offset: const Offset(0, 8),
            ),
          ],
          border: Border.all(
            color: Colors.white.withOpacity(0.1),
            width: 1,
          ), // Glass border
        ),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.pinkAccent.withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.auto_awesome_rounded, // Improved Icon
                  color: Colors.pinkAccent,
                  size: 24,
                ),
              ),
              const Spacer(),
              Text(
                item['title'] ?? 'Dream',
                style: GoogleFonts.poppins(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  height: 1.2,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 6),
              Text(
                item['description'] ?? TranslationService.get('no_details'),
                style: GoogleFonts.inter(fontSize: 11, color: Colors.grey),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 12),
              // "Got it!" button
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: () async {
                    await apiService.updateTask(item['id'], status: 'done');
                    onRefresh();
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(TranslationService.get('wish_granted')),
                      ),
                    );
                  },
                  style: OutlinedButton.styleFrom(
                    side: BorderSide(color: Colors.pinkAccent.withOpacity(0.3)),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    padding: EdgeInsets.zero,
                    minimumSize: const Size(0, 32),
                  ),
                  child: Text(
                    TranslationService.get('got_it'),
                    style: const TextStyle(
                      fontSize: 12,
                      color: Colors.pinkAccent,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
