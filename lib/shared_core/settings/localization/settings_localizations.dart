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

  // --- SET-01: Manage Modules ---
  String get manageModulesTitle =>
      _text('Manage Modules', 'தொகுதிகளை நிர்வகிக்கவும்', 'මොඩියුල කළමනාකරණය');
  String get manageModulesSubtitle => _text(
      'Activate, switch or deactivate your ANDRIL modules.',
      'உங்கள் ANDRIL தொகுதிகளை செயல்படுத்தவும், மாற்றவும் அல்லது செயலிழக்கச் செய்யவும்.',
      'ඔබගේ ANDRIL මොඩියුල සක්‍රිය කරන්න, මාරු කරන්න හෝ අක්‍රිය කරන්න.');
  String get learningTitle => _text('Learning', 'கற்றல்', 'ඉගෙනීම');
  String get learningDescription => _text(
      'Build skills, learn together and grow your knowledge.',
      'திறன்களை வளர்த்துக் கொள்ளுங்கள், ஒன்றாகக் கற்றுக்கொள்ளுங்கள் மற்றும் உங்கள் அறிவை வளர்த்துக் கொள்ளுங்கள்.',
      'දැනුම වර්ධනය කරගන්න, එකට ඉගෙන ගන්න සහ ඔබේ කුසලතා වර්ධනය කරගන්න.');
  String get hobbiesTitle => _text('Hobbies', 'விருப்பங்கள்', 'විනෝදාංශ');
  String get hobbiesDescription => _text(
      'Explore your passions and connect with like-minded people.',
      'உங்கள் ஆர்வங்களை ஆராய்ந்து, ஒத்த எண்ணம் கொண்டவர்களுடன் இணையுங்கள்.',
      'ඔබේ රුචිකත්වයන් ගවේෂණය කර සමාන අදහස් ඇති පුද්ගලයින් සමඟ සම්බන්ධ වන්න.');
  String get socialTitle => _text('Social', 'சமூக', 'සමාජ');
  String get socialDescription => _text(
      'Connect, chat and build meaningful relationships.',
      'இணையுங்கள், உரையாடுங்கள் மற்றும் அர்த்தமுள்ள உறவுகளை உருவாக்குங்கள்.',
      'සම්බන්ධ වන්න, කතාබස් කරන්න සහ අර්ථවත් සබඳතා ගොඩනඟා ගන්න.');
  String get active => _text('Active', 'செயலில்', 'සක්‍රිය');
  String get notActivated =>
      _text('Not Activated', 'செயல்படுத்தப்படவில்லை', 'සක්‍රිය කර නැත');
  String get modulePrivacyNotice => _text(
      'Each module has its own private profile, interests, connections and privacy settings.',
      'ஒவ்வொரு தொகுதிக்கும் அதன் சொந்த தனிப்பட்ட சுயவிவரம், ஆர்வங்கள், இணைப்புகள் மற்றும் தனியுரிமை அமைப்புகள் உள்ளன.',
      'සෑම මොඩියුලයකටම තමන්ගේම පෞද්ගලික පැතිකඩක්, රුචිකත්වයන්, සම්බන්ධතා සහ පෞද්ගලිකත්ව සැකසුම් ඇත.');
  String get moduleRules => _text('Module Rules', 'தொகுதி விதிகள்', 'මොඩියුල නීති');
  String get reactivationPeriod => _text(
      'Reactivation Period', 'மீண்டும் செயல்படுத்தும் காலம்', 'නැවත සක්‍රිය කිරීමේ කාලය');
  String get reactivationPeriodDesc => _text(
      'You can reactivate a deactivated module within 21 days.',
      'செயலிழக்கச் செய்யப்பட்ட தொகுதியை 21 நாட்களுக்குள் மீண்டும் செயல்படுத்தலாம்.',
      'අක්‍රිය කළ මොඩියුලයක් දින 21ක් ඇතුළත නැවත සක්‍රිය කළ හැක.');
  String get after21Days => _text('After 21 Days', '21 நாட்களுக்குப் பிறகு', 'දින 21කට පසු');
  String get after21DaysDesc => _text(
      'The module profile and related data will be permanently deleted (subject to our data retention policy).',
      'தொகுதி சுயவிவரம் மற்றும் தொடர்புடைய தரவு நிரந்தரமாக நீக்கப்படும் (எங்கள் தரவு தக்கவைப்புக் கொள்கைக்கு உட்பட்டது).',
      'මොඩියුල පැතිකඩ සහ අදාළ දත්ත ස්ථිරවම මකා දැමෙනු ඇත (අපගේ දත්ත රඳවා ගැනීමේ ප්‍රතිපත්තියට යටත්ව).');
  String get independentAndPrivate => _text(
      'Independent & Private', 'சுயாதீனமானது மற்றும் தனிப்பட்டது', 'ස්වාධීන සහ පෞද්ගලික');
  String get independentAndPrivateDesc => _text(
      'All three modules (Learning, Hobbies and Social) are separate and do not share your module data.',
      'மூன்று தொகுதிகளும் (கற்றல், பொழுதுபோக்குகள் மற்றும் சமூகம்) தனித்தனியானவை மற்றும் உங்கள் தொகுதி தரவைப் பகிர்ந்து கொள்ளாது.',
      'මොඩියුල තුනම (ඉගෙනීම, විනෝදාංශ සහ සමාජ) වෙන්ව පවතින අතර ඔබේ මොඩියුල දත්ත බෙදා නොගනී.');
  String get moduleLifecycleUnavailable => _text(
      'Module lifecycle actions are managed in controlled updates.',
      'தொகுதி வாழ்க்கைச் சுழற்சி நடவடிக்கைகள் கட்டுப்படுத்தப்பட்ட புதுப்பிப்புகளில் நிர்வகிக்கப்படுகின்றன.',
      'මොඩියුල ක්‍රියා පාලිත යාවත්කාලීන කිරීම් මඟින් කළමනාකරණය කෙරේ.');

  // --- SET-02: Language ---
  String get languageTitle => _text('Language', 'மொழி', 'භාෂාව');
  String get chooseLanguageSubtitle => _text(
      'Choose your preferred app language.',
      'உங்கள் விருப்பமான பயன்பாட்டு மொழியைத் தேர்வுசெய்யவும்.',
      'ඔබ කැමති යෙදුම් භාෂාව තෝරන්න.');
  String get appLanguageSection =>
      _text('App Language', 'பயன்பாட்டு மொழி', 'යෙදුම් භාෂාව');
  String get selectInterfaceLanguage => _text(
      'Select your interface language',
      'உங்கள் இடைமுக மொழியைத் தேர்ந்தெடுக்கவும்',
      'ඔබේ අතුරුමුහුණත් භාෂාව තෝරන්න');
  String get languageAppliesToAll => _text(
      'Your selection applies to the shared app interface across all three modules.',
      'உங்கள் தேர்வு மூன்று தொகுதிகளிலும் பகிரப்பட்ட பயன்பாட்டு இடைமுகத்திற்குப் பொருந்தும்.',
      'ඔබගේ තේරීම මොඩියුල තුනෙහිම බෙදාගත් යෙදුම් අතුරුමුහුණතට අදාළ වේ.');
  String get languageNoAutoTranslate => _text(
      'Private messages and profile content are not automatically translated.',
      'தனிப்பட்ட செய்திகள் மற்றும் சுயவிவர உள்ளடக்கம் தானாக மொழிபெயர்க்கப்படாது.',
      'පෞද්ගලික පණිවිඩ සහ පැතිකඩ අන්තර්ගතය ස්වයංක්‍රීයව පරිවර්තනය නොවේ.');
  String get languagePreference =>
      _text('Language preference', 'மொழி விருப்பம்', 'භාෂා මනාපය');
  String get languageStoredNotice => _text(
      'Stored across sign-ins when available.',
      'கிடைக்கும்போது உள்நுழைவுகளில் சேமிக்கப்படும்.',
      'ලබා ගත හැකි වූ විට පුරනය වීම් හරහා ගබඩා කෙරේ.');
  String get saveLanguage =>
      _text('Save Language', 'மொழியைச் சேமிக்கவும்', 'භාෂාව සුරකින්න');
  String get languageSavedSuccess => _text(
      'Language preference saved.',
      'மொழி விருப்பம் சேமிக்கப்பட்டது.',
      'භාෂා මනාපය සුරකින ලදී.');

  // --- SET-03: Security & Password ---
  String get securityTitle => _text('Security & Password',
      'பாதுகாப்பு மற்றும் கடவுச்சொல்', 'ආරක්ෂාව සහ මුරපදය');
  String get securitySubtitle => _text(
      'Keep your ANDRIL account secure.',
      'உங்கள் ANDRIL கணக்கைப் பாதுகாப்பாக வைத்திருங்கள்.',
      'ඔබගේ ANDRIL ගිණුම ආරක්ෂිතව තබා ගන්න.');
  String get changePassword =>
      _text('Change Password', 'கடவுச்சொல்லை மாற்றவும்', 'මුරපදය වෙනස් කරන්න');
  String get verifyCurrentPassword => _text(
      'Verify your current password to update it.',
      'கடவுச்சொல்லைப் புதுப்பிக்க உங்கள் தற்போதைய கடவுச்சொல்லைச் சரிபார்க்கவும்.',
      'එය යාවත්කාලීන කිරීමට ඔබගේ වත්මන් මුරපදය සත්‍යාපනය කරන්න.');
  String get currentPassword =>
      _text('Current Password', 'தற்போதைய கடவுச்சொல்', 'වත්මන් මුරපදය');
  String get newPassword =>
      _text('New Password', 'புதிய கடவுச்சொல்', 'නව මුරපදය');
  String get confirmNewPassword => _text('Confirm New Password',
      'புதிய கடவுச்சொல்லை உறுதிப்படுத்தவும்', 'නව මුරපදය තහවුරු කරන්න');
  String get passwordRuleHint => _text(
      'Use a strong password that follows account security rules.',
      'கணக்கு பாதுகாப்பு விதிகளைப் பின்பற்றும் வலுவான கடவுச்சொல்லைப் பயன்படுத்தவும்.',
      'ගිණුම් ආරක්ෂණ නීති අනුගමනය කරන ශක්තිමත් මුරපදයක් භාවිතා කරන්න.');
  String get forgotPassword =>
      _text('Forgot Password?', 'கடவுச்சொல் மறந்துவிட்டதா?', 'මුරපදය අමතකද?');
  String get accountProtection =>
      _text('Account Protection', 'கணக்கு பாதுகாப்பு', 'ගිණුම් ආරක්ෂාව');
  String get googleSignInNotice => _text(
      'Google sign-in uses its supported provider flow.',
      'Google உள்நுழைவு அதன் ஆதரிக்கப்படும் வழங்குநர் ஓட்டத்தைப் பயன்படுத்துகிறது.',
      'Google පුරනය වීම එහි සහය දක්වන සැපයුම්කරු ක්‍රියාවලිය භාවිතා කරයි.');
  String get updatePassword => _text(
      'Update Password', 'கடவுச்சொல்லைப் புதுப்பிக்கவும்', 'මුරපදය යාවත්කාලීන කරන්න');
  String get passwordMismatchError => _text('New passwords do not match.',
      'புதிய கடவுச்சொற்கள் பொருந்தவில்லை.', 'නව මුරපද නොගැලපේ.');
  String get passwordLengthError => _text(
      'Password must be at least 8 characters.',
      'கடவுச்சொல் குறைந்தபட்சம் 8 எழுத்துக்களைக் கொண்டிருக்க வேண்டும்.',
      'මුරපදය අවම වශයෙන් අක්ෂර 8ක් විය යුතුය.');
  String get passwordCurrentRequired => _text('Current password is required.',
      'தற்போதைய கடவுச்சொல் தேவை.', 'වත්මන් මුරපදය අවශ්‍යයි.');
  String get passwordUpdateDeferredNotice => _text(
      'Direct password change requires an active reauthentication service (deferred to SET-B.2).',
      'நேரடி கடவுச்சொல் மாற்றத்திற்கு செயலில் உள்ள மறு அங்கீகார சேவை தேவை (SET-B.2 க்கு ஒத்திவைக்கப்பட்டது).',
      'සෘජු මුරපද වෙනස් කිරීම සඳහා සක්‍රිය නැවත සත්‍යාපන සේවාවක් අවශ්‍ය වේ (SET-B.2 වෙත කල් තබන ලදී).');

  // --- SET-04: Privacy & Personal Data ---
  String get privacyTitle => _text('Privacy & Personal Data',
      'தனியுரிமை மற்றும் தனிப்பட்ட தரவு', 'පෞද්ගලිකත්වය සහ පුද්ගලික දත්ත');
  String get privacySubtitle => _text(
      'Your privacy stays in your control.',
      'உங்கள் தனியுரிமை உங்கள் கட்டுப்பாட்டில் உள்ளது.',
      'ඔබේ පෞද්ගලිකත්වය ඔබේ පාලනයේ පවතී.');
  String get accountPrivacy =>
      _text('Account Privacy', 'கணக்கு தனியுரிமை', 'ගිණුම් පෞද්ගලිකත්වය');
  String get accountPrivacyDesc => _text(
      'Review shared account-level privacy settings.',
      'பகிரப்பட்ட கணக்கு-நிலை தனியுரிமை அமைப்புகளை மதிப்பாய்வு செய்யவும்.',
      'බෙදාගත් ගිණුම් මට්ටමේ පෞද්ගලිකත්ව සැකසුම් සමාලෝචනය කරන්න.');
  String get privateModuleSettings => _text(
      'Private Module Settings', 'தனிப்பட்ட தொகுதி அமைப்புகள்', 'පෞද්ගලික මොඩියුල සැකසුම්');
  String get learningPrivacy =>
      _text('Learning Privacy', 'கற்றல் தனியுரிமை', 'ඉගෙනුම් පෞද්ගලිකත්වය');
  String get learningPrivacyDesc => _text(
      'Control visibility of your Learning identity.',
      'உங்கள் கற்றல் அடையாளத்தின் தெரிவுநிலையைக் கட்டுப்படுத்தவும்.',
      'ඔබේ ඉගෙනුම් අනන්‍යතාවයේ දෘශ්‍යතාව පාලනය කරන්න.');
  String get hobbiesPrivacy =>
      _text('Hobbies Privacy', 'பொழுதுபோக்குகள் தனியுரிமை', 'විනෝදාංශ පෞද්ගලිකත්වය');
  String get hobbiesPrivacyDesc => _text(
      'Manage privacy for your Hobbies identity.',
      'உங்கள் பொழுதுபோக்கு அடையாளத்திற்கான தனியுரிமையை நிர்வகிக்கவும்.',
      'ඔබේ විනෝදාංශ අනන්‍යතාවය සඳහා පෞද්ගලිකත්වය කළමනාකරණය කරන්න.');
  String get socialPrivacy =>
      _text('Social Privacy', 'சமூக தனியுரிமை', 'සමාජ පෞද්ගලිකත්වය');
  String get socialPrivacyDesc => _text(
      'Manage your independent Social identity.',
      'உங்கள் சுயாதீன சமூக அடையாளத்தை நிர்வகிக்கவும்.',
      'ඔබේ ස්වාධීන සමාජ අනන්‍යතාවය කළමනාකරණය කරන්න.');
  String get accountSafetyAndData => _text('Account Safety & Data',
      'கணக்கு பாதுகாப்பு மற்றும் தரவு', 'ගිණුම් ආරක්ෂාව සහ දත්ත');
  String get blockedAccounts =>
      _text('Blocked Accounts', 'தடுக்கப்பட்ட கணக்குகள்', 'අවහිර කළ ගිණුම්');
  String get blockedAccountsDesc => _text(
      'Blocking applies across eligible modules.',
      'தடுப்பது தகுதியான தொகுதிகள் முழுவதும் பொருந்தும்.',
      'අවහිර කිරීම සුදුසුකම් ලත් මොඩියුල හරහා අදාළ වේ.');
  String get personalDataInfo => _text(
      'Personal Data Information', 'தனிப்பட்ட தரவு தகவல்', 'පුද්ගලික දත්ත තොරතුරු');
  String get personalDataInfoDesc => _text(
      'View approved privacy and data handling rules.',
      'அங்கீகரிக்கப்பட்ட தனியுரிமை மற்றும் தரவு கையாளும் விதிகளைப் பார்க்கவும்.',
      'අනුමත පෞද්ගලිකත්වය සහ දත්ත හැසිරවීමේ නීති බලන්න.');
  String get identitiesSeparateNotice => _text(
      'Your Learning, Hobbies and Social identities remain separate and private.',
      'உங்கள் கற்றல், பொழுதுபோக்குகள் மற்றும் சமூக அடையாளங்கள் தனித்தனியாகவும் தனிப்பட்டதாகவும் இருக்கும்.',
      'ඔබගේ ඉගෙනීම, විනෝදාංශ සහ සමාජ අනන්‍යතා වෙන වෙනම සහ පෞද්ගලිකව පවතී.');

  String label(SettingsDestination destination) => switch (destination) {
        SettingsDestination.manageModules => manageModulesTitle,
        SettingsDestination.language => languageTitle,
        SettingsDestination.security => securityTitle,
        SettingsDestination.privacy => privacyTitle,
        SettingsDestination.appearance =>
          _text('Appearance', 'தோற்றம்', 'පෙනුම'),
        SettingsDestination.premium => _text('Premium Membership',
            'பிரீமியம் உறுப்பினர்', 'ප්‍රිමියම් සාමාජικත්වය'),
        SettingsDestination.paymentHistory =>
          _text('Payment History', 'கட்டண வரலாறு', 'ගෙවීම් ඉතිහාසය'),
        SettingsDestination.coinWallet =>
          _text('Coin Wallet', 'நாணயப் பணப்பை', 'කාසි පසුම්බිය'),
        SettingsDestination.inviteFriends => _text(
            'Invite Friends', 'நண்பர்களை அழைக்கவும்', 'මිතුරන්ට ආරාධනා කරන්න'),
        SettingsDestination.about =>
          _text('About ANDRIL', 'ANDRIL பற்றி', 'ANDRIL පිළිබඳව'),
        SettingsDestination.logout => _text('Log Out', 'வெளியேறு', 'இවත් වන්න'),
        SettingsDestination.deleteAccount =>
          _text('Delete Account', 'கணக்கை நீக்கு', 'ගිණුම මකන්න'),
      };
}
