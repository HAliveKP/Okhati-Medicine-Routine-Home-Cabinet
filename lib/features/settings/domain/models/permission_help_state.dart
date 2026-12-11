enum PermissionHelpStatus { allowed, notAllowed, cannotCheck }

enum PermissionHelpStep { notifications, exactAlarms, battery }

class PermissionHelpState {
  const PermissionHelpState({
    this.notifications = PermissionHelpStatus.cannotCheck,
    this.exactAlarms = PermissionHelpStatus.cannotCheck,
    this.battery = PermissionHelpStatus.cannotCheck,
    this.manualStep,
    this.isLoading = true,
  });

  final PermissionHelpStatus notifications;
  final PermissionHelpStatus exactAlarms;
  final PermissionHelpStatus battery;
  final PermissionHelpStep? manualStep;
  final bool isLoading;

  PermissionHelpStatus statusFor(PermissionHelpStep step) => switch (step) {
        PermissionHelpStep.notifications => notifications,
        PermissionHelpStep.exactAlarms => exactAlarms,
        PermissionHelpStep.battery => battery,
      };

  PermissionHelpState copyWith({
    PermissionHelpStatus? notifications,
    PermissionHelpStatus? exactAlarms,
    PermissionHelpStatus? battery,
    PermissionHelpStep? manualStep,
    bool clearManualStep = false,
    bool? isLoading,
  }) =>
      PermissionHelpState(
        notifications: notifications ?? this.notifications,
        exactAlarms: exactAlarms ?? this.exactAlarms,
        battery: battery ?? this.battery,
        manualStep: clearManualStep ? null : manualStep ?? this.manualStep,
        isLoading: isLoading ?? this.isLoading,
      );
}
