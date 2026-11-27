import 'package:flutter/material.dart' hide Text;
import 'package:cinora/widgets/cinora_text.dart';
import '../models/movie.dart';
import '../services/user_data.dart';
import '../theme.dart';
import '../widgets/auth_widgets.dart';
import '../widgets/movie_widgets.dart';
import '../widgets/backdrops.dart';


Future<void> showReviewSheet(BuildContext context, Movie m) {
  final existing = UserData.instance.reviews[m.id];
  int stars = existing?.stars ?? 0;
  final ctrl = TextEditingController(text: existing?.text ?? '');
  final cs = Theme.of(context).colorScheme;

  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: cs.surface,
    shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setS) => Padding(
        padding: EdgeInsets.fromLTRB(
            24, 24, 24, MediaQuery.of(ctx).viewInsets.bottom + 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Review ${m.title}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTheme.serif(22, cs.onSurface)),
            const SizedBox(height: 8),
            Row(
              children: List.generate(
                5,
                (i) => IconButton(
                  padding: EdgeInsets.zero,
                  onPressed: () => setS(() => stars = i + 1),
                  icon: Icon(i < stars ? Icons.star : Icons.star_border,
                      color: const Color(0xFFF5A623), size: 36),
                ),
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: ctrl,
              maxLines: 4,
              decoration: InputDecoration(
                hintText: 'Write your thoughts...'.tr,
                filled: true,
                fillColor: cs.onSurface.withValues(alpha: 0.06),
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(18),
                    borderSide: BorderSide.none),
              ),
            ),
            const SizedBox(height: 16),
            PrimaryButton(
              label: 'Save Review',
              onTap: () {
                if (stars == 0) {
                  ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Tap the stars to rate it')));
                  return;
                }
                UserData.instance
                    .saveReview(UserReview(m, stars, ctrl.text.trim()));
                Navigator.pop(ctx);
              },
            ),
          ],
        ),
      ),
    ),
  );
}

class ReviewsScreen extends StatelessWidget {
  const ReviewsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
        return BackdropScaffold(
      style: BackdropStyle.soft,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        scrolledUnderElevation: 0,
        title: Text('Reviews & Ratings', style: AppTheme.serif(24, cs.onSurface)),
      ),
      body: ListenableBuilder(
        listenable: UserData.instance,
        builder: (context, _) {
          final list = UserData.instance.reviews.values.toList().reversed.toList();
          if (list.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('⭐', style: TextStyle(fontSize: 56)),
                    const SizedBox(height: 10),
                    Text('No reviews yet', style: AppTheme.serif(24, cs.onSurface)),
                    const SizedBox(height: 6),
                    const Text(
                        'Open any movie, tap Reviews, then Write a review.',
                        textAlign: TextAlign.center),
                  ],
                ),
              ),
            );
          }
          final total = list.fold<int>(0, (a, r) => a + r.stars);
          final avg = total / list.length;
          final counts =
              List.generate(5, (i) => list.where((r) => r.stars == 5 - i).length);

          return ListView(
            padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
            children: [
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: cs.surface,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: cs.onSurface.withValues(alpha: 0.08)),
                ),
                child: Row(
                  children: [
                    Column(
                      children: [
                        Text(avg.toStringAsFixed(1),
                            style: const TextStyle(
                                fontSize: 44, fontWeight: FontWeight.w800)),
                        Row(
                          children: List.generate(
                            5,
                            (i) => Icon(
                                i < avg.round() ? Icons.star : Icons.star_border,
                                color: const Color(0xFFF5A623),
                                size: 16),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text('${list.length} review${list.length == 1 ? '' : 's'}',
                            style: TextStyle(
                                fontSize: 12,
                                color: cs.onSurface.withValues(alpha: 0.65))),
                      ],
                    ),
                    const SizedBox(width: 20),
                    Expanded(
                      child: Column(
                        children: [
                          for (int i = 0; i < 5; i++)
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 3),
                              child: Row(children: [
                                Text('${5 - i}',
                                    style: const TextStyle(fontSize: 12)),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: LinearProgressIndicator(
                                    value: counts[i] / list.length,
                                    minHeight: 7,
                                    borderRadius: BorderRadius.circular(4),
                                    backgroundColor:
                                        cs.onSurface.withValues(alpha: 0.1),
                                    color: const Color(0xFFF5A623),
                                  ),
                                ),
                              ]),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              for (final r in list) _ReviewTile(r),
            ],
          );
        },
      ),
    );
  }
}

class _ReviewTile extends StatelessWidget {
  final UserReview review;
  const _ReviewTile(this.review);

  Future<void> _delete(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete review?'),
        content: Text('Your review of ${review.movie.title} will be removed.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Keep it')),
          TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Delete')),
        ],
      ),
    );
    if (ok == true) UserData.instance.deleteReview(review.movie.id);
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final m = review.movie;
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: cs.onSurface.withValues(alpha: 0.08)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          GestureDetector(
            onTap: () => openMovie(context, m),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: SizedBox(width: 62, height: 92, child: NetImage(m.poster)),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(m.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.w700)),
                const SizedBox(height: 4),
                Row(
                  children: List.generate(
                    5,
                    (i) => Icon(
                        i < review.stars ? Icons.star : Icons.star_border,
                        color: const Color(0xFFF5A623),
                        size: 18),
                  ),
                ),
                if (review.text.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(review.text,
                      maxLines: 4,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(height: 1.4, fontSize: 14)),
                ],
                const SizedBox(height: 4),
                Row(children: [
                  TextButton.icon(
                    onPressed: () => showReviewSheet(context, m),
                    icon: const Icon(Icons.edit_outlined, size: 16),
                    label: const Text('Edit'),
                  ),
                  TextButton.icon(
                    onPressed: () => _delete(context),
                    icon: const Icon(Icons.delete_outline, size: 16),
                    label: const Text('Delete'),
                  ),
                ]),
              ],
            ),
          ),
        ],
      ),
    );
  }
}