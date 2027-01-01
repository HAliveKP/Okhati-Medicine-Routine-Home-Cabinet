/// Editable values inferred from package text. Empty values need user input.
class MedicinePackageDraft {
  const MedicinePackageDraft({
    this.name = '',
    this.strength = '',
    this.form = '',
    this.quantity = '',
    this.expiry,
  });

  final String name;
  final String strength;
  final String form;
  final String quantity;
  final DateTime? expiry;
}

/// Extracts only clearly labeled values or recognizable strength and form.
class MedicinePackageParser {
  const MedicinePackageParser();

  static const _name =
      r'name|medicine(?:\s+name)?|drug(?:\s+name)?|नाम|औषधिको\s+नाम';
  static const _strength = r'strength|ताकत|शक्ति';
  static const _form = r'form|dosage\s+form|रूप|प्रकार';
  static const _quantity = r'quantity|qty|count|परिमाण|संख्या|मात्रा';
  static const _expiry =
      r'exp(?:iry|ires|iration)?(?:\s+date)?|म्याद(?:\s+सकिने\s+मिति)?|समाप्ति(?:\s+मिति)?';
  static final _strengthPattern = RegExp(
    r'\d+(?:\.\d+)?\s*(?:mcg|µg|mg|ml|g|मि\.?ग्रा\.?|मिलीग्राम)(?![a-z])',
    caseSensitive: false,
    unicode: true,
  );
  static const _forms = <String, String>{
    'tablet': 'Tablet',
    'tablets': 'Tablet',
    'ट्याब्लेट': 'Tablet',
    'चक्की': 'Tablet',
    'capsule': 'Capsule',
    'capsules': 'Capsule',
    'क्याप्सुल': 'Capsule',
    'syrup': 'Syrup',
    'सिरप': 'Syrup',
    'inhaler': 'Inhaler',
    'इनहेलर': 'Inhaler',
  };

  MedicinePackageDraft parse(String text) {
    final lines = _digits(text)
        .split(RegExp(r'[\r\n]+'))
        .map((line) => line.trim())
        .where((line) => line.isNotEmpty)
        .toList();
    String? field(String labels) {
      final pattern = RegExp(
        '^(?:$labels)(?:\\s*[:：=]\\s*|\\s+)(.+)\$',
        caseSensitive: false,
        unicode: true,
      );
      for (final line in lines) {
        final match = pattern.firstMatch(line);
        if (match != null) return match.group(1)!.trim();
      }
      return null;
    }

    final usable = lines.where(
      (line) => !RegExp(
        r'^(?:mfg|mfd|manufactur\w*|batch|lot|निर्माण|उत्पादन)',
        caseSensitive: false,
        unicode: true,
      ).hasMatch(line),
    );
    final strengths = <String, String>{};
    for (final match in _strengthPattern.allMatches(
      field(_strength) ?? usable.join(' '),
    )) {
      final value = match.group(0)!.trim().replaceAll(RegExp(r'\s+'), ' ');
      strengths[value.toLowerCase().replaceAll(' ', '')] = value;
    }
    final strength = strengths.length == 1 ? strengths.values.single : '';
    final formText = (field(_form) ?? usable.join(' ')).toLowerCase();
    final forms = <String>{};
    for (final entry in _forms.entries) {
      if (RegExp(
        '(?:^|\\s)${RegExp.escape(entry.key)}(?:\$|\\s|[.,])',
        unicode: true,
      ).hasMatch(formText)) {
        forms.add(entry.value);
      }
    }
    final form = forms.length == 1 ? forms.single : '';
    final quantity = RegExp(r'^\d+(?:\s|$)')
            .firstMatch(field(_quantity) ?? '')
            ?.group(0)
            ?.trim() ??
        '';
    String name = field(_name) ?? '';
    if (name.isEmpty) {
      for (final line in usable) {
        final match = _strengthPattern.firstMatch(line);
        if (match == null) continue;
        final prefix = line.substring(0, match.start).trim();
        if (RegExp(r'^[\p{L}\p{M}][\p{L}\p{M} -]*$', unicode: true)
                .hasMatch(prefix) &&
            !prefix.contains(':')) {
          name = prefix;
          break;
        }
      }
    }
    return MedicinePackageDraft(
      name: name,
      strength: strength,
      form: form,
      quantity: quantity,
      expiry: _parseExpiry(field(_expiry)),
    );
  }

  DateTime? _parseExpiry(String? value) {
    if (value == null) return null;
    final match = RegExp(r'^(\d{1,4})[/-](\d{1,4})(?:[/-](\d{1,4}))?(?:\s|$)')
        .firstMatch(value);
    if (match == null) return null;
    final a = int.parse(match.group(1)!);
    final b = int.parse(match.group(2)!);
    final c = int.tryParse(match.group(3) ?? '');
    final int year;
    final int month;
    final int? day;
    if (a >= 1900 && a <= 2099) {
      year = a;
      month = b;
      day = c;
    } else if (c != null && c >= 1900 && c <= 2099) {
      year = c;
      month = b;
      day = a;
    } else if (b >= 1900 && b <= 2099 && c == null) {
      year = b;
      month = a;
      day = null;
    } else {
      return null;
    }
    if (month < 1 || month > 12) return null;
    final lastDay = DateTime(year, month + 1, 0).day;
    if (day != null && (day < 1 || day > lastDay)) return null;
    return DateTime(year, month, day ?? lastDay);
  }

  String _digits(String text) => String.fromCharCodes(
        text.runes.map(
          (rune) =>
              rune >= 0x0966 && rune <= 0x096F ? rune - 0x0966 + 48 : rune,
        ),
      );
}
