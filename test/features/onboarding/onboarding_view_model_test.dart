import 'package:flutter_test/flutter_test.dart';
import 'package:okhati/features/onboarding/presentation/viewmodels/onboarding_view_model.dart';

void main() {
  test('Given page one, when next is tapped, then page two is selected', () {
    final model = OnboardingViewModel();
    model.next();
    expect(model.state.step, 1);
  });

  test('Given page two, when next is tapped again, then it stays on page two',
      () {
    final model = OnboardingViewModel()..next();
    model.next();
    expect(model.state.step, 1);
  });
}
