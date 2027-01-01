import 'package:cupertino_ui/cupertino_ui.dart'
    show GlobalCupertinoLocalizations;
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:flutter_test/flutter_test.dart';

import 'package:okhati/core/l10n/app_localizations.dart';
import 'package:okhati/features/medicine/data/medicine_photo_service.dart';
import 'package:okhati/features/medicine/presentation/widgets/medicine_photo_picker_widget.dart';

class _FakeMedicinePhotoStorage implements MedicinePhotoStorage {
  @override
  Future<String> uploadAndSaveMedicinePhoto({
    required String medicineId,
    required File file,
    PhotoUploadProgress? onProgress,
  }) async {
    return 'https://example.test/medicine.jpg';
  }

  @override
  Future<void> removeMedicinePhoto({required String medicineId}) async {}
}

void main() {
  testWidgets('shows placeholder and camera/gallery choices', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: MedicinePhotoPickerWidget(
            medicineId: 'medicine-1',
            photoService: _FakeMedicinePhotoStorage(),
          ),
        ),
      ),
    );

    expect(find.byIcon(Icons.medication_outlined), findsOneWidget);
    expect(find.text('Take Photo'), findsOneWidget);
    expect(find.text('Choose from Gallery'), findsOneWidget);
    expect(find.byTooltip('Remove photo'), findsNothing);
  });
}
