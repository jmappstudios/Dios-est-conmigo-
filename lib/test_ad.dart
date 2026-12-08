import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

/// The preview can show Google's sample banner on the completed round only.
class TestAd extends StatefulWidget {
  const TestAd({super.key});

  @override
  State<TestAd> createState() => _TestAdState();
}

class _TestAdState extends State<TestAd> {
  BannerAd? _banner;
  bool _loaded = false;
  static Future<InitializationStatus>? _initialization;

  @override
  void initState() {
    super.initState();
    if (kDebugMode && Platform.isAndroid && const bool.fromEnvironment('ENABLE_TEST_ADS')) {
      _load();
    }
  }

  Future<void> _load() async {
    try {
      await (_initialization ??= MobileAds.instance.initialize());
      if (!mounted) return;
      final banner = BannerAd(
        size: AdSize.banner,
        adUnitId: 'ca-app-pub-3940256099942544/6300978111',
        request: const AdRequest(nonPersonalizedAds: true),
        listener: BannerAdListener(
          onAdLoaded: (_) {
            if (mounted) setState(() => _loaded = true);
          },
          onAdFailedToLoad: (ad, _) {
            if (identical(_banner, ad)) {
              _banner = null;
              ad.dispose();
            }
          },
        ),
      );
      _banner = banner;
      await banner.load();
    } catch (_) {
      _banner?.dispose();
      _banner = null;
    }
  }

  @override
  void dispose() {
    final banner = _banner;
    _banner = null;
    banner?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final banner = _banner;
    if (!_loaded || banner == null) return const SizedBox.shrink();
    return LayoutBuilder(
      builder: (context, constraints) => constraints.maxWidth < banner.size.width
          ? const SizedBox.shrink()
          : Column(children: [
              const Text('Anuncio de prueba'),
              SizedBox(
                width: banner.size.width.toDouble(),
                height: banner.size.height.toDouble(),
                child: AdWidget(ad: banner),
              ),
            ]),
    );
  }
}
