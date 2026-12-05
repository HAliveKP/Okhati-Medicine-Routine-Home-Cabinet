// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Nepali (`ne`).
class AppLocalizationsNe extends AppLocalizations {
  AppLocalizationsNe([String locale = 'ne']) : super(locale);

  @override
  String get appName => 'ओखती';

  @override
  String get tabToday => 'आज';

  @override
  String get tabCabinet => 'औषधि दराज';

  @override
  String get tabFamily => 'परिवार';

  @override
  String get tabMore => 'थप';

  @override
  String get statusGood => 'ठीक';

  @override
  String get statusDue => 'समय भयो';

  @override
  String get statusLowStock => 'कम बाँकी';

  @override
  String get statusExpiring => 'म्याद सकिँदै';

  @override
  String get statusExpired => 'म्याद सकियो';

  @override
  String get actionTaken => 'खाएँ';

  @override
  String get actionSnooze => 'पछि सम्झाउनुहोस्';

  @override
  String get aiDisclaimer =>
      'एआईले गल्ती गर्न सक्छ। यो एपले चिकित्सकीय सल्लाह दिँदैन।';

  @override
  String get historyTitle => 'इतिहास';

  @override
  String get exportPdf => 'पीडिएफ निर्यात गर्नुहोस्';

  @override
  String get selectDateRange => 'मिति दायरा चयन गर्नुहोस्';

  @override
  String get noLogsInRange =>
      'चयन गरिएको मिति दायरामा कुनै खुराक रेकर्ड फेला परेन।';

  @override
  String get pdfTitle => 'खुराक इतिहास प्रतिवेदन';

  @override
  String get profileLabel => 'प्रोफाइल';

  @override
  String get dateRangeLabel => 'मिति दायरा';

  @override
  String get adherenceLabel => 'पालना दर';

  @override
  String get tableDate => 'मिति';

  @override
  String get tableTime => 'समय';

  @override
  String get tableMedicine => 'औषधि';

  @override
  String get tableStatus => 'स्थिति';

  @override
  String get statusTaken => 'खायो';

  @override
  String get statusMissed => 'छुटेको';

  @override
  String get statusSkipped => 'छोडेको';

  @override
  String get pdfFooter => 'रेकर्ड गरिएको डाटा मात्र, चिकित्सकीय सल्लाह होइन';

  @override
  String get selectPhoto => 'फोटो चयन गर्नुहोस्';

  @override
  String get takePhoto => 'तस्बिर खिच्नुहोस्';

  @override
  String get chooseGallery => 'ग्यालरीबाट छान्नुहोस्';

  @override
  String get invalidFile => 'अमान्य फाइल प्रकार वा साइज ५MB भन्दा बढी छ।';

  @override
  String get photoPickerFailed =>
      'क्यामेरा वा ग्यालरी खोल्न सकिएन। अनुमति जाँचेर फेरि प्रयास गर्नुहोस्।';

  @override
  String get photoUploadFailed =>
      'औषधिको फोटो अपलोड गर्न सकिएन। फेरि प्रयास गर्नुहोस्।';

  @override
  String get photoUploadSuccess => 'औषधिको फोटो सुरक्षित गरियो।';

  @override
  String uploadingPhoto(String percent) {
    return 'फोटो अपलोड हुँदैछ: $percent%';
  }

  @override
  String get removePhoto => 'फोटो हटाउनुहोस्';

  @override
  String get photoRemoved => 'औषधिको फोटो हटाइयो।';

  @override
  String get photoRemoveFailed =>
      'औषधिको फोटो हटाउन सकिएन। फेरि प्रयास गर्नुहोस्।';

  @override
  String get doseTakenSuccess => 'खुराक खाइएको रूपमा चिन्ह लगाइयो!';

  @override
  String get doseTakenFailed =>
      'खुराक खाइएको रूपमा चिन्ह लगाउन सकिएन। इन्टरनेट जाँचेर फेरि प्रयास गर्नुहोस्।';

  @override
  String get buttonTaken => 'खायें';
}
