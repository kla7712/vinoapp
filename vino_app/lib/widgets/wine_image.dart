import 'dart:convert';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../models/wine.dart';

/// Displays a wine image loaded from [wine.imageUrl] if set,
/// otherwise queries the Wikipedia REST API for a thumbnail using
/// the winery name then the wine name as fallback.
/// Falls back to the wine-type emoji when no image is found.
class WineImage extends StatefulWidget {
  final Wine wine;
  final double? width;
  final double? height;
  final BoxFit fit;
  final double emojiFallbackSize;

  const WineImage({
    super.key,
    required this.wine,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.emojiFallbackSize = 28,
  });

  @override
  State<WineImage> createState() => _WineImageState();
}

class _WineImageState extends State<WineImage> {
  // Shared across all instances: avoids duplicate API calls
  static final Map<String, String?> _cache = {};

  String? _url;

  @override
  void initState() {
    super.initState();
    if (widget.wine.imageUrl != null) {
      _url = widget.wine.imageUrl;
    } else {
      _resolve();
    }
  }

  Future<void> _resolve() async {
    final key = '${widget.wine.winery}|||${widget.wine.name}';
    if (_cache.containsKey(key)) {
      if (mounted) setState(() => _url = _cache[key]);
      return;
    }

    // Try winery first (e.g. "Veuve Clicquot"), then wine name (e.g. "Dom Pérignon")
    for (final query in [widget.wine.winery, widget.wine.name]) {
      final url = await _fetchWikipediaThumbnail(query);
      if (url != null) {
        _cache[key] = url;
        if (mounted) setState(() => _url = url);
        return;
      }
    }

    _cache[key] = null;
  }

  static Future<String?> _fetchWikipediaThumbnail(String title) async {
    try {
      final encoded = Uri.encodeComponent(title);
      final res = await http
          .get(Uri.parse(
              'https://en.wikipedia.org/api/rest_v1/page/summary/$encoded'))
          .timeout(const Duration(seconds: 5));
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body) as Map<String, dynamic>;
        return (data['thumbnail'] as Map<String, dynamic>?)?['source']
            as String?;
      }
    } catch (_) {}
    return null;
  }

  @override
  Widget build(BuildContext context) {
    if (_url != null) {
      return CachedNetworkImage(
        imageUrl: _url!,
        width: widget.width,
        height: widget.height,
        fit: widget.fit,
        placeholder: (_, __) => _emoji(),
        errorWidget: (_, __, ___) => _emoji(),
      );
    }
    return SizedBox(
      width: widget.width,
      height: widget.height,
      child: _emoji(),
    );
  }

  Widget _emoji() => Center(
        child: Text(
          widget.wine.type.emoji,
          style: TextStyle(fontSize: widget.emojiFallbackSize),
        ),
      );
}
