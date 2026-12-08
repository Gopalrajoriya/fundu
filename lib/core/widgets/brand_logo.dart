import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../theme/app_theme.dart';

// ─────────────────────────────────────────────────────────────────────────────
// Brand logos — same as the website (catalog `brands[].logo` / BRAND_OFFICIAL_LOGOS).
//
//  * Apple, Samsung, OnePlus, Xiaomi, Vivo, Oppo, Motorola, Google -> cdn.simpleicons.org
//  * Poco  -> the XIAOMI icon (orange), iQOO -> the VIVO icon (blue)   (that is what the website shows)
//  * Realme, Tecno, Itel, Infinix -> the website uses its own files (public/*-logo.svg). Those files
//    are drawn with <text>, which flutter_svg cannot render, so they are drawn natively here.
//  * Nothing -> the website's own SVG (paths only, so flutter_svg renders it) embedded below.
// ─────────────────────────────────────────────────────────────────────────────

const _xiaomiIcon = 'https://cdn.simpleicons.org/xiaomi/ff6900';
const _vivoIcon   = 'https://cdn.simpleicons.org/vivo/0056bd';

const _simpleIcons = <String, String>{
  'apple':    'https://cdn.simpleicons.org/apple/000000',
  'samsung':  'https://cdn.simpleicons.org/samsung/1428a0',
  'oneplus':  'https://cdn.simpleicons.org/oneplus/eb0029',
  'xiaomi':   _xiaomiIcon,
  'redmi':    _xiaomiIcon,
  'mi':       _xiaomiIcon,
  'poco':     'https://cdn.simpleicons.org/poco/F5C400',
  'vivo':     _vivoIcon,
  'iqoo':     _vivoIcon,
  'oppo':     'https://cdn.simpleicons.org/oppo/008b47',
  'motorola': 'https://cdn.simpleicons.org/motorola/000000',
  'moto':     'https://cdn.simpleicons.org/motorola/000000',
  'google':   'https://cdn.simpleicons.org/google/4285f4',
  'pixel':    'https://cdn.simpleicons.org/google/4285f4',
};

class _TextLogo {
  final Color bg;
  final Color fg;
  final String text;
  final bool italic;
  final double letterSpacing;
  const _TextLogo(this.bg, this.fg, this.text, {this.italic = false, this.letterSpacing = 0});
}

// Same colours / text as public/realme-logo.svg, tecno-logo.svg, itel-logo.svg, infinix-logo.svg
const _textLogos = <String, _TextLogo>{
  'realme':  _TextLogo(Color(0xFFFFC915), Color(0xFF000000), 'r'),
  'tecno':   _TextLogo(Color(0xFF0056BD), Color(0xFFFFFFFF), 'TECNO', letterSpacing: 1),
  'itel':    _TextLogo(Color(0xFFE20A17), Color(0xFFFFFFFF), 'itel', italic: true, letterSpacing: 1),
  'infinix': _TextLogo(Color(0xFF000000), Color(0xFF00E676), 'Infinix', letterSpacing: 2),
};

// public/nothing-logo.svg (paths only -> flutter_svg can draw it)
const _nothingSvg = '''
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 160 160" width="160" height="160">
  <rect width="160" height="160" rx="32" fill="#0a0a0a"/>
  <g fill="#ffffff" transform="translate(20, 56)">
    <path d="M4 36V12h6l12 18V12h6v24h-6L10 18v18H4z" fill="#ffffff"/>
    <path d="M34 24c0-7 5-12 12-12s12 5 12 12-5 12-12 12-12-5-12-12zm18 0c0-4-3-7-6-7s-6 3-6 7 3 7 6 7 6-3 6-7z" fill="#ffffff"/>
    <path d="M62 17V12h20v5h-7v19h-6V17h-7z" fill="#ffffff"/>
    <path d="M86 36V12h6v9h10V12h6v24h-6V26H92v10h-6z" fill="#ffffff"/>
    <path d="M112 36V12h6v24h-6z" fill="#ffffff"/>
  </g>
  <circle cx="80" cy="115" r="5" fill="#e11d48"/>
</svg>
''';

/// BrandLogo — brand logo exactly like the website; falls back to a coloured initial letter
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

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _buildLogoOnly(),
        const SizedBox(height: 6),
        Text(
          brand,
          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: FD.heading),
          textAlign: TextAlign.center,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        if (modelCount != null)
          Text(
            modelCount!,
            style: const TextStyle(fontSize: 10, color: FD.secondaryText),
            textAlign: TextAlign.center,
          ),
      ],
    );
  }

  Widget _logo() {
    final key = brand.toLowerCase().trim();

    final text = _textLogos[key];
    if (text != null) return _TextTile(data: text);

    if (key == 'nothing') {
      return SvgPicture.string(_nothingSvg, fit: BoxFit.contain);
    }

    final url = _simpleIcons[key];
    if (url != null) {
      return SvgPicture.network(
        url,
        fit: BoxFit.contain,
        placeholderBuilder: (_) => _Fallback(brand: brand, color: FD.primary, size: size),
        // shown when the icon cannot be downloaded (needs flutter_svg >= 2.0.10)
        errorBuilder: (_, __, ___) => _Fallback(brand: brand, color: FD.primary, size: size),
      );
    }

    return _Fallback(brand: brand, color: FD.primary, size: size);
  }

  Widget _buildLogoOnly() {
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
        borderRadius: circular ? BorderRadius.circular(size / 2) : BorderRadius.circular(size * 0.22),
        child: Padding(
          padding: EdgeInsets.all(size * 0.18),
          child: _logo(),
        ),
      ),
    );
  }
}

/// Coloured rounded tile with the brand word (Realme, Tecno, Itel, Infinix)
class _TextTile extends StatelessWidget {
  final _TextLogo data;
  const _TextTile({required this.data});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(color: data.bg, borderRadius: BorderRadius.circular(8)),
      padding: const EdgeInsets.symmetric(horizontal: 3),
      child: Center(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            data.text,
            style: TextStyle(
              color: data.fg,
              fontSize: 40,
              fontWeight: FontWeight.w900,
              fontStyle: data.italic ? FontStyle.italic : FontStyle.normal,
              letterSpacing: data.letterSpacing,
            ),
          ),
        ),
      ),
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
        style: TextStyle(color: color, fontSize: size * 0.4, fontWeight: FontWeight.w800),
      ),
    );
  }
}
