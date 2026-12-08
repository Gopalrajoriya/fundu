import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:shimmer/shimmer.dart';

import '../theme/app_theme.dart';
import '../constants/k.dart';

// ─── Smart Image Widget (handles URL + base64) ────────────────────────────────

class FunduImage extends StatelessWidget {
  final String? url;
  final double? width;
  final double? height;
  final BoxFit fit;

  const FunduImage({
    super.key,
    required this.url,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
  });

  @override
  Widget build(BuildContext context) {
    final u = url ?? '';

    if (u.isEmpty) {
      return _placeholder(width, height);
    }

    // base64 image (data:image/...;base64,...)
    if (u.startsWith('data:image')) {
      try {
        final comma = u.indexOf(',');
        if (comma != -1) {
          final bytes = base64Decode(u.substring(comma + 1));
          return Image.memory(
            bytes,
            width: width,
            height: height,
            fit: fit,
            errorBuilder: (_, __, ___) => _placeholder(width, height),
          );
        }
      } catch (_) {}
      return _placeholder(width, height);
    }

    // Regular URL — force JPEG for Cloudinary f_auto URLs (WebP decode fails on older Android)
    final safeUrl = u.contains('cloudinary.com') && u.contains('f_auto')
        ? u.replaceAll('f_auto,q_auto', 'f_jpg,q_auto')
        : u;
    return CachedNetworkImage(
      imageUrl: safeUrl,
      width: width,
      height: height,
      fit: fit,
      placeholder: (_, __) =>
          ShimmerBox(width: width ?? double.infinity, height: height ?? 100),
      errorWidget: (_, __, ___) => _placeholder(width, height),
    );
  }

  Widget _placeholder(double? w, double? h) {
    return Container(
      width: w,
      height: h,
      color: FD.lightGrey,
      child: const Center(
        child: Icon(Icons.phone_android_outlined, size: 36, color: FD.textMuted),
      ),
    );
  }
}

// ─── Loading Shimmer ──────────────────────────────────────────────────────────

class ShimmerBox extends StatelessWidget {
  final double width;
  final double height;
  final double radius;

  const ShimmerBox({
    super.key,
    required this.width,
    required this.height,
    this.radius = 8,
  });

  @override
  Widget build(BuildContext context) {
    return Shimmer.fromColors(
      baseColor: FD.border,
      highlightColor: FD.bgCard,
      child: Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          color: FD.border,
          borderRadius: BorderRadius.circular(radius),
        ),
      ),
    );
  }
}

// ─── Error / Empty States ─────────────────────────────────────────────────────

class ErrorState extends StatelessWidget {
  final String message;
  final VoidCallback? onRetry;

  const ErrorState({super.key, required this.message, this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, size: 48, color: FD.error),
            const SizedBox(height: 12),
            Text(
              message,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: FD.textSecondary),
              textAlign: TextAlign.center,
            ),
            if (onRetry != null) ...[
              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh, size: 16),
                label: const Text('Try Again'),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(140, 44),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class EmptyState extends StatelessWidget {
  final String message;
  final IconData icon;
  final String? actionLabel;
  final VoidCallback? onAction;

  const EmptyState({
    super.key,
    required this.message,
    this.icon = Icons.inbox_outlined,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 56, color: FD.textMuted),
            const SizedBox(height: 16),
            Text(
              message,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: FD.textSecondary),
              textAlign: TextAlign.center,
            ),
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: onAction,
                style: ElevatedButton.styleFrom(minimumSize: const Size(160, 44)),
                child: Text(actionLabel!),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// ─── Product Card ─────────────────────────────────────────────────────────────

class ProductCard extends StatelessWidget {
  final Map<String, dynamic> product;
  final VoidCallback onTap;

  const ProductCard({super.key, required this.product, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final images = product['images'];
    String? imageUrl;
    if (images is List && images.isNotEmpty) {
      imageUrl = images[0] as String?;
    }

    final price = (product['price'] as num?)?.toInt() ?? 0;
    final originalPrice = (product['original_price'] as num?)?.toInt() ?? 0;
    final discount = (product['discount_percent'] as num?)?.toInt() ?? 0;
    final title = product['title'] as String? ?? '';
    final condition = product['condition'] as String? ?? '';
    final warranty = (product['warranty_months'] as num?)?.toInt() ?? 0;
    final isLaptop = (product['category'] as String? ?? '').trim().toLowerCase() == 'laptop';

    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: FD.background,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: FD.border),
        ),
        // ClipRect prevents any child from painting outside card bounds
        child: ClipRRect(
          borderRadius: BorderRadius.circular(13),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Image — 55% of card height
              Expanded(
                flex: 55,
                child: SizedBox(
                  width: double.infinity,
                  child: imageUrl != null
                      ? FunduImage(url: imageUrl, fit: BoxFit.cover)
                      : _NoImage(isLaptop: isLaptop),
                ),
              ),
              // Text section — 45% of card height, never overflows
              Expanded(
                flex: 45,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(8, 6, 8, 6),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.max,
                    children: [
                      // Condition badge
                      if (condition.isNotEmpty)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                          decoration: BoxDecoration(
                            color: _conditionColor(condition).withOpacity(0.1),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            condition,
                            style: TextStyle(
                              fontSize: 9,
                              fontWeight: FontWeight.w600,
                              color: _conditionColor(condition),
                            ),
                          ),
                        ),
                      if (condition.isNotEmpty) const SizedBox(height: 3),
                      // Title — fills available space, ellipsis if too long
                      Expanded(
                        child: Text(
                          title,
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: FD.textPrimary,
                            height: 1.3,
                          ),
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(height: 4),
                      // Price row — always at bottom
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Flexible(
                            child: Text(
                              K.inr(price),
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: FD.primary,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (discount > 0) ...[
                            const SizedBox(width: 4),
                            Flexible(
                              child: Text(
                                K.inr(originalPrice),
                                style: const TextStyle(
                                  fontSize: 9,
                                  color: FD.textMuted,
                                  decoration: TextDecoration.lineThrough,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ],
                      ),
                      if (discount > 0)
                        Text(
                          '$discount% off',
                          style: const TextStyle(fontSize: 9, color: FD.success, fontWeight: FontWeight.w600),
                        ),
                      if (warranty > 0)
                        Row(
                          children: [
                            const Icon(Icons.verified_user_outlined, size: 9, color: FD.success),
                            const SizedBox(width: 2),
                            Flexible(
                              child: Text(
                                '$warranty Mo. Warranty',
                                style: const TextStyle(fontSize: 9, color: FD.textSecondary),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Color _conditionColor(String c) {
    switch (c.toLowerCase()) {
      case 'superb':
      case 'excellent':
        return FD.success;
      case 'good':
        return FD.orange;
      default:
        return FD.textSecondary;
    }
  }
}

class _NoImage extends StatelessWidget {
  final bool isLaptop;
  const _NoImage({this.isLaptop = false});
  @override
  Widget build(BuildContext context) {
    return Container(
      color: FD.lightGrey,
      child: Center(
        child: Icon(
          isLaptop ? Icons.laptop : Icons.phone_android,
          size: 40,
          color: FD.textMuted,
        ),
      ),
    );
  }
}

// ─── Section Header ───────────────────────────────────────────────────────────

// SectionHeader moved to animated_widgets.dart

// ─── Price Tag ────────────────────────────────────────────────────────────────

class PriceDisplay extends StatelessWidget {
  final int price;
  final int? originalPrice;
  final int? discountPercent;
  final double fontSize;

  const PriceDisplay({
    super.key,
    required this.price,
    this.originalPrice,
    this.discountPercent,
    this.fontSize = 22,
  });

  @override
  Widget build(BuildContext context) {
    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.end,
      spacing: 8,
      children: [
        Text(
          K.inr(price),
          style: TextStyle(
            fontSize: fontSize,
            fontWeight: FontWeight.w800,
            color: FD.primary,
          ),
        ),
        if (originalPrice != null && originalPrice! > price)
          Text(
            K.inr(originalPrice!),
            style: TextStyle(
              fontSize: fontSize * 0.65,
              color: FD.textMuted,
              decoration: TextDecoration.lineThrough,
            ),
          ),
        if (discountPercent != null && discountPercent! > 0)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: FD.lightGrey,
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              '${discountPercent}% off',
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: FD.success,
              ),
            ),
          ),
      ],
    );
  }
}

// ─── Status Badge ─────────────────────────────────────────────────────────────

class StatusBadge extends StatelessWidget {
  final String status;

  const StatusBadge({super.key, required this.status});

  @override
  Widget build(BuildContext context) {
    final color = _statusColor(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        K.statusLabel(status),
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
    );
  }

  Color _statusColor(String s) {
    switch (s) {
      case 'completed':
      case 'delivered':
      case 'repaired':
        return FD.success;
      case 'cancelled':
      case 'rejected':
        return FD.error;
      case 'pending':
        return FD.orange;
      default:
        return FD.textPrimary;
    }
  }
}

// ─── Custom Form Field ────────────────────────────────────────────────────────

class FormLabel extends StatelessWidget {
  final String text;
  final bool required;

  const FormLabel({super.key, required this.text, this.required = false});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: RichText(
        text: TextSpan(
          text: text,
          style: Theme.of(context).textTheme.labelLarge,
          children: required
              ? [const TextSpan(text: ' *', style: TextStyle(color: FD.error))]
              : [],
        ),
      ),
    );
  }
}

// ─── Pincode Field ────────────────────────────────────────────────────────────

class PincodeField extends StatelessWidget {
  final TextEditingController controller;
  final bool isVerifying;
  final bool isVerified;
  final String? verifiedArea;
  final String? errorText;
  final VoidCallback onVerify;

  const PincodeField({
    super.key,
    required this.controller,
    required this.isVerifying,
    required this.isVerified,
    this.verifiedArea,
    this.errorText,
    required this.onVerify,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: TextFormField(
                controller: controller,
                keyboardType: TextInputType.number,
                maxLength: 6,
                decoration: InputDecoration(
                  hintText: '6-digit pincode',
                  counterText: '',
                  prefixIcon: const Icon(Icons.location_on_outlined),
                  errorText: errorText,
                  suffixIcon: isVerified
                      ? const Icon(Icons.check_circle, color: FD.success)
                      : null,
                ),
              ),
            ),
            const SizedBox(width: 10),
            SizedBox(
              height: 50,
              child: ElevatedButton(
                onPressed: isVerifying ? null : onVerify,
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size(80, 50),
                ),
                child: isVerifying
                    ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                    : const Text('Check'),
              ),
            ),
          ],
        ),
        if (isVerified && verifiedArea != null)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Row(
              children: [
                const Icon(Icons.check_circle, size: 14, color: FD.success),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    verifiedArea!,
                    style: const TextStyle(fontSize: 12, color: FD.success, fontWeight: FontWeight.w500),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

// ─── Loading Button ───────────────────────────────────────────────────────────

class LoadingButton extends StatelessWidget {
  final bool isLoading;
  final String label;
  final VoidCallback? onPressed;
  final Color? color;

  const LoadingButton({
    super.key,
    required this.isLoading,
    required this.label,
    this.onPressed,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final bg = color ?? FD.primary;
    return GestureDetector(
      onTap: isLoading ? null : onPressed,
      child: Container(
        height: 52,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          gradient: onPressed == null
              ? null
              : LinearGradient(
                  colors: [bg, Color.lerp(bg, FD.primaryDark, 0.4)!],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
          color: onPressed == null ? FD.border : null,
          boxShadow: onPressed != null
              ? [
                  BoxShadow(
                    color: bg.withOpacity(0.3),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  )
                ]
              : null,
        ),
        child: Center(
          child: isLoading
              ? const SizedBox(
                  height: 20,
                  width: 20,
                  child: CircularProgressIndicator(
                      color: Colors.white, strokeWidth: 2.5),
                )
              : Text(
                  label,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
        ),
      ),
    );
  }
}
