/// The three appearance choices. Match phone follows the device.
enum AppearanceChoice { light, dark, matchPhone }

/// A missing or unknown value stays on match phone, which is the existing default.
AppearanceChoice appearanceFromStored(String? raw) {
  switch (raw) {
    case 'light':
      return AppearanceChoice.light;
    case 'dark':
      return AppearanceChoice.dark;
    default:
      return AppearanceChoice.matchPhone;
  }
}

String appearanceStorageValue(AppearanceChoice choice) {
  switch (choice) {
    case AppearanceChoice.light:
      return 'light';
    case AppearanceChoice.dark:
      return 'dark';
    case AppearanceChoice.matchPhone:
      return 'system';
  }
}

String appearanceLabel(AppearanceChoice choice) {
  switch (choice) {
    case AppearanceChoice.light:
      return 'Light';
    case AppearanceChoice.dark:
      return 'Dark';
    case AppearanceChoice.matchPhone:
      return 'Match phone';
  }
}
