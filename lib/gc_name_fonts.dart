import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:path_provider/path_provider.dart';

import 'gc_backend.dart';
import 'gc_profile.dart';

class GCNameFonts {
  GCNameFonts._();

  static const Map<String, String> presetFamilies = {
    'inter': 'Inter',
    'poppins': 'Poppins',
    'montserrat': 'Montserrat',
    'nunitoSans': 'Nunito Sans',
    'lato': 'Lato',
    'raleway': 'Raleway',
    'bebasNeue': 'Bebas Neue',
    'oswald': 'Oswald',
    'anton': 'Anton',
    'archivoBlack': 'Archivo Black',
    'bungee': 'Bungee',
    'jersey15': 'Jersey 15',
    'metalMania': 'Metal Mania',
    'orbitron': 'Orbitron',
    'audiowide': 'Audiowide',
    'playfairDisplay': 'Playfair Display',
    'lora': 'Lora',
    'merriweather': 'Merriweather',
    'cormorantGaramond': 'Cormorant Garamond',
    'cinzel': 'Cinzel',
    'libreBaskerville': 'Libre Baskerville',
    'caveat': 'Caveat',
    'pacifico': 'Pacifico',
    'dancingScript': 'Dancing Script',
    'sacramento': 'Sacramento',
    'playwriteAuTasGuides': 'Playwrite Australia Tasmania Guides',
    'patrickHand': 'Patrick Hand',
    'fredoka': 'Fredoka',
    'baloo2': 'Baloo 2',
    'comicNeue': 'Comic Neue',
    'lilitaOne': 'Lilita One',
    'quicksand': 'Quicksand',
  };

  static const Map<String, String> labels = {
    'default': 'GC Default',
    ...presetFamilies,
    'custom': 'Your custom font',
  };

  /// Grouped choices keep the selector easy to browse without loading every
  /// font at once. Only the selected family is requested by Google Fonts.
  static const Map<String, List<String>> categories = {
    'Clean & modern': [
      'inter',
      'poppins',
      'montserrat',
      'nunitoSans',
      'lato',
      'raleway',
    ],
    'Bold & display': [
      'bebasNeue',
      'oswald',
      'anton',
      'archivoBlack',
      'bungee',
      'jersey15',
      'metalMania',
    ],
    'Tech & futuristic': [
      'orbitron',
      'audiowide',
    ],
    'Serif & editorial': [
      'playfairDisplay',
      'lora',
      'merriweather',
      'cormorantGaramond',
      'cinzel',
      'libreBaskerville',
    ],
    'Handwritten & script': [
      'caveat',
      'pacifico',
      'dancingScript',
      'sacramento',
      'playwriteAuTasGuides',
      'patrickHand',
    ],
    'Playful & rounded': [
      'fredoka',
      'baloo2',
      'comicNeue',
      'lilitaOne',
      'quicksand',
    ],
  };

  static final Map<String, Future<void>> _loading = {};
  static final Set<String> _loaded = {};

  static String _customFamily(GCProfile profile) {
    final url = profile.nameFontUrl ?? '';
    final safeId = profile.id.replaceAll(RegExp(r'[^a-zA-Z0-9]'), '');
    return 'GCNameFont_${safeId}_${url.hashCode.abs()}';
  }

  static TextStyle styleFor(GCProfile profile, TextStyle? base) {
    final fallback = base ?? const TextStyle();
    if (profile.nameFont == 'custom') {
      if (profile.nameFontUrl == null || profile.nameFontUrl!.isEmpty) {
        return fallback;
      }
      return fallback.copyWith(fontFamily: _customFamily(profile));
    }
    final family = presetFamilies[profile.nameFont];
    if (family == null) return fallback;
    try {
      return GoogleFonts.getFont(family, textStyle: fallback);
    } catch (_) {
      return fallback;
    }
  }

  static Future<void> ensureLoaded(GCProfile profile) {
    final url = profile.nameFontUrl;
    if (profile.nameFont != 'custom' || url == null || url.isEmpty) {
      return Future<void>.value();
    }
    if (_loaded.contains(url)) return Future<void>.value();
    return _loading.putIfAbsent(url, () async {
      try {
        final uri = Uri.tryParse(url);
        final projectHost = Uri.parse(GCBackendConfig.url).host;
        if (uri == null ||
            uri.scheme != 'https' ||
            uri.host != projectHost ||
            !uri.path.contains('/storage/v1/object/public/gc-profile-fonts/')) {
          throw const FormatException('Unsupported custom font URL.');
        }

        final bytes = await _readCachedOrDownload(uri, url);
        if (!_isFontFile(bytes)) {
          throw const FormatException('The selected file is not a supported TTF or OTF font.');
        }

        final loader = FontLoader(_customFamily(profile))
          ..addFont(Future<ByteData>.value(ByteData.sublistView(bytes)));
        await loader.load();
        _loaded.add(url);
      } catch (_) {
        _loading.remove(url);
      }
    });
  }

  static Future<Uint8List> _readCachedOrDownload(Uri uri, String url) async {
    final root = await getApplicationSupportDirectory();
    final directory = Directory('${root.path}/gc_profile_font_cache');
    if (!await directory.exists()) {
      await directory.create(recursive: true);
    }
    final key = base64Url.encode(utf8.encode(url)).replaceAll('=', '');
    final file = File('${directory.path}/$key.font');

    if (await file.exists()) {
      final cached = await file.readAsBytes();
      if (cached.length <= 2 * 1024 * 1024 && _isFontFile(cached)) {
        return cached;
      }
      await file.delete();
    }

    final client = HttpClient()..connectionTimeout = const Duration(seconds: 8);
    try {
      final request = await client.getUrl(uri).timeout(const Duration(seconds: 8));
      request.headers.set(HttpHeaders.userAgentHeader, 'GC-App/1.0');
      final response = await request.close().timeout(const Duration(seconds: 8));
      if (response.statusCode != HttpStatus.ok ||
          response.contentLength > 2 * 1024 * 1024) {
        throw const HttpException('Could not download the custom font.');
      }

      final builder = BytesBuilder(copy: false);
      var total = 0;
      await for (final chunk in response.timeout(const Duration(seconds: 8))) {
        total += chunk.length;
        if (total > 2 * 1024 * 1024) {
          throw const HttpException('The custom font is larger than 2 MB.');
        }
        builder.add(chunk);
      }
      final bytes = builder.takeBytes();
      if (!_isFontFile(bytes)) {
        throw const FormatException('Invalid font file.');
      }
      await file.writeAsBytes(bytes, flush: true);
      return bytes;
    } finally {
      client.close(force: true);
    }
  }

  static bool _isFontFile(Uint8List bytes) {
    if (bytes.length < 12) return false;
    final signature = String.fromCharCodes(bytes.take(4));
    return signature == 'OTTO' ||
        (bytes[0] == 0 && bytes[1] == 1 && bytes[2] == 0 && bytes[3] == 0);
  }
}

class GCProfileNameText extends StatefulWidget {
  final GCProfile profile;
  final String? text;
  final TextStyle? style;
  final int? maxLines;
  final TextOverflow? overflow;
  final TextAlign? textAlign;
  final bool? softWrap;

  const GCProfileNameText({
    super.key,
    required this.profile,
    this.text,
    this.style,
    this.maxLines,
    this.overflow,
    this.textAlign,
    this.softWrap,
  });

  @override
  State<GCProfileNameText> createState() => _GCProfileNameTextState();
}

class _GCProfileNameTextState extends State<GCProfileNameText> {
  late Future<void> _fontLoad;

  @override
  void initState() {
    super.initState();
    _fontLoad = GCNameFonts.ensureLoaded(widget.profile);
  }

  @override
  void didUpdateWidget(covariant GCProfileNameText oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.profile.id != widget.profile.id ||
        oldWidget.profile.nameFont != widget.profile.nameFont ||
        oldWidget.profile.nameFontUrl != widget.profile.nameFontUrl) {
      _fontLoad = GCNameFonts.ensureLoaded(widget.profile);
    }
  }

  @override
  Widget build(BuildContext context) {
    final label = widget.text ?? widget.profile.fullName;
    final custom = widget.profile.nameFont == 'custom' &&
        widget.profile.nameFontUrl != null;
    if (!custom) {
      return Text(
        label,
        style: GCNameFonts.styleFor(widget.profile, widget.style),
        maxLines: widget.maxLines,
        overflow: widget.overflow,
        textAlign: widget.textAlign,
        softWrap: widget.softWrap,
      );
    }
    return FutureBuilder<void>(
      future: _fontLoad,
      builder: (context, _) => Text(
        label,
        style: GCNameFonts.styleFor(widget.profile, widget.style),
        maxLines: widget.maxLines,
        overflow: widget.overflow,
        textAlign: widget.textAlign,
        softWrap: widget.softWrap,
      ),
    );
  }
}
