import 'package:flutter/widgets.dart';

import '../../language_selection/domain/models/app_language.dart';
import '../../onboarding/presentation/localization/onboarding_localizations.dart';
import '../models/settings_destination.dart';

/// Uses the existing Shared Core language/fallback convention. New Tamil and
/// Sinhala copy requires human linguistic review before translation sign-off.
class SettingsLocalizations {
  const SettingsLocalizations(this.language);
  final AppLanguage language;

  factory SettingsLocalizations.of(BuildContext context) =>
      SettingsLocalizations(
          AppLanguage.fromCode(Localizations.localeOf(context).languageCode));

  String _text(String en, String ta, String si) => switch (language) {
        AppLanguage.english => en,
        AppLanguage.tamil => ta,
        AppLanguage.sinhala => si,
      };

  String get title => _text('Settings', 'அமைப்புகள்', 'සැකසීම්');
  String get account => _text('ACCOUNT', 'கணக்கு', 'ගිණුම');
  String get preferences => _text('PREFERENCES', 'விருப்பங்கள்', 'මනාප');
  String get membership => _text(
      'PREMIUM & WALLET', 'பிரீமியம் மற்றும் பணப்பை', 'ප්‍රිමියම් සහ පසුම්බිය');
  String get support =>
      _text('MORE & SUPPORT', 'மேலும் மற்றும் உதவி', 'තවත් සහ සහාය');
  String get actions =>
      _text('ACCOUNT ACTIONS', 'கணக்கு நடவடிக்கைகள்', 'ගිණුම් ක්‍රියා');
  String get unavailable => _text('This setting is not available yet.',
      'இந்த அமைப்பு இன்னும் கிடைக்கவில்லை.', 'මෙම සැකසුම තවම ලබා ගත නොහැක.');
  String get accessDenied => _text(
      'A valid verified account session is required to open settings.',
      'அமைப்புகளைத் திறக்கச் சரிபார்க்கப்பட்ட செல்லுபடியான கணக்கு அமர்வு தேவை.',
      'සැකසීම් විවෘත කිරීමට වලංගු සත්‍යාපිත ගිණුම් සැසියක් අවශ්‍යයි.');
  String get light => _text('Light', 'ஒளி', 'ලා');
  String get dark => _text('Dark', 'இருள்', 'අඳුරු');
  String get languageName => switch (language) {
        AppLanguage.english => 'English',
        AppLanguage.tamil => 'தமிழ்',
        AppLanguage.sinhala => 'සිංහල',
      };
  String get back => OnboardingLocalizations.forLanguage(language).backButton;

  String label(SettingsDestination destination) => switch (destination) {
        SettingsDestination.manageModules => _text(
            'Manage Modules', 'தொகுதிகளை நிர்வகிக்கவும்', 'මොඩියුල කළමනාකරණය'),
        SettingsDestination.language => _text('Language', 'மொழி', 'භාෂාව'),
        SettingsDestination.security => _text('Security & Password',
            'பாதுகாப்பு மற்றும் கடவுச்சொல்', 'ආරක්ෂාව සහ මුරපදය'),
        SettingsDestination.privacy => _text(
            'Privacy & Personal Data',
            'தனியுரிமை மற்றும் தனிப்பட்ட தரவு',
            'පෞද්ගලිකත්වය සහ පුද්ගලික දත්ත'),
        SettingsDestination.appearance =>
          _text('Appearance', 'தோற்றம்', 'පෙනුම'),
        SettingsDestination.premium => _text('Premium Membership',
            'பிரீமியம் உறுப்பினர்', 'ප්‍රිමියම් සාමාජිකත්වය'),
        SettingsDestination.paymentHistory =>
          _text('Payment History', 'கட்டண வரலாறு', 'ගෙවීම් ඉතිහාසය'),
        SettingsDestination.coinWallet =>
          _text('Coin Wallet', 'நாணயப் பணப்பை', 'කාසි පසුම්බිය'),
        SettingsDestination.inviteFriends => _text(
            'Invite Friends', 'நண்பர்களை அழைக்கவும்', 'මිතුරන්ට ආරාධනා කරන්න'),
        SettingsDestination.about =>
          _text('About ANDRIL', 'ANDRIL பற்றி', 'ANDRIL පිළිබඳව'),
        SettingsDestination.logout => _text('Log Out', 'வெளியேறு', 'ඉවත් වන්න'),
        SettingsDestination.deleteAccount =>
          _text('Delete Account', 'கணக்கை நீக்கு', 'ගිණුම මකන්න'),
      };
}
