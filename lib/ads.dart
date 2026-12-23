import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'prayers.dart';

const _testAds = kDebugMode && bool.fromEnvironment('ENABLE_TEST_ADS');
const _liveAds = kReleaseMode && bool.fromEnvironment('ENABLE_PRODUCTION_ADS');

class AdsRuntime {
  static final allowed = ValueNotifier(false);
  static final privacyRequired = ValueNotifier(false);
  static final busy = ValueNotifier(false);
  static Future<InitializationStatus>? _initialization;
  static bool _started = false;

  static bool get enabled => !kIsWeb && Platform.isAndroid && (_testAds || _liveAds);
  static String get bannerId => _testAds
      ? 'ca-app-pub-3940256099942544/6300978111'
      : 'ca-app-pub-2945913298554024/2105615974';
  static String get rewardedId => _testAds
      ? 'ca-app-pub-3940256099942544/5224354917'
      : 'ca-app-pub-2945913298554024/9377601338';

  // This is a separate ad format. Never reuse a banner or rewarded unit ID.
  static String get gameInterstitialId => _testAds
      ? 'ca-app-pub-3940256099942544/1033173712'
      : const String.fromEnvironment('GAME_INTERSTITIAL_AD_UNIT');
  static const request = AdRequest(nonPersonalizedAds: true);

  static void start() {
    if (!enabled || _started) return;
    _started = true;
    if (_testAds) {
      unawaited(_updatePermission());
      return;
    }
    try {
      ConsentInformation.instance.requestConsentInfoUpdate(
        ConsentRequestParameters(),
        () {
          ConsentForm.loadAndShowConsentFormIfRequired((error) {
            if (error == null) {
              unawaited(_updatePermission());
            } else {
              unawaited(_refreshPrivacy());
            }
          });
        },
        (_) => unawaited(_refreshPrivacy()),
      );
    } catch (_) {
      allowed.value = false;
    }
  }

  static Future<void> _refreshPrivacy() async {
    if (!_liveAds) return;
    try {
      privacyRequired.value =
          await ConsentInformation.instance.getPrivacyOptionsRequirementStatus() ==
              PrivacyOptionsRequirementStatus.required;
    } catch (_) {
      privacyRequired.value = false;
    }
  }

  static Future<void> _updatePermission() async {
    if (!enabled) return;
    await _refreshPrivacy();
    try {
      if (!_testAds && !await ConsentInformation.instance.canRequestAds()) {
        allowed.value = false;
        return;
      }
      await MobileAds.instance.updateRequestConfiguration(
        RequestConfiguration(maxAdContentRating: MaxAdContentRating.g),
      );
      await (_initialization ??= MobileAds.instance.initialize());
      allowed.value = true;
    } catch (_) {
      allowed.value = false;
    }
  }

  static void openPrivacy(BuildContext context) {
    allowed.value = false;
    try {
      ConsentForm.showPrivacyOptionsForm((error) {
        if (error == null) {
          unawaited(_updatePermission());
        } else if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('No se pudieron abrir las opciones de privacidad.')));
        }
      });
    } catch (_) {
      // Fail closed; the app remains usable without ads.
    }
  }

  static Future<bool> canShow() async {
    if (!allowed.value || !enabled) return false;
    try {
      return _testAds || await ConsentInformation.instance.canRequestAds();
    } catch (_) {
      return false;
    }
  }
}

class AdsPrivacyOptions extends StatelessWidget {
  const AdsPrivacyOptions({super.key});
  @override
  Widget build(BuildContext context) => ValueListenableBuilder<bool>(
    valueListenable: AdsRuntime.privacyRequired,
    builder: (context, required, _) => required
        ? ListTile(
            leading: const Icon(Icons.privacy_tip_outlined),
            title: const Text('Privacidad de los anuncios'),
            onTap: () => AdsRuntime.openPrivacy(context),
          )
        : const SizedBox.shrink(),
  );
}

/// One reserved banner, separated from all navigation and reading controls.
class FixedBanner extends StatelessWidget {
  const FixedBanner({super.key});
  @override
  Widget build(BuildContext context) => ValueListenableBuilder<bool>(
    valueListenable: AdsRuntime.allowed,
    builder: (context, allowed, _) => allowed
        ? LayoutBuilder(builder: (context, constraints) {
            if (constraints.maxWidth < 320 || MediaQuery.sizeOf(context).height < 480) {
              return const SizedBox.shrink();
            }
            return _Banner(key: ValueKey(constraints.maxWidth.floor()));
          })
        : const SizedBox.shrink(),
  );
}

class _Banner extends StatefulWidget {
  const _Banner({super.key});
  @override
  State<_Banner> createState() => _BannerState();
}

class _BannerState extends State<_Banner> {
  BannerAd? _banner;
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(_load());
    });
  }

  Future<void> _load() async {
    try {
      if (!await AdsRuntime.canShow() || !mounted) return;
      final banner = BannerAd(
        size: AdSize.banner,
        adUnitId: AdsRuntime.bannerId,
        request: AdsRuntime.request,
        listener: BannerAdListener(
          onAdLoaded: (ad) {
            if (mounted && identical(ad, _banner) && AdsRuntime.allowed.value) {
              setState(() => _loaded = true);
            }
          },
          onAdFailedToLoad: (ad, _) {
            if (identical(_banner, ad)) {
              if (mounted) setState(() { _banner = null; _loaded = false; });
              ad.dispose();
            }
          },
        ),
      );
      _banner = banner;
      await banner.load();
    } catch (_) {
      final banner = _banner;
      _banner = null;
      _loaded = false;
      banner?.dispose();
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
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 20),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Text(_testAds ? 'Anuncio de prueba' : 'Publicidad',
          style: Theme.of(context).textTheme.labelSmall),
        const SizedBox(height: 4),
        SizedBox(width: banner.size.width.toDouble(), height: banner.size.height.toDouble(),
          child: AdWidget(ad: banner)),
      ]),
    );
  }
}

/// Local, non-monetary credits. Daily cap includes dismissed ads.
class HintCredits {
  static const key = 'adHintCredits';
  static const cap = 3;

  static List<String> _record(SharedPreferences prefs, DateTime date) {
    final day = localPrayerDay(date).toString();
    final row = prefs.getStringList(key) ?? [];
    final balance = row.length >= 3 ? (int.tryParse(row[2]) ?? 0).clamp(0, 999999) : 0;
    if (row.length < 3 || row.first != day) return [day, '0', '$balance'];
    return [day, '${(int.tryParse(row[1]) ?? 0).clamp(0, cap)}', '$balance', ...row.skip(3)];
  }

  static int balance(SharedPreferences prefs, DateTime date) => int.parse(_record(prefs, date)[2]);
  static int shown(SharedPreferences prefs, DateTime date) => int.parse(_record(prefs, date)[1]);
  static bool eligible(SharedPreferences prefs, DateTime date, String source) {
    final row = _record(prefs, date);
    return int.parse(row[1]) < cap && !row.skip(3).contains(source);
  }

  static Future<bool> recordShown(SharedPreferences prefs, DateTime date) {
    final row = _record(prefs, date);
    row[1] = '${(int.parse(row[1]) + 1).clamp(0, cap)}';
    return prefs.setStringList(key, row);
  }

  static Future<bool> grant(SharedPreferences prefs, DateTime date, String source) async {
    final row = _record(prefs, date);
    if (row.skip(3).contains(source)) return false;
    row[2] = '${int.parse(row[2]) + 1}';
    row.add(source);
    return prefs.setStringList(key, row);
  }

  static Future<bool> spend(SharedPreferences prefs, DateTime date) async {
    final row = _record(prefs, date);
    final count = int.parse(row[2]);
    if (count <= 0) return false;
    row[2] = '${count - 1}';
    return prefs.setStringList(key, row);
  }
}

/// A conservative local frequency cap for normal fullscreen game ads.
/// Counts actual displayed impressions, never requests or failed loads.
class GameAdLimit {
  static const key='gameInterstitialLimit';
  static const maxPerDay=3;
  static const minGap=Duration(minutes:3);
  static int count(SharedPreferences prefs,DateTime now){
    final row=prefs.getStringList(key)??[];
    return row.length==3&&row[0]=='${localPrayerDay(now)}'?(int.tryParse(row[1])??0):0;
  }
  static bool eligible(SharedPreferences prefs,DateTime now){
    if(count(prefs,now)>=maxPerDay)return false;
    final row=prefs.getStringList(key)??[];
    final last=row.length==3?int.tryParse(row[2]):null;
    return last==null||now.millisecondsSinceEpoch-last>=minGap.inMilliseconds;
  }
  static Future<bool> record(SharedPreferences prefs,DateTime now)=>
    prefs.setStringList(key,['${localPrayerDay(now)}','${count(prefs,now)+1}','${now.millisecondsSinceEpoch}']);
}

/// Preload while the player is busy. At a completed-round transition, show
/// only an already-loaded ad; a missing or late ad never interrupts gameplay.
class GameBreakAds {
  static InterstitialAd? _ready;
  static DateTime? _loadedAt;
  static bool _loading=false;
  static Future<void> prepare(SharedPreferences prefs) async{
    if(_loading||_ready!=null||AdsRuntime.gameInterstitialId.isEmpty||
        !AdsRuntime.enabled||!GameAdLimit.eligible(prefs,DateTime.now()))return;
    _loading=true;
    try{
      if(!await AdsRuntime.canShow())return;
      final result=Completer<void>();
      await InterstitialAd.load(adUnitId:AdsRuntime.gameInterstitialId,
        request:AdsRuntime.request,adLoadCallback:InterstitialAdLoadCallback(
          onAdLoaded:(ad){
            if(result.isCompleted||!AdsRuntime.allowed.value){ad.dispose();if(!result.isCompleted)result.complete();return;}
            _ready=ad;_loadedAt=DateTime.now();if(_testAds)debugPrint('Dios Contigo game interstitial loaded');result.complete();
          },
          onAdFailedToLoad:(_){if(!result.isCompleted)result.complete();},
        ));
      await result.future.timeout(const Duration(seconds:20),onTimeout:(){if(!result.isCompleted)result.complete();});
    }catch(_){/* offline or no inventory: skip */}
    finally{_loading=false;}
  }
  static Future<bool> showAfterRound(SharedPreferences prefs,BuildContext context,
      bool Function() stillOnResult) async{
    final date=DateTime.now();
    final ad=_ready;
    if(ad==null||_loadedAt==null||AdsRuntime.busy.value||!GameAdLimit.eligible(prefs,date))return false;
    _ready=null;
    if(date.difference(_loadedAt!)>const Duration(minutes:45)){
      ad.dispose();return false;
    }
    AdsRuntime.busy.value=true;
    var displayed=false;
    final done=Completer<void>();
    void end(){if(!done.isCompleted)done.complete();}
    try{
      if(!await AdsRuntime.canShow()||!context.mounted||
          !stillOnResult()||ModalRoute.of(context)?.isCurrent!=true||
          WidgetsBinding.instance.lifecycleState!=AppLifecycleState.resumed)return false;
      ad.fullScreenContentCallback=FullScreenContentCallback<InterstitialAd>(
        onAdShowedFullScreenContent:(_){
          displayed=true;if(_testAds)debugPrint('Dios Contigo game interstitial displayed');
          unawaited(GameAdLimit.record(prefs,date).catchError((Object _)=>false));
        },
        onAdFailedToShowFullScreenContent:(_,__)=>end(),
        onAdDismissedFullScreenContent:(_)=>end(),
      );
      await ad.show();
      await done.future;
    }catch(_){/* no ad must ever block a result */}
    finally{ad.dispose();AdsRuntime.busy.value=false;}
    return displayed;
  }
}

class RewardOffer extends StatefulWidget {
  const RewardOffer({super.key, required this.prefs, required this.source, this.onChanged,this.showUnavailable=false});
  final SharedPreferences prefs;
  final String source;
  final VoidCallback? onChanged;
  final bool showUnavailable;

  @override
  State<RewardOffer> createState() => _RewardOfferState();
}

class _RewardOfferState extends State<RewardOffer> {
  bool loading = false;

  void message(String text) {
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> watch() async {
    final date = DateTime.now();
    final prefs = widget.prefs;
    final source = widget.source;
    if (AdsRuntime.busy.value || !HintCredits.eligible(prefs, date, source)) return;
    AdsRuntime.busy.value = true;
    setState(() => loading = true);
    RewardedAd? loaded;
    var shown = false;
    var granted = false;
    final finished = Completer<void>();
    void end() {
      if (!finished.isCompleted) finished.complete();
    }
    try {
      if (!await AdsRuntime.canShow()) return;
      final result = Completer<RewardedAd?>();
      await RewardedAd.load(adUnitId: AdsRuntime.rewardedId, request: AdsRuntime.request,
        rewardedAdLoadCallback: RewardedAdLoadCallback(
          onAdLoaded: (ad) { if (result.isCompleted) { ad.dispose(); } else { result.complete(ad); } },
          onAdFailedToLoad: (_) { if (!result.isCompleted) result.complete(null); },
        ));
      loaded = await result.future.timeout(const Duration(seconds: 20), onTimeout: () {
        if (!result.isCompleted) result.complete(null);
        return null;
      });
      if (!mounted || loaded == null || !await AdsRuntime.canShow()) {
        if (mounted && loaded == null) message('No hay anuncio disponible. Puedes continuar.');
        return;
      }
      if (!mounted || ModalRoute.of(context)?.isCurrent != true ||
          WidgetsBinding.instance.lifecycleState != AppLifecycleState.resumed ||
          !HintCredits.eligible(prefs, date, source)) return;
      loaded.fullScreenContentCallback = FullScreenContentCallback<RewardedAd>(
        onAdShowedFullScreenContent: (_) {
          shown = true;
          unawaited(HintCredits.recordShown(prefs, date).catchError((Object _) => false));
        },
        onAdFailedToShowFullScreenContent: (_, error) { message('No se pudo mostrar el anuncio.'); end(); },
        onAdDismissedFullScreenContent: (_) => end(),
      );
      final ad = loaded;
      await ad.show(onUserEarnedReward: (_, reward) {
        if (granted) return;
        granted = true;
        unawaited(HintCredits.grant(prefs, date, source).then((saved) {
          if (saved) message('¡Ganaste una pista extra!');
          if (mounted) { setState(() {}); widget.onChanged?.call(); }
        }).catchError((Object _) { message('No se pudo guardar la pista.'); }));
      });
      await finished.future;
    } catch (_) {
      message('El anuncio no está disponible. Puedes continuar.');
    } finally {
      loaded?.dispose();
      AdsRuntime.busy.value = false;
      if (mounted) {
        setState(() => loading = false);
        if (shown) widget.onChanged?.call();
      }
    }
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<bool>(
    valueListenable: AdsRuntime.allowed,
    builder: (context, allowed, _) {
      if (!allowed || !HintCredits.eligible(widget.prefs, DateTime.now(), widget.source)) {
        if(widget.showUnavailable){
          return Padding(padding:const EdgeInsets.symmetric(vertical:8),child:Text(
            !allowed?'Anuncio no disponible en este momento. Puedes continuar.':'La recompensa no está disponible para este resultado. Puedes continuar.',
            style:Theme.of(context).textTheme.bodySmall,textAlign:TextAlign.center));
        }
        return const SizedBox.shrink();
      }
      return ValueListenableBuilder<bool>(valueListenable: AdsRuntime.busy,
        builder: (context, busy, _) => Card(child: Padding(padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            const Text('Recompensa opcional'),
            const Text('Mira un anuncio para recibir 1 pista extra en los juegos. Puedes continuar sin verlo.'),
            const SizedBox(height: 8),
            OutlinedButton.icon(onPressed: busy || loading ? null : watch,
              icon: const Icon(Icons.play_circle_outline), label: Text(loading ? 'Cargando anuncio…' : 'Ver anuncio · 1 pista extra')),
          ]),
        )),
      );
    },
  );
}
