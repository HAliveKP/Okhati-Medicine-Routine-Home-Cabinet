// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Nepali (`ne`).
class AppLocalizationsNe extends AppLocalizations {
  AppLocalizationsNe([String locale = 'ne']) : super(locale);

  @override
  String get familyCreateGroup => 'परिवार समूह बनाउनुहोस्';

  @override
  String get familyGroupName => 'परिवार समूहको नाम';

  @override
  String get familyCreateFailed =>
      'परिवार समूह बनाउन सकिएन। फेरि प्रयास गर्नुहोस्।';

  @override
  String get familyAddProfile => 'प्रोफाइल थप्नुहोस्';

  @override
  String get familyRoleOwner => 'मालिक';

  @override
  String get familyRoleEditor => 'सम्पादक';

  @override
  String get familyRoleViewer => 'दर्शक';

  @override
  String get notificationQuietStart => 'शान्त समय सुरु';

  @override
  String get notificationQuietEnd => 'शान्त समय अन्त्य';

  @override
  String get notificationStyleTitle => 'सूचनाको शैली';

  @override
  String get notificationStyleSound => 'आवाज';

  @override
  String get notificationStyleVibrate => 'कम्पन मात्र';

  @override
  String get notificationStyleSilent => 'मौन';

  @override
  String get notificationMedicineToggles => 'औषधि सम्झना';

  @override
  String get appTitle => 'ओखती';

  @override
  String get todayTitle => 'आज';

  @override
  String get todayGreeting => 'शुभ प्रभात';

  @override
  String get todayCabinetLabel => 'औषधि दराज';

  @override
  String todayCabinetCount(int count) {
    return '$count औषधि';
  }

  @override
  String get todayWeeklyInsight => 'यस हप्ताको अन्तर्दृष्टि · AI';

  @override
  String get todayAdd => 'थप्नुहोस्';

  @override
  String get todayScan => 'स्क्यान';

  @override
  String get todayHistory => 'इतिहास';

  @override
  String get todayMediGuide => 'मिडीगाइड';

  @override
  String get cabinetTitle => 'मेरा औषधिहरू';

  @override
  String get cabinetSearch => 'खोज्नुहोस्';

  @override
  String get cabinetFilterAll => 'सबै';

  @override
  String get cabinetFilterProblems => 'ध्यान दिनुपर्ने';

  @override
  String get reminderHelpTitle => 'रिमाइन्डर सहायता';

  @override
  String get reminderHelpNotifications => 'सूचनाहरू';

  @override
  String get reminderHelpNotificationsBody =>
      'तोकिएको समयमा रिमाइन्डर देखाउन फोनको सेटिङमा ओखतीका सूचनाहरू अनुमति दिनुहोस्।';

  @override
  String get reminderHelpExact => 'ठ्याक्कै अलार्म';

  @override
  String get reminderHelpExactBody =>
      'एन्ड्रोइडमा रिमाइन्डर ठीक समयमा आउन ठ्याक्कै अलार्म अनुमति दिनुहोस्। अनुमति मागिएमा सेटिङमा ओखती छानी अलार्म र रिमाइन्डर अनुमति दिनुहोस्।';

  @override
  String get reminderHelpBattery => 'ब्याट्री अनुकूलन';

  @override
  String get reminderHelpBatteryBody =>
      'केही फोनले पृष्ठभूमिका एप सीमित गर्छन्। सेटिङको ब्याट्री खण्डमा ओखती छानी पृष्ठभूमि गतिविधि अनुमति दिनुहोस् वा उपलब्ध भएमा प्रतिबन्धरहित छान्नुहोस्। फोनअनुसार मेनुका नाम फरक हुन सक्छन्।';

  @override
  String get scheduleSaveFailed =>
      'रिमाइन्डर अद्यावधिक हुन सकेन। फेरि प्रयास गर्न तालिका सुरक्षित गर्नुहोस्।';

  @override
  String get scheduleInvalidTimes =>
      'कम्तीमा एउटा समय थप्नुहोस् र दोहोरिएका समय हटाउनुहोस्।';

  @override
  String get reminderPauseLabel => 'रिमाइन्डर रोक्नुहोस्';

  @override
  String get reminderPausedLabel => 'रिमाइन्डर रोकिएको छ';

  @override
  String reminderResumeDate(String date) {
    return '$date मा फेरि सुरु गर्नुहोस्';
  }

  @override
  String get reminderOpenSettings => 'रिमाइन्डर अनुमति जाँच गर्नुहोस्';

  @override
  String get cabinetFilterLow => 'कम';

  @override
  String get cabinetFilterExpiring => 'समाप्त हुन लागेका';

  @override
  String get cabinetFilterExpired => 'समाप्त भएका';

  @override
  String get cabinetEmptyTitle => 'कुनै औषधि फेला परेन';

  @override
  String get cabinetEmptyBody =>
      'हिज्जे जाँच गर्नुहोस्, वा यो औषधि आफ्नो दराजमा थप्नुहोस्।';

  @override
  String get cabinetAdd => 'औषधि थप्नुहोस्';

  @override
  String get cabinetBack => 'दराजमा फर्कनुहोस्';

  @override
  String get medicineDetailsEdit => 'सम्पादन गर्नुहोस्';

  @override
  String get medicineUpdateSuccess => 'औषधि अद्यावधिक गरियो';

  @override
  String get medicineUpdateFailed =>
      'औषधि अद्यावधिक गर्न सकिएन। फेरि प्रयास गर्नुहोस्।';

  @override
  String get medicineDeleteTitle => 'औषधि हटाउने?';

  @override
  String medicineDeleteMessage(String name) {
    return '$name लाई तपाईंको दराजबाट हटाउने? खुराक इतिहास रहनेछ।';
  }

  @override
  String get medicineDeleteSuccess => 'औषधि हटाइयो। खुराक इतिहास उपलब्ध रहनेछ।';

  @override
  String get medicineDeleteFailed => 'औषधि हटाउन सकिएन। फेरि प्रयास गर्नुहोस्।';

  @override
  String get medicineDetailsDoseOnLabel => 'लेबलमा खुराक';

  @override
  String get medicineDetailsNotDiagnosis => 'रोग निदान होइन';

  @override
  String get medicineDetailsLast7Days => 'गएको ७ दिन';

  @override
  String get medicineDetailsMarkTaken => 'खुराक लिइएको चिन्ह लगाउनुहोस्';

  @override
  String get addMedicineTitle => 'औषधि थप्नुहोस्';

  @override
  String get addMedicineMedicineName => 'औषधिको नाम';

  @override
  String get addMedicineStrength => 'शक्ति';

  @override
  String get addMedicineQuantity => 'मात्रा';

  @override
  String get addMedicineType => 'औषधिको प्रकार';

  @override
  String get addMedicineDoseInstructions => 'खुराक निर्देशन';

  @override
  String get addMedicineAlertAt => 'कम मौज्दात चेतावनी';

  @override
  String get addMedicineNotes => 'टिप्पणी';

  @override
  String get addMedicineAdditionalDetails => 'थप विवरण';

  @override
  String get medicineTypeTablet => 'ट्याब्लेट';

  @override
  String get medicineTypeCapsule => 'क्याप्सुल';

  @override
  String get medicineTypeSyrup => 'झोल औषधि';

  @override
  String get medicineTypeInhaler => 'इनहेलर';

  @override
  String get addMedicineExpiryDate => 'मिति सकिने';

  @override
  String get addMedicineConditionTag => 'अवस्था ट्याग (वैकल्पिक)';

  @override
  String get addMedicineSetReminder => 'याद दिलाउने सेट गर्नुहोस्';

  @override
  String get addMedicineSave => 'औषधि जतन गर्नुहोस्';

  @override
  String get addMedicineScanPackage => 'प्याकेज स्क्यान गर्नुहोस्';

  @override
  String get scanTitle => 'प्याकेज स्क्यान गर्नुहोस्';

  @override
  String get scanConfirm => 'विवरण पुष्टि गर्नुहोस्';

  @override
  String get scanNotWorking =>
      'स्क्यान काम गरिरहेको छैन? म्यानुअली प्रविष्टि गर्न पेनिल क्लिक गर्नुहोस्।';

  @override
  String get scanConfirmAiNotice =>
      'पाठ यही उपकरणमा पढिएको हो। हरेक विवरण जाँच गर्नुहोस्। पुष्टि नगरेसम्म केही सुरक्षित हुँदैन।';

  @override
  String get scanConfirmAiMistakes => 'एआईले गल्ती गर्न सक्छ।';

  @override
  String get scheduleEditorTitle => 'रिमाइन्डर';

  @override
  String get scheduleEditorTimes => 'समय';

  @override
  String get scheduleEditorAddTime => 'समय थप्नुहोस्';

  @override
  String get scheduleEditorDays => 'दिन';

  @override
  String get scheduleCourseDates => 'औषधि कोर्स मिति';

  @override
  String get scheduleCourseStart => 'सुरु मिति';

  @override
  String get scheduleCourseEnd => 'अन्तिम मिति';

  @override
  String get scheduleNoEndDate => 'अन्तिम मिति छैन';

  @override
  String get scheduleClearEndDate => 'अन्तिम मिति हटाउनुहोस्';

  @override
  String get scheduleCourseInactive => 'औषधि कोर्स समाप्त भयो';

  @override
  String scheduleStartsOn(String date) {
    return 'सुरु $date';
  }

  @override
  String scheduleEndsOn(String date) {
    return 'समाप्त $date';
  }

  @override
  String get scheduleEditorDoseAmount => 'खुराक मात्रा';

  @override
  String get scheduleEditorAlertStyle => 'सूचना शैली';

  @override
  String get scheduleEditorNeverSuggests =>
      'लेबल वा प्रिस्क्रिप्शनमा छापिएको मात्रा प्रयोग गर्नुहोस्। ओखतीले कुनै पनि खुराक सुझाव दिनँदैन।';

  @override
  String get conditionTagsTitle => 'अवस्था ट्याग';

  @override
  String get conditionTagsSubtitle =>
      'तपाईंले किन यो औषधि लिनुहुन्छ, लेबल गर्नुहोस्। यो मात्र एउटा ट्याग हो, रोग निदान होइन।';

  @override
  String get conditionTagsSearch => 'खोज्नुहोस् वा सिर्जना गर्नुहोस्';

  @override
  String get conditionTagsNewTag => 'नयाँ ट्याग सिर्जना गर्नुहोस्';

  @override
  String get addMedicineScanSubtitle => 'फोटोबाट नाम र म्याद भर्नुहोस्';

  @override
  String get conditionTagCold => 'रुघाखोकी';

  @override
  String get conditionTagAllergy => 'एलर्जी';

  @override
  String get conditionTagPain => 'दुखाइ';

  @override
  String get conditionTagVitamin => 'भिटामिन';

  @override
  String get conditionTagBloodPressure => 'रक्तचाप';

  @override
  String get scanCapture => 'प्याकेटको तस्बिर लिनुहोस्';

  @override
  String get scanFlash => 'फ्ल्यास बदल्नुहोस्';

  @override
  String get scanManualEntry => 'म्यानुअल रूपमा भर्नुहोस्';

  @override
  String get scanConfirmSave => 'पुष्टि गरेर सुरक्षित गर्नुहोस्';

  @override
  String get scanConfirmEditManual => 'म्यानुअल रूपमा सम्पादन गर्नुहोस्';

  @override
  String get scanConfirmRequired => 'आवश्यक छ';

  @override
  String get scanConfirmLowConfidence => 'विश्वास कम छ — यो जाँच गर्नुहोस्';

  @override
  String get scheduleAlarm => 'अलार्म';

  @override
  String get scheduleNotification => 'सूचना';

  @override
  String scheduleDoseUnit(Object count) {
    return '$count क्याप्सुल';
  }

  @override
  String get scheduleWeekdayMonday => 'सो';

  @override
  String get scheduleWeekdayTuesday => 'मं';

  @override
  String get scheduleWeekdayWednesday => 'बु';

  @override
  String get scheduleWeekdayThursday => 'बि';

  @override
  String get scheduleWeekdayFriday => 'शु';

  @override
  String get scheduleWeekdaySaturday => 'श';

  @override
  String get scheduleWeekdaySunday => 'आ';

  @override
  String get historyTitle => 'इतिहास';

  @override
  String get historyTakenThisWeek => 'यस हप्ता लिइएको';

  @override
  String get historyAdherence => 'पालना';

  @override
  String get weeklyInsightTitle => 'साप्ताहिक सारांश';

  @override
  String get weeklyInsightAiSummary => 'ओखती सारांश · AI';

  @override
  String get weeklyInsightDisclaimer =>
      'तपाईंको लगआईतेजानकारीमा आधारित। चिकित्सा सल्लाह होइन। एआईले गल्ती गर्न सक्छ।';

  @override
  String get familyTitle => 'परिवार';

  @override
  String get familyInvite => 'निमन्त्रणा';

  @override
  String get familyManageMembers => 'सदस्यहरू व्यवस्थापन गर्नुहोस्';

  @override
  String get familyJoin => 'कोड छ?';

  @override
  String get familyJoinFamily => 'परिवारमा सामेल हुनुहोस्';

  @override
  String get familyMemberView => 'सदस्य विवरण';

  @override
  String get familyFamilyAlerts => 'सूचनाहरू';

  @override
  String get inviteTitle => 'कसैलाई निमन्त्रणा गर्नुहोस्';

  @override
  String get inviteViewer => 'हेर्ने';

  @override
  String get inviteEditor => 'सम्पादक';

  @override
  String get inviteViewerDesc =>
      'हेर्नेले खुराक र स्टक हेर्न सक्छन् तर केही परिवर्तन गर्न सक्दैनन्।';

  @override
  String get inviteExpires => '24 घण्टामा सकिन्छ · एक पटक मात्र काम गर्छ';

  @override
  String get joinTitle => 'परिवारमा सामेल हुनुहोस्';

  @override
  String get joinSubtitle =>
      'तपाईंले पाएको कोड प्रविष्ट गर्नुहोस्, वा तपाईंलाई निमन्त्रणा गर्ने व्यक्तिले दिएको क्यूआर स्क्यान गर्नुहोस्।';

  @override
  String get joinNotice =>
      'तपाईं मालिकद्वारा छानिएको भूमिकामा सामेल हुनुहुन्छ। उनीहरुले कुनै पनि समयमा त्यसलाई परिवर्तन वा हटाउन सक्छन्।';

  @override
  String get memberTitle => 'आमाहरू';

  @override
  String get memberViewing =>
      'तपाईं आमाको औषधिहरू हेर्दै हुनुहुन्छ। हेर्नेले सम्पादन गर्न सक्दैनन्।';

  @override
  String memberLowStock(String name) {
    return '$name कम छ';
  }

  @override
  String memberRefillSoon(int count) {
    return 'मात्र $count बाँकी छन्। चाँडो रिफिल गर्नुहोस्।';
  }

  @override
  String get manageMembersTitle => 'सदस्यहरू व्यवस्थापन गर्नुहोस्';

  @override
  String get manageMembersMembers => 'सदस्यहरू';

  @override
  String get manageMembersPrivacy => 'गोपनीयता';

  @override
  String get moreTitle => 'अधिक';

  @override
  String get moreHistory => 'इतिहास';

  @override
  String get moreHistoryDescription => 'लिएका र छुटेका मात्रा';

  @override
  String get moreMediGuideDescription => 'एप चलाउन सहयोग';

  @override
  String get moreNotificationDescription => 'स्मरण र शान्त समय';

  @override
  String get moreSettingsDescription => 'भाषा, अक्षरको आकार, प्रदर्शन';

  @override
  String get morePrivacyDescription => 'भण्डारण र AI मा पठाइने जानकारी';

  @override
  String get moreMediGuide => 'मिडीगाइड';

  @override
  String get moreNotificationSettings => 'सूचना सेटिङ';

  @override
  String get moreSettings => 'सेटिङहरू';

  @override
  String get morePrivacyAndData => 'गोपनीयता र तथ्याङ्क';

  @override
  String get moreLanguage => 'भाषा';

  @override
  String get moreEnglish => 'English';

  @override
  String get moreNepali => 'नेपाली';

  @override
  String get moreVersion => 'ओखती संस्करण १.० · चिकित्सा सल्लाहको विकल्प होइन';

  @override
  String get settingsTitle => 'सेटिङहरू';

  @override
  String get settingsLanguage => 'भाषा';

  @override
  String get settingsTextSize => 'दृश्यीकरण';

  @override
  String get settingsTextSizeLabel => 'पाठको आकार';

  @override
  String get settingsHighContrast => 'उच्च contraste';

  @override
  String get settingsHighContrastDesc => 'बलियो रङ र सीमाहरू';

  @override
  String get settingsReadAloud => 'आज पढ्नुहोस्';

  @override
  String get settingsReadAloudDesc => 'आजको स्क्रिनमा पाठ-से-भाषण';

  @override
  String get settingsAccount => 'खाता';

  @override
  String get settingsLogOut => 'लग आउट';

  @override
  String get settingsSignedIn => 'लगइन गर्नुभयो';

  @override
  String get settingsLogOutConfirmTitle => 'लग आउट गर्ने?';

  @override
  String get settingsLogOutConfirmBody =>
      'फेरि साइन इन नगरेसम्म यो फोनमा औषधि सम्झना रोकिनेछ।';

  @override
  String get settingsDeleteAccount => 'खाता हटाउनुहोस्';

  @override
  String get notificationSettingsTitle => 'सूचनाहरू';

  @override
  String get notificationSettingsQuietHours => 'शान्त घण्टाहरू';

  @override
  String get notificationSettingsQuietHoursLabel => 'शान्त घण्टाहरू';

  @override
  String get notificationSettingsQuietHoursDesc =>
      'राति १०:०० – बिहान ७:०० · गैर-जरुरी अलर्टको आवाज नहुनु';

  @override
  String get notificationSettingsLowStockAlerts => 'कम स्टक अलर्ट';

  @override
  String get notificationSettingsExpiryWarnings => 'मिति सकिने चेतावनी';

  @override
  String get privacyAndDataTitle => 'गोपनीयता र तथ्याङ्क';

  @override
  String get privacyAndDataStored => 'तपाईंको खातामा जतन गरिएको';

  @override
  String get privacyAndDataSentToAI =>
      'एआईमा पठाइएको (तपाईं प्रयोग गर्दा मात्र)';

  @override
  String get privacyAndDataNeverSent => 'कभै पठाइँदैन';

  @override
  String get deleteAccountTitle => 'खाता हटाउनुहोस्';

  @override
  String get deleteAccountConfirm => 'आफ्नो खाता हटाउन चाहनुहुन्छ?';

  @override
  String get deleteAccountDesc =>
      'यसले तपाईंका औषधिहरू, खुराक इतिहास र तस्बिरहरू ओखतीबाट हटाउँछ। यदि तपाईं परिवारका मालिक हुनुहुन्छ भन्दा, पहिले मालिकत्व हस्तान्तरण गर्नुहोस्।';

  @override
  String get deleteAccountCheckbox => 'म बुझ्छु, यो प्रयोग गर्न सकिँदैन।';

  @override
  String get deleteAccountPermanentTitle => 'यो कार्य स्थायी हो';

  @override
  String get deleteAccountPermanentMessage =>
      'खाता हटाउँदा तपाईंको औषधि दराज, खुराक इतिहास र औषधिका तस्बिरहरू ओखतीबाट स्थायी रूपमा हट्छन्। यो पूर्ववत गर्न सकिँदैन।';

  @override
  String get deleteAccountConfirmAgainTitle => 'के तपाईं पक्का हुनुहुन्छ?';

  @override
  String get deleteAccountConfirmAgainMessage =>
      'तपाईंका औषधि रेकर्ड र तस्बिरहरू हटाइनेछन् र तपाईं साइन आउट हुनुहुनेछ।';

  @override
  String get deleteAccountFinalAction => 'स्थायी रूपमा हटाउनुहोस्';

  @override
  String get deleteAccountProceed => 'जारी राख्नुहोस्';

  @override
  String get deleteAccountWorking => 'खाता हटाउँदै…';

  @override
  String get deleteAccountSuccess =>
      'तपाईंको खाता र व्यक्तिगत तथ्याङ्क हटाइयो।';

  @override
  String get deleteAccountFailure => 'खाता हटाउन सकिएन। फेरि प्रयास गर्नुहोस्।';

  @override
  String get deleteAccountNeedsRecentLogin =>
      'तपाईंको सत्र पुरानो छ। फेरि साइन इन गरेर खाता हटाउने प्रयास गर्नुहोस्।';

  @override
  String get deleteAccountTransferOwnership =>
      'खाता हटाउनु अघि परिवारको स्वामित्व हस्तान्तरण गर्नुहोस्।';

  @override
  String get deleteAccountSignInRequired =>
      'खाता हटाउन फेरि साइन इन गर्नुहोस्।';

  @override
  String get deleteAccountPasswordPrompt => 'आफ्नो पासवर्ड पुष्टि गर्नुहोस्';

  @override
  String get deleteAccountPassword => 'हालको पासवर्ड';

  @override
  String get deleteAccountPasswordRequired =>
      'जारी राख्न पासवर्ड प्रविष्ट गर्नुहोस्।';

  @override
  String lockScreenTitle(String name) {
    return '$name को समय भयो';
  }

  @override
  String lockScreenDetails(String strength, String time) {
    return '$strength · $time';
  }

  @override
  String get alarmTitle => 'औषधि लिने समय';

  @override
  String get alarmTime => '१३:००';

  @override
  String get snoozeTitle => 'फेरि कतिपछि सम्झाउने?';

  @override
  String get permissionsTitle => 'ओखतीलाई के आवश्यक छ अनुमति दिनुहोस्';

  @override
  String get signInTitle => 'फेरि स्वागत छ';

  @override
  String get signUpTitle => 'खाता बनाउनुहोस्';

  @override
  String get onboarding1Title => 'औषधि लिन नबिर्सनुहोस्';

  @override
  String get onboarding2Title => 'परिवारको हेरचाह गर्नुहोस्';

  @override
  String get languageTitle => 'भाषा छान्नुहोस्';

  @override
  String get permissionsSubtitle =>
      'हामीले तपाईंको दिनचर्याका लागि आवश्यक छ त्यो मात्र सोध्छौँ। तपाईं पछि परिवर्तन गर्न सक्नुहुन्छ।';

  @override
  String get splashTagline =>
      'तपाईंको औषधि दिनचर्या र घरको औषधि दराज, एउटै ठाउँमा।';

  @override
  String get splashBrandNepali => 'ओखती';

  @override
  String get languageNepaliTitle => 'नेपाली';

  @override
  String get languageNepaliPrompt => 'भाषा छान्नुहोस्';

  @override
  String get languageNepaliName => 'नेपाली';

  @override
  String get languageEnglishSubtitle => 'एपलाई अङ्ग्रेजीमा प्रयोग गर्नुहोस्';

  @override
  String get languageNepaliSubtitle => 'एपलाई नेपालीमा प्रयोग गर्नुहोस्';

  @override
  String get languageChangeNote =>
      'तपाईं सेटिङमा जुनसुकै बेला भाषा परिवर्तन गर्न सक्नुहुन्छ।';

  @override
  String get onboarding1Body =>
      'औषधि एकपटक स्क्यान वा टाइप गर्नुहोस्। ओखतीले सही समयमा सम्झाउँछ।';

  @override
  String get onboarding2Body =>
      'आमाबुबाको औषधि हेर्नुहोस् र खुराक छुट्दा जानकारी पाउनुहोस्।';

  @override
  String get onboardingGetStarted => 'सुरु गर्नुहोस्';

  @override
  String get permissionsNotifications => 'सूचनाहरू';

  @override
  String get permissionsNotificationsBody => 'मात्रा लिने समय हुँदा सम्झाउन।';

  @override
  String get permissionsAlarms => 'पुनः सुरु भएपछि पनि रिमाइन्डर';

  @override
  String get permissionsAlarmsBody =>
      'फोन पुनः सुरु भएपछि पनि औषधिका रिमाइन्डर फर्काउन।';

  @override
  String get permissionsNotificationsDenied =>
      'सूचना बन्द छन्। फोनको सेटिङबाट अनुमति दिन सक्नुहुन्छ।';

  @override
  String get permissionsCamera => 'क्यामेरा';

  @override
  String get permissionsCameraBody => 'औषधिको प्याकेट स्क्यान गर्दा मात्र।';

  @override
  String get permissionsAllowContinue => 'अनुमति दिएर जारी राख्नुहोस्';

  @override
  String get permissionsNotNow => 'अहिले होइन';

  @override
  String get authSignInSubtitle => 'आजका औषधि हेर्न साइन इन गर्नुहोस्।';

  @override
  String get authSignUpSubtitle =>
      'एक मिनेटभन्दा कम लाग्छ। एपलाई चाहिने जानकारी मात्र राखिन्छ।';

  @override
  String get authEmail => 'इमेल';

  @override
  String get authEmailHint => 'name@example.com';

  @override
  String get authPassword => 'पासवर्ड';

  @override
  String get authPasswordHint => 'कम्तीमा ८ अक्षर';

  @override
  String get authShowPassword => 'पासवर्ड देखाउनुहोस्';

  @override
  String get authHidePassword => 'पासवर्ड लुकाउनुहोस्';

  @override
  String get authFullName => 'पूरा नाम';

  @override
  String get authNameHint => 'तपाईंको नाम';

  @override
  String get authSignIn => 'साइन इन';

  @override
  String get authSignOut => 'साइन आउट';

  @override
  String get authContinueGoogle => 'Google बाट जारी राख्नुहोस्';

  @override
  String get authOr => 'वा';

  @override
  String get authNewToOkhati => 'ओखतीमा नयाँ हुनुहुन्छ?';

  @override
  String get authCreateAccount => 'खाता बनाउनुहोस्';

  @override
  String get authAlreadyHaveAccount => 'पहिल्यै खाता छ?';

  @override
  String get authPrivacyConsent =>
      'ओखतीले राख्ने र एआई सुविधामा पठाउने तथ्याङ्क मैले बुझेँ।';

  @override
  String get authDemoNotice =>
      'डेमो मोड: खाता कार्यहरू कुनै सेवासँग जोडिएका छैनन्।';

  @override
  String get authInvalidForm =>
      'सही इमेल र कम्तीमा ८ अक्षरको पासवर्ड लेख्नुहोस्।';

  @override
  String get authInvalidEmail => 'मान्य इमेल ठेगाना लेख्नुहोस्।';

  @override
  String get authInvalidCredentials => 'यो इमेल वा पासवर्ड मिलेन।';

  @override
  String get authEmailInUse => 'यो इमेलमा पहिले नै खाता छ।';

  @override
  String get authWeakPassword => 'कम्तीमा ८ अक्षरको बलियो पासवर्ड छान्नुहोस्।';

  @override
  String get authNetworkError => 'इन्टरनेट जाँचेर फेरि प्रयास गर्नुहोस्।';

  @override
  String get authTooManyRequests =>
      'धेरै पटक प्रयास भयो। केही बेरपछि फेरि प्रयास गर्नुहोस्।';

  @override
  String get authProviderConflict => 'यो इमेल अर्को साइन-इन विधिमा दर्ता छ।';

  @override
  String get authGoogleError =>
      'Google बाट साइन इन हुन सकेन। फेरि प्रयास गर्नुहोस्।';

  @override
  String get authGenericError => 'साइन इन पूरा भएन। फेरि प्रयास गर्नुहोस्।';

  @override
  String get statusGood => 'राम्रो';

  @override
  String get statusDue => 'बाँकी';

  @override
  String get statusLowStock => 'कम स्टक';

  @override
  String get statusExpiring => 'सकिन लागेको';

  @override
  String get statusExpired => 'सकिएको';

  @override
  String get statusTaken => 'लिइयो';

  @override
  String get statusMissed => 'छुट्यो';

  @override
  String get statusCompleted => 'सम्पन्न';

  @override
  String get commonTryAgain => 'फेरि प्रयास गर्नुहोस्';

  @override
  String get commonCancel => 'रद्द गर्नुहोस्';

  @override
  String get commonSave => 'जतन गर्नुहोस्';

  @override
  String get commonDelete => 'हटाउनुहोस्';

  @override
  String get commonDone => 'भयो';

  @override
  String get commonBack => 'पछाडि';

  @override
  String get commonNext => 'अर्को';

  @override
  String get commonSkip => 'छोड्नुहोस्';

  @override
  String get doseActionTaken => 'लिइयो';

  @override
  String get commonSearch => 'खोज्नुहोस्';

  @override
  String get commonClose => 'बन्द गर्नुहोस्';

  @override
  String get commonAdd => 'थप्नुहोस्';

  @override
  String get commonEdit => 'सम्पादन गर्नुहोस्';

  @override
  String get commonRetry => 'पुनः प्रयास';

  @override
  String get commonLoading => 'लोड हुँदैछ…';

  @override
  String get commonEmpty => 'यहाँ अझै केही छैन';

  @override
  String get commonErrorTitle => 'केही गडबड भयो';

  @override
  String get commonErrorBody => 'कृपया फेरि प्रयास गर्नुहोस्।';

  @override
  String medicineCardMeta(int count, String date) {
    return '$count बाँकी · म्याद $date';
  }

  @override
  String medicineCardSubtitle(String strength, String condition) {
    return '$strength · $condition';
  }

  @override
  String medicineCardSubtitleNoCondition(String strength) {
    return '$strength';
  }

  @override
  String medicineCardAccessibility(String name, String details, String status) {
    return 'औषधि $name, विवरण $details, अवस्था $status';
  }

  @override
  String get navToday => 'आज';

  @override
  String get navCabinet => 'दराज';

  @override
  String get navFamily => 'परिवार';

  @override
  String get navMore => 'अधिक';

  @override
  String get todayEmptyTitle => 'आज केही तय भएको छैन';

  @override
  String get todayEmptyBody =>
      'यहाँ देख्न औषधि थप्नुहोस् र रिमाइन्डर सेट गर्नुहोस्।';

  @override
  String get todayNotifications => 'सूचनाहरू';

  @override
  String get todayLabel => 'आज';

  @override
  String get todayInsightBody =>
      'तपाईंले यस हप्ता ९०% खुराक लिनुभयो। साँझको खुराक दुई पटक छुट्यो।';

  @override
  String get doseTaken => 'लिइयो';

  @override
  String get doseUpcoming => 'आउँदै';

  @override
  String get doseSnooze => 'पछि';

  @override
  String get profileMe => 'म';

  @override
  String get languageSwitchLabel => 'EN';

  @override
  String doseDetail(String strength, String doseLabel) {
    return '$strength · $doseLabel';
  }

  @override
  String get languageToggleTooltip => 'भाषा परिवर्तन गर्नुहोस्';

  @override
  String get medicineDetailsLeft => 'बाँकी';

  @override
  String get medicineDetailsExpires => 'म्याद सकिने';

  @override
  String get medicineDetailsAlertAt => 'सूचना सीमा';

  @override
  String get medicineDetailsConditionTag => 'अवस्था ट्याग';

  @override
  String get medicineDetailsReminders => 'रिमाइन्डरहरू';

  @override
  String medicineDetailsTakenMissed(int taken, int missed) {
    return '$taken लिइयो · $missed छुट्यो';
  }

  @override
  String medicineDetailsFormTag(String form, String tag) {
    return '$form · ट्याग: $tag';
  }

  @override
  String medicineDetailsFormOnly(String form) {
    return '$form';
  }

  @override
  String get medicineDetailsDaily => 'दैनिक';

  @override
  String get medicineDetailsNotSet => 'सेट गरिएको छैन';

  @override
  String get medicineDetailsTakenSnack => 'खुराक लिइएको रेकर्ड भयो';

  @override
  String get medicineDetailsNoDoses => 'खुराक बाँकी छैन';

  @override
  String get medicineDetailsDoseDisclaimer =>
      'तपाईंको प्याकेजबाट प्रतिलिपि गरिएको। ओखतीले कहिल्यै खुराक सुझाव दिँदैन।';

  @override
  String get historyTakenCount => '१९ पटक लिइयो';

  @override
  String get historyMissedCount => '१ छुट्यो';

  @override
  String get historySkippedCount => '१ छोडियो';

  @override
  String get historyFilter7Days => '७ दिन';

  @override
  String get historyFilter30Days => '३० दिन';

  @override
  String get historyFilterAll => 'सबै';

  @override
  String get historyFilterMissed => 'छुटेका';

  @override
  String get historyToday => 'आज';

  @override
  String get historyYesterday => 'हिजो';

  @override
  String get historyDownload => 'इतिहास डाउनलोड गर्नुहोस्';

  @override
  String get historyExportDemo => 'डेमो विवरण निर्यात गर्न मिल्दैन।';

  @override
  String get historyTime8 => '०८:००';

  @override
  String get historyTime13 => '१३:००';

  @override
  String get historyTime20 => '२०:००';

  @override
  String get historyMedicineCetirizine => 'सेटिरिजिन';

  @override
  String get historyMedicineAmoxicillin => 'अमोक्सिसिलिन';

  @override
  String get historyMedicineVitamin => 'भिटामिन डी३';

  @override
  String get historyStrength10mg => '१० मि.ग्रा.';

  @override
  String get historyStrength500mg => '५०० मि.ग्रा.';

  @override
  String get historyStrength1000iu => '१००० आइयु';

  @override
  String get historyStatusTaken => 'लिइयो';

  @override
  String get historyStatusDue => 'बाँकी';

  @override
  String get historyStatusMissed => 'छुट्यो';

  @override
  String get historyStatusSkipped => 'छोडियो';

  @override
  String get weeklyTitle => 'साप्ताहिक सारांश';

  @override
  String get weeklyDateRange => 'सोम १२ – आइत १८ अक्टोबर';

  @override
  String get weeklyTaken => 'लिइयो';

  @override
  String get weeklyMissed => 'छुट्यो';

  @override
  String get weeklyLowStock => 'कम स्टक';

  @override
  String get weeklyDosesPerDay => 'दिनमा लिइएका खुराक';

  @override
  String get weeklyInsightBody =>
      'तपाईंले यस हप्ता ९०% खुराक लिनुभयो। साँझका खुराक दुई पटक छुटे। अमोक्सिसिलिन ६ वटा मात्र बाँकी छ।';

  @override
  String get weeklyDisclaimer =>
      'तपाईंको अभिलेखमा आधारित। चिकित्सा सल्लाह होइन। AI ले गल्ती गर्न सक्छ।';

  @override
  String get weeklySuggestionTitle => 'सुझाव';

  @override
  String get weeklySuggestionBody =>
      'तपाईंले प्रायः २०:०० को खुराक २१:१५ मा लेख्नुहुन्छ। रिमाइन्डर सार्ने?';

  @override
  String get weeklyMoveReminder => '२१:१५ मा सार्नुहोस्';

  @override
  String get weeklyNotNow => 'अहिले होइन';

  @override
  String get weeklyMon => 'सो';

  @override
  String get weeklyTue => 'मं';

  @override
  String get weeklyWed => 'बु';

  @override
  String get weeklyThu => 'बि';

  @override
  String get weeklyFri => 'शु';

  @override
  String get weeklySat => 'श';

  @override
  String get weeklySun => 'आ';

  @override
  String get familyName => 'शर्मा परिवार';

  @override
  String get familyOwnerSummary => '३ सदस्य · तपाईं मालिक हुनुहुन्छ';

  @override
  String get familyProfiles => 'प्रोफाइलहरू';

  @override
  String get familySelf => 'म (सीता)';

  @override
  String get familyMotherName => 'आमा';

  @override
  String get familyBrotherName => 'भाइ (रोहन)';

  @override
  String get familySelfSummary => 'आज ३ मध्ये २ खुराक लिइयो';

  @override
  String get familyMotherSummary => '३ मध्ये १ लिइयो · १ छुट्यो';

  @override
  String get familyBrotherSummary => 'हेर्ने · आमाको मात्र पहुँच';

  @override
  String get familyOnTrack => 'ठीक छ';

  @override
  String get familyAttention => 'ध्यान दिनुहोस्';

  @override
  String get familyInviteMember => 'परिवारका सदस्यलाई निमन्त्रणा गर्नुहोस्';

  @override
  String get familyJoinPrompt => 'कोड छ?';

  @override
  String get inviteEditorDesc =>
      'सम्पादकले औषधि थप्न र स्टक तथा रिमाइन्डर व्यवस्थापन गर्न सक्छन्।';

  @override
  String get inviteRoleLabel => 'पहुँचको भूमिका';

  @override
  String get inviteShare => 'निमन्त्रणा साझा गर्नुहोस्';

  @override
  String get inviteCopy => 'कोड प्रतिलिपि गर्नुहोस्';

  @override
  String get inviteCopied => 'निमन्त्रणा कोड प्रतिलिपि भयो';

  @override
  String get inviteQrSemantics => 'परिवार निमन्त्रणा क्यूआर कोड';

  @override
  String get joinScanQr => 'क्यूआर कोड स्क्यान गर्नुहोस्';

  @override
  String get joinCodeLabel => 'निमन्त्रणा कोड';

  @override
  String get joinInvalid => 'जारी राख्न निमन्त्रणा कोड लेख्नुहोस्।';

  @override
  String get joinSuccess => 'तपाईं परिवारमा सामेल हुनुभयो।';

  @override
  String get memberMe => 'म';

  @override
  String get memberToday => 'आज';

  @override
  String get memberAmlodipine => 'एम्लोडिपिन';

  @override
  String get memberCalcium => 'क्याल्सियम';

  @override
  String get memberAtorvastatin => 'एटोरभास्टाटिन';

  @override
  String get memberAmlodipineStrength => '५ मि.ग्रा.';

  @override
  String get memberCalciumStrength => '५०० मि.ग्रा.';

  @override
  String get memberAtorvastatinStrength => '१० मि.ग्रा.';

  @override
  String get memberMissedAlert => 'क्याल्सियम कम छ';

  @override
  String get memberMissedDetails =>
      '४ वटा मात्र बाँकी। चाँडै रिफिल योजना बनाउनुहोस्।';

  @override
  String get memberSeeAlerts => 'सबै सूचनाहरू हेर्नुहोस्';

  @override
  String get manageOwner => 'मालिक';

  @override
  String get manageRemove => 'सदस्य हटाउनुहोस्';

  @override
  String get manageLeave => 'परिवार छोड्नुहोस्';

  @override
  String get manageLeaveConfirmTitle => 'यो परिवार छोड्ने?';

  @override
  String get manageLeaveConfirmBody =>
      'साझा औषधि र सूचनाहरूमा तपाईंको पहुँच हट्नेछ।';

  @override
  String get manageViewDoses => 'हेर्नेले खुराक हेर्न सक्छन्';

  @override
  String get manageViewDosesDesc => 'लिइएको, छुटेको र छोडिएको';

  @override
  String get manageEditMedicines => 'सम्पादकले औषधि थप्न सक्छन्';

  @override
  String get manageEditMedicinesDesc =>
      'स्टक र रिमाइन्डर थप्नुहोस् वा सम्पादन गर्नुहोस्';

  @override
  String get manageSendAlerts => 'छुटेका खुराकका सूचना पठाउनुहोस्';

  @override
  String get manageSendAlertsDesc => 'मालिक र सम्पादकलाई पठाउनुहोस्';

  @override
  String get familyAlertsTitle => 'सूचनाहरू';

  @override
  String get familyAlertsFilter => 'सूचना छान्नुहोस्';

  @override
  String get familyAlertsFilterAll => 'सबै';

  @override
  String get familyAlertsFilterMissed => 'छुटेका';

  @override
  String get familyAlertsFilterStock => 'कम स्टक';

  @override
  String get familyAlertsFilterExpired => 'म्याद सकिएका';

  @override
  String get familyAlertMissedMotherTitle => 'आमाले क्याल्सियम लिन छुटाउनुभयो';

  @override
  String get familyAlertMissedMotherDetail =>
      '१३:०० मा लिनुपर्ने · खुराक दर्ता भएन';

  @override
  String get familyAlertLowMotherTitle => 'आमाको क्याल्सियम कम छ';

  @override
  String get familyAlertLowMotherDetail => '४ वटा मात्र बाँकी';

  @override
  String get familyAlertTookMotherTitle => 'आमाले एम्लोडिपिन लिनुभयो';

  @override
  String get familyAlertTookMotherDetail => '०८:०५ मा दर्ता भयो';

  @override
  String get familyAlertExpiredTitle => 'कफ सिरपको म्याद सकियो';

  @override
  String get familyAlertExpiredDetail => 'तपाईंको दराजमा · म्याद १५ अगस्ट २०२६';

  @override
  String get familyAlertAgeOneHour => '१ घण्टा अघि';

  @override
  String get familyAlertAgeTwoHours => '२ घण्टा अघि';

  @override
  String get familyAlertAgeToday => 'आज';

  @override
  String get familyAlertAgeYesterday => 'हिजो';

  @override
  String get alarmTaken => 'लिइयो';

  @override
  String get alarmSnoozeTen => '१० मिनेटपछि';

  @override
  String get alarmMedicine => 'अमोक्सिसिलिन';

  @override
  String get alarmDose => '५०० मि.ग्रा. · १ क्याप्सुल';

  @override
  String get lockDate => 'शनिबार, २४ अक्टोबर';

  @override
  String get lockTime => '१३:००';

  @override
  String get lockNow => 'अहिले';

  @override
  String get lockNotificationTitle => 'अमोक्सिसिलिन लिने समय';

  @override
  String get lockNotificationDetails => '५०० मि.ग्रा. · १ क्याप्सुल · १३:००';

  @override
  String get lockOpenHint => 'अलार्म खोल्न सूचनामा थिच्नुहोस्।';

  @override
  String get snooze5 => '५ मिनेट';

  @override
  String get snooze10 => '१० मिनेट';

  @override
  String get snooze15 => '१५ मिनेट';

  @override
  String get snoozeCancel => 'रद्द गर्नुहोस्';

  @override
  String get duplicateMedicineTitle => 'दोहोरो हुन सक्ने औषधि';

  @override
  String duplicateMedicineMessage(String name) {
    return 'तपाईंको दराजमा $name नामको मिल्दोजुल्दो औषधि छ। यो पनि सुरक्षित गर्ने?';
  }

  @override
  String get duplicateMedicineContinue => 'तैपनि जारी राख्नुहोस्';

  @override
  String get doseSkip => 'छोड्नुहोस्';

  @override
  String get doseMarkedTaken => 'लिइएको भनी दर्ता भयो';

  @override
  String get doseUndo => 'फिर्ता गर्नुहोस्';

  @override
  String get doseAlreadyLogged => 'यो खुराक पहिले नै दर्ता छ';

  @override
  String get alarmSoundTitle => 'अलार्मको आवाज';

  @override
  String get alarmSoundDesc =>
      'औषधि सम्झाउने सूचनाका लागि ठूलो आवाज बजाउनुहोस्';

  @override
  String get cabinetConditionAll => 'सबै अवस्था';

  @override
  String get cabinetConditionFilter => 'अवस्थाअनुसार छान्नुहोस्';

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
  String get privacyNoticeBody =>
      'Okhati ले तपाईंका औषधि, खुराकको अभिलेख र तस्बिरहरू तपाईंको यन्त्रमा र तपाईंको निजी Firebase परियोजनामा सुरक्षित राख्छ। तपाईंले प्रश्न सोध्दा मात्र न्यूनतम प्रयोगसम्बन्धी जानकारी AI सहायकलाई पठाइन्छ; खुराक र निदानसम्बन्धी प्रश्नहरूको उत्तर दिइँदैन।';

  @override
  String get privacyMinimalData => 'एनापांग द्वारा प्रभाचे';

  @override
  String get privacyFirstRun =>
      'यो सूचना पहिलो पटक प्रयोग गर्दा र सेटिङ्समा देखाइन्छ।';

  @override
  String get settingsPrivacyNotice => 'गढ़्राचे रुभाटी राज्या';

  @override
  String get scanPermissionDenied =>
      'क्यामेराको अनुमति दिइएन। अनुमति दिएर फेरि प्रयास गर्नुहोस् वा विवरण आफैँ भर्नुहोस्।';

  @override
  String get scanCameraUnavailable =>
      'स्क्यान गर्न एन्ड्रोइड क्यामेरा चाहिन्छ। विवरण आफैँ भर्न सक्नुहुन्छ।';

  @override
  String get scanNoText =>
      'प्याकेटको उपयोगी पाठ भेटिएन। फेरि प्रयास गर्नुहोस् वा विवरण आफैँ भर्नुहोस्।';

  @override
  String get scanFailed =>
      'प्याकेट पढ्न सकिएन। फेरि प्रयास गर्नुहोस् वा विवरण आफैँ भर्नुहोस्।';

  @override
  String get settingsPermissionHelp => 'अनुमतिमा सहायता';

  @override
  String get permissionHelpTitle => 'अनुमतिमा सहायता';

  @override
  String get permissionHelpIntro =>
      'औषधिको रिमाइन्डर समयमा पाउन फोनका यी सेटिङ जाँच्नुहोस्।';

  @override
  String get permissionHelpNotificationsTitle => '१. सूचना खुला गर्नुहोस्';

  @override
  String get permissionHelpNotificationsBody =>
      'औषधि खाने समय हुँदा ओखतीले सूचना देखाउन दिनुहोस्।';

  @override
  String get permissionHelpExactTitle =>
      '२. ठ्याक्कै समयमा अलार्म खुला गर्नुहोस्';

  @override
  String get permissionHelpExactBody =>
      'यसले तपाईंले छानेको समयमा रिमाइन्डर बज्न मद्दत गर्छ।';

  @override
  String get permissionHelpBatteryTitle =>
      '३. ब्याकग्राउन्ड प्रयोग खुला गर्नुहोस्';

  @override
  String get permissionHelpBatteryBody =>
      'ब्याट्री बचतले ओखती रोक्न र रिमाइन्डर ढिला गर्न सक्छ।';

  @override
  String get permissionHelpAllowed => 'खुला छ';

  @override
  String get permissionHelpNotAllowed => 'खुला छैन';

  @override
  String get permissionHelpCannotCheck => 'जाँच गर्न सकिएन';

  @override
  String get permissionHelpChecking => 'जाँच हुँदैछ…';

  @override
  String get permissionHelpOpenSettings => 'सेटिङ खोल्नुहोस्';

  @override
  String get permissionHelpManualTitle => 'यो पृष्ठ नखुलेमा';

  @override
  String get permissionHelpManualNotifications =>
      'सेटिङ खोल्नुहोस्, त्यसपछि सूचनाहरू, एप सूचना, र ओखती छान्नुहोस्। सूचना खुला गर्नुहोस्।';

  @override
  String get permissionHelpManualExact =>
      'सेटिङ खोल्नुहोस्, एपहरू, विशेष एप पहुँच, अलार्म र रिमाइन्डर, अनि ओखती छान्नुहोस्। अनुमति दिनुहोस्।';

  @override
  String get permissionHelpManualBattery =>
      'सेटिङ खोल्नुहोस्, एपहरू, ओखती, ब्याट्री छान्नुहोस्। त्यसपछि रोकटोक नगर्ने वा ब्याकग्राउन्ड चल्न दिने छान्नुहोस्।';

  @override
  String get permissionHelpSamsung =>
      'Samsung सुझाव: सेटिङ → एपहरू → ओखती → ब्याट्रीमा गएर रोकटोक नगर्ने छान्नुहोस्। ब्याट्री र डिभाइस केयर → ब्याकग्राउन्ड प्रयोग सीमा पनि जाँच्नुहोस्।';

  @override
  String get permissionHelpXiaomi =>
      'Xiaomi सुझाव: सेटिङ → एपहरू → एप व्यवस्थापन → ओखतीमा जानुहोस्। अटोस्टार्ट खुला गर्नुहोस् र ब्याट्री सेभरमा रोकटोक नगर्ने छान्नुहोस्।';

  @override
  String snoozeConfirmed(int minutes) {
    return '$minutes मिनेटको लागि रिमाइन्डर सारियो';
  }

  @override
  String get doseLogActualTime => 'लिएको समय दर्ता गर्नुहोस्';

  @override
  String get scheduleEditorRemoveTime => 'रिमाइन्डर समय हटाउनुहोस्';

  @override
  String get doseMissed => 'छुट्यो';

  @override
  String get missedBannerTitle => 'आज छुटेका खुराक';

  @override
  String missedBannerBody(int count) {
    return '$count खुराक समयमा लिइएन';
  }

  @override
  String get historyLoadMore => 'थप लोड गर्नुहोस्';

  @override
  String get historyNoMore => 'सम्पूर्ण इतिहास लोड भयो';

  @override
  String get historyEmpty => 'अहिलेसम्म कुनै खुराक इतिहास छैन';

  @override
  String get expiryWarningSoon => 'औषधिको म्याद छिट्टै सकिँदैछ';

  @override
  String get expiryWarningExpired => 'औषधिको म्याद सकियो';

  @override
  String get expiryWarningWindow => 'म्याद चेतावनी अवधि';

  @override
  String expiryWarningDays(int days) {
    return '$days दिन';
  }

  @override
  String get medicineHistoryTitle => 'औषधिको खुराक इतिहास';

  @override
  String medicineHistoryAdherence(String percent) {
    return 'पालना: $percent%';
  }

  @override
  String get medicineHistoryPreviousMonth => 'अघिल्लो महिना';

  @override
  String get medicineHistoryNextMonth => 'अर्को महिना';

  @override
  String get medicineHistoryEmpty => 'अहिलेसम्म खुराक दर्ता भएको छैन';

  @override
  String get familyEmptyTitle => 'तपाईंको पारिवारिक औषधि दराज खाली छ';

  @override
  String get familyEmptyBody =>
      'साझा औषधि दिनचर्या हेर्न निमन्त्रणा कोडबाट परिवारमा जोडिनुहोस्।';

  @override
  String get inviteExpiresAt => 'निमन्त्रणा म्याद';

  @override
  String get inviteOwnerOnly =>
      'परिवारका मालिकले मात्र निमन्त्रणा बनाउन सक्छन्।';

  @override
  String get inviteCreationFailed =>
      'निमन्त्रणा बनाउन सकिएन। फेरि प्रयास गर्नुहोस्।';

  @override
  String get joinCodeNotFound =>
      'निमन्त्रणा कोड भेटिएन। कोड जाँचेर फेरि प्रयास गर्नुहोस्।';

  @override
  String get joinCodeExpired => 'निमन्त्रणा कोडको म्याद सकिएको छ।';

  @override
  String get joinCodeUsed => 'यो निमन्त्रणा कोड पहिले नै प्रयोग भएको छ।';

  @override
  String get joinAlreadyMember =>
      'तपाईं पहिले नै परिवारमा हुनुहुन्छ वा यो निमन्त्रणा उपलब्ध छैन।';

  @override
  String get joinRateLimited =>
      'धेरै गलत कोड प्रयास भए। १५ मिनेटपछि फेरि प्रयास गर्नुहोस्।';

  @override
  String get authSignInRequired => 'जारी राख्न साइन इन गर्नुहोस्।';

  @override
  String get memberOfflineOutOfDate => 'अफलाइन, जानकारी पुरानो हुन सक्छ';

  @override
  String get memberPending => 'बाँकी';
}
