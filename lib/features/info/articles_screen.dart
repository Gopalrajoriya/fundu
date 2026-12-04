import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';

const _articles = [
  {
    'title': 'How to Get the Best Price for Your Old Phone',
    'category': 'Selling Tips',
    'read': '5 min read',
    'icon': '📱',
  },
  {
    'title': 'Refurbished vs New Phone: What Should You Buy?',
    'category': 'Buying Guide',
    'read': '7 min read',
    'icon': '💡',
  },
  {
    'title': '10 Signs Your Phone Battery Needs Replacement',
    'category': 'Repair Guide',
    'read': '4 min read',
    'icon': '🔋',
  },
  {
    'title': 'How to Check if a Refurbished Phone is Genuine',
    'category': 'Buying Guide',
    'read': '6 min read',
    'icon': '✅',
  },
  {
    'title': 'Screen Repair: DIY vs Professional Service',
    'category': 'Repair Guide',
    'read': '5 min read',
    'icon': '🔧',
  },
  {
    'title': 'E-Waste: Why Recycling Your Old Phone Matters',
    'category': 'Environment',
    'read': '4 min read',
    'icon': '♻️',
  },
];

class ArticlesScreen extends StatelessWidget {
  const ArticlesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: FD.lightGrey,
      appBar: AppBar(
        title: const Text('Articles & Tips'),
        backgroundColor: FD.violet,
        foregroundColor: Colors.white,
      ),
      body: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: _articles.length,
        separatorBuilder: (_, __) => const SizedBox(height: 10),
        itemBuilder: (ctx, i) {
          final article = _articles[i];
          return Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: FD.border),
            ),
            child: Row(
              children: [
                Container(
                  width: 56, height: 56,
                  decoration: BoxDecoration(
                    color: FD.lightGrey,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Center(child: Text(article['icon'] as String, style: const TextStyle(fontSize: 28))),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: FD.lightGrey,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(article['category'] as String,
                            style: const TextStyle(fontSize: 10, color: FD.heading, fontWeight: FontWeight.w600)),
                      ),
                      const SizedBox(height: 6),
                      Text(article['title'] as String,
                          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: FD.heading),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis),
                      const SizedBox(height: 4),
                      Text(article['read'] as String, style: const TextStyle(fontSize: 11, color: FD.secondaryText)),
                    ],
                  ),
                ),
                const Icon(Icons.arrow_forward_ios, size: 14, color: FD.secondaryText),
              ],
            ),
          );
        },
      ),
    );
  }
}
