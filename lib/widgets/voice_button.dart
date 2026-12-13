import 'package:flutter/material.dart';
import 'package:speech_to_text/speech_to_text.dart';

import '../core/strings.dart';

String normalizeArabic(String s) => s
    .toLowerCase()
    .replaceAll(RegExp('[أإآ]'), 'ا')
    .replaceAll('ة', 'ه')
    .replaceAll('ى', 'ي')
    .replaceAll(RegExp('[ً-ْ]'), '');

/// Symptom ids whose Arabic or English name was spoken.
Set<String> matchSpoken(String words, Options options) {
  final said = normalizeArabic(words);
  return {
    for (final e in options.entries)
      if (said.contains(normalizeArabic(e.value.$1)) ||
          said.contains(e.value.$2.toLowerCase()))
        e.key
  };
}

/// Speech is recognized by the phone's own service.
class VoiceButton extends StatefulWidget {
  const VoiceButton({super.key, required this.onWords});
  final ValueChanged<String> onWords;
  @override
  State<VoiceButton> createState() => _VoiceButtonState();
}

class _VoiceButtonState extends State<VoiceButton> {
  final speech = SpeechToText();
  bool listening = false;

  @override
  void dispose() {
    speech.cancel();
    super.dispose();
  }

  Future<void> toggle() async {
    if (listening) {
      await speech.stop();
      return;
    }
    final ar = context.isAr;
    final unavailable = context.t('التعرف على الصوت غير متاح.',
        'Speech recognition is unavailable.');
    final messenger = ScaffoldMessenger.of(context);
    final ok = await speech.initialize(onStatus: (s) {
      if (mounted) setState(() => listening = s == 'listening');
    });
    if (!ok) {
      messenger.showSnackBar(SnackBar(content: Text(unavailable)));
      return;
    }
    await speech.listen(
      localeId: ar ? 'ar_EG' : 'en_US',
      onResult: (r) {
        if (r.finalResult && mounted) widget.onWords(r.recognizedWords);
      },
    );
  }

  @override
  Widget build(BuildContext context) => FilledButton.tonalIcon(
        onPressed: toggle,
        icon: Icon(listening ? Icons.stop : Icons.mic),
        label: Text(context.t('سجلي بصوتك', 'Log by voice')),
      );
}
