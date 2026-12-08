import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class DeviceMedia {
  static const channel = MethodChannel('com.jmappstudios.dios_contigo/media');

  static Future<void> playAmbience(String? selection) =>
      channel.invokeMethod<void>('ambience', selection);

  static Future<void> setSoundEnabled(bool enabled) async {
    try {
      await channel.invokeMethod<void>('soundEnabled', enabled);
    } on PlatformException {
      // The reading and sharing controls remain available without audio.
    } on MissingPluginException {
      // The native audio adapter is Android-only.
    }
  }

  static Future<void> feedback(bool correct) async {
    try {
      await channel.invokeMethod<void>('feedback', correct);
    } on PlatformException {
      // Answer scoring is independent of playback.
    } on MissingPluginException {
      // The native audio adapter is Android-only.
    }
  }
}

class AmbientControls extends StatefulWidget {
  const AmbientControls({super.key, required this.soundEnabled});

  final bool soundEnabled;

  @override
  State<AmbientControls> createState() => _AmbientControlsState();
}

class _AmbientControlsState extends State<AmbientControls>
    with WidgetsBindingObserver {
  String? playing;
  bool busy = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  Future<void> stop() async {
    try {
      await DeviceMedia.playAmbience(null);
    } on PlatformException {
      // Playback is also stopped when the Android activity leaves the screen.
    } on MissingPluginException {
      // Other platforms have no active native player.
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed && playing != null) {
      setState(() => playing = null);
      stop();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    stop();
    super.dispose();
  }

  Future<void> select(String? selection) async {
    setState(() => busy = true);
    try {
      await DeviceMedia.playAmbience(selection);
      if (mounted) {
        setState(() => playing =
            WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed
            ? selection
            : null);
      }
    } catch (_) {
      if (mounted) {
        setState(() => playing = null);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('El sonido ambiental no está disponible.')),
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Sonido ambiental', style: Theme.of(context).textTheme.titleMedium),
          if (!widget.soundEnabled)
            const Text('Puedes activar el sonido en Ajustes.'),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: [
              ChoiceChip(label: const Text('Celestial'), selected: playing == null,
                onSelected: busy || !widget.soundEnabled ? null : (_) => select(null)),
              ChoiceChip(label: const Text('Silencio'), selected: playing == 'silencio',
                onSelected: busy || !widget.soundEnabled ? null : (_) => select('silencio')),
              ChoiceChip(label: const Text('Lluvia'), selected: playing == 'lluvia',
                onSelected: busy || !widget.soundEnabled ? null : (_) => select('lluvia')),
              ChoiceChip(label: const Text('Olas'), selected: playing == 'olas',
                onSelected: busy || !widget.soundEnabled ? null : (_) => select('olas')),
            ],
          ),
        ],
      ),
    ),
  );
}
