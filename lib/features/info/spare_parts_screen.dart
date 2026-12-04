import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/theme/app_theme.dart';
import '../../core/constants/k.dart';

const _spareParts = [
  {'name': 'Display & Screen', 'icon': '📱', 'brands': 'Apple, Samsung, OnePlus'},
  {'name': 'Battery', 'icon': '🔋', 'brands': 'All brands'},
  {'name': 'Charging Port', 'icon': '🔌', 'brands': 'All brands'},
  {'name': 'Back Panel', 'icon': '📦', 'brands': 'Apple, Samsung'},
  {'name': 'Camera Module', 'icon': '📷', 'brands': 'Apple, Samsung, OnePlus'},
  {'name': 'Speaker', 'icon': '🔊', 'brands': 'All brands'},
  {'name': 'Microphone', 'icon': '🎤', 'brands': 'All brands'},
  {'name': 'Motherboard', 'icon': '🔧', 'brands': 'Apple, Samsung'},
  {'name': 'Fingerprint Sensor', 'icon': '👆', 'brands': 'Samsung, OnePlus, Xiaomi'},
  {'name': 'Volume Buttons', 'icon': '🔉', 'brands': 'All brands'},
];

class SparePartsScreen extends StatelessWidget {
  const SparePartsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: FD.lightGrey,
      appBar: AppBar(
        title: const Text('Spare Parts'),
        backgroundColor: FD.violet,
        foregroundColor: Colors.white,
      ),
      body: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            color: FD.primary,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Genuine Spare Parts', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: Colors.white)),
                const SizedBox(height: 4),
                Text('Quality-tested parts for all major brands', style: TextStyle(fontSize: 13, color: Colors.white.withOpacity(0.8))),
              ],
            ),
          ),
          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: _spareParts.length,
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemBuilder: (ctx, i) {
                final part = _spareParts[i];
                return Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: FD.border),
                  ),
                  child: Row(
                    children: [
                      Text(part['icon'] as String, style: const TextStyle(fontSize: 28)),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(part['name'] as String, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: FD.heading)),
                            Text(part['brands'] as String, style: const TextStyle(fontSize: 11, color: FD.secondaryText)),
                          ],
                        ),
                      ),
                      TextButton(
                        onPressed: () async {
                          final uri = Uri.parse('https://wa.me/${K.wa}?text=I need ${part['name']} spare part');
                          if (await canLaunchUrl(uri)) launchUrl(uri, mode: LaunchMode.externalApplication);
                        },
                        style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4), minimumSize: Size.zero),
                        child: const Text('Enquire', style: TextStyle(fontSize: 12)),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            child: ElevatedButton.icon(
              onPressed: () async {
                final uri = Uri.parse('https://wa.me/${K.wa}?text=I need a spare part for my phone');
                if (await canLaunchUrl(uri)) launchUrl(uri, mode: LaunchMode.externalApplication);
              },
              icon: const Icon(Icons.chat),
              label: const Text('Request a Part'),
              style: ElevatedButton.styleFrom(minimumSize: const Size(double.infinity, 50)),
            ),
          ),
        ],
      ),
    );
  }
}
