import 'package:flutter_tts/flutter_tts.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/app_localizations.dart';
import '../../../../core/settings/presentation/display_preferences.dart';
import '../../domain/models/dose.dart';

class ReadAloudButton extends ConsumerStatefulWidget {
  const ReadAloudButton({super.key, required this.doses});
  final List<Dose> doses;

  @override
  ConsumerState<ReadAloudButton> createState() => _ReadAloudButtonState();
}

class _ReadAloudButtonState extends ConsumerState<ReadAloudButton> {
  final FlutterTts _speech = FlutterTts();
  bool _starting = false;
  bool _used = false;

  Future<void> _read() async {
    if (_starting) return;
    setState(() => _starting = true);
    final l = AppLocalizations.of(context);
    try {
      _used = true;
      await _speech.stop();
      final language = l.localeName == 'ne' ? 'ne-NP' : 'en-US';
      if (await _speech.isLanguageAvailable(language) != true) {
        throw StateError('Speech language unavailable');
      }
      await _speech.setLanguage(language);
      final text = widget.doses
          .map(
            (dose) =>
                '${dose.timeLabel}. ${dose.medicineName}. ${dose.strength}. ${dose.doseLabel}.',
          )
          .join(' ');
      await _speech.speak(text);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l.commonErrorBody)),
        );
      }
    } finally {
      if (mounted) setState(() => _starting = false);
    }
  }

  @override
  void dispose() {
    if (_used) {
      _speech.stop().catchError((Object _) => 0);
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!ref.watch(readAloudProvider) || widget.doses.isEmpty) {
      return const SizedBox.shrink();
    }
    return IconButton(
      tooltip: AppLocalizations.of(context).settingsReadAloud,
      onPressed: _starting ? null : _read,
      icon: const Icon(Icons.volume_up_outlined),
    );
  }
}
