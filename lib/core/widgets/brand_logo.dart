import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../theme/app_theme.dart';

/// Brand logo URLs — exact same CDN as thefundu.com website
/// Source: cdn.simpleicons.org (SVG icons)
const _brandLogos = <String, _LogoData>{
  'Apple':    _LogoData('https://cdn.simpleicons.org/apple/000000',        Color(0xFF000000)),
  'Samsung':  _LogoData('https://cdn.simpleicons.org/samsung/1428A0',      Color(0xFF1428A0)),
  'OnePlus':  _LogoData('https://cdn.simpleicons.org/oneplus/EB0029',       Color(0xFFEB0029)),
  'Xiaomi':   _LogoData('https://cdn.simpleicons.org/xiaomi/FF6900',        Color(0xFFFF6900)),
  'Redmi':    _LogoData('https://cdn.simpleicons.org/xiaomi/FF6900',        Color(0xFFFF6900)),
  'Vivo':     _LogoData('https://cdn.simpleicons.org/vivo/0056BD',          Color(0xFF0056BD)),
  'Oppo':     _LogoData('https://cdn.simpleicons.org/oppo/008B47',          Color(0xFF008B47)),
  'Realme':   _LogoData('https://cdn.simpleicons.org/realme/FFD700',        Color(0xFFFFD700)),
  'Nothing':  _LogoData('https://cdn.simpleicons.org/nothing/000000',       Color(0xFF000000)),
  'Google':   _LogoData('https://cdn.simpleicons.org/google/4285F4',        Color(0xFF4285F4)),
  'Motorola': _LogoData('https://cdn.simpleicons.org/motorola/000000',      Color(0xFF000000)),
  'Poco':     _LogoData('https://cdn.simpleicons.org/poco/F5C400',          Color(0xFFF5C400)),
  'POCO':     _LogoData('https://cdn.simpleicons.org/poco/F5C400',          Color(0xFFF5C400)),
  'iQOO':     _LogoData('https://cdn.simpleicons.org/iqoo/005AFF',          Color(0xFF005AFF)),
  'Tecno':    _LogoData('https://cdn.simpleicons.org/tecno/0057A8',         Color(0xFF0057A8)),
  'Itel':     _LogoData('https://cdn.simpleicons.org/itel/0071CE',          Color(0xFF0071CE)),
  'Infinix':  _LogoData('https://cdn.simpleicons.org/infinix/000000',       Color(0xFF000000)),
};

class _LogoData {
  final String url;
  final Color color;
  const _LogoData(this.url, this.color);
}

/// BrandLogo — shows SVG brand logo, falls back to colored initial letter
class BrandLogo extends StatelessWidget {
  final String brand;
  final double size;
  final bool showName;
  final bool circular;
  final String? modelCount; // e.g. "35+ Models"

  const BrandLogo({
    super.key,
    required this.brand,
    this.size = 48,
    this.showName = false,
    this.circular = false,
    this.modelCount,
  });

  @override
  Widget build(BuildContext context) {
    if (!showName) return _buildLogoOnly();

    // With name + optional model count — matches website layout
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _buildLogoOnly(),
        const SizedBox(height: 6),
        Text(
          brand,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: FD.heading,
          ),
          textAlign: TextAlign.center,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        if (modelCount != null)
          Text(
            modelCount!,
            style: const TextStyle(
              fontSize: 10,
              color: FD.secondaryText,
            ),
            textAlign: TextAlign.center,
          ),
      ],
    );
  }

  Widget _buildLogoOnly() {
    final data = _brandLogos[brand];
    final fallbackColor = data?.color ?? FD.primary;

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: FD.background,
        shape: circular ? BoxShape.circle : BoxShape.rectangle,
        borderRadius: circular ? null : BorderRadius.circular(size * 0.22),
        border: Border.all(color: FD.border, width: 0.5),
      ),
      child: ClipRRect(
        borderRadius: circular
            ? BorderRadius.circular(size / 2)
            : BorderRadius.circular(size * 0.22),
        child: Padding(
          padding: EdgeInsets.all(size * 0.18),
          child: data != null
              ? _SvgLogo(url: data.url, fallbackColor: fallbackColor, brand: brand, size: size)
              : _Fallback(brand: brand, color: fallbackColor, size: size),
        ),
      ),
    );
  }
}

class _SvgLogo extends StatelessWidget {
  final String url;
  final Color fallbackColor;
  final String brand;
  final double size;

  const _SvgLogo({
    required this.url,
    required this.fallbackColor,
    required this.brand,
    required this.size,
  });

  @override
  Widget build(BuildContext context) {
    return SvgPicture.network(
      url,
      fit: BoxFit.contain,
      placeholderBuilder: (_) => _Fallback(
        brand: brand,
        color: fallbackColor,
        size: size,
      ),
      // Catch broken/invalid SVG responses silently
      headers: const {'Accept': 'image/svg+xml'},
    );
  }
}

class _Fallback extends StatelessWidget {
  final String brand;
  final Color color;
  final double size;

  const _Fallback({required this.brand, required this.color, required this.size});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Text(
        brand.isNotEmpty ? brand[0].toUpperCase() : '?',
        style: TextStyle(
          color: color,
          fontSize: size * 0.4,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}
