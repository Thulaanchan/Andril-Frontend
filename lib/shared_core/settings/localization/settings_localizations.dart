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
  String get ok => _text('OK', 'சரி', 'හරි');
  String get cancel => _text('Cancel', 'ரத்துசெய்', 'අවලංගු කරන්න');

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

  // --- SET-05: Premium Membership ---
  String get premiumTitle => _text('Premium Membership', 'பிரீமியம் உறுப்பினர்', 'ප්‍රිමියම් සාමාජිකත්වය');
  String get premiumSubtitle => _text(
      'Unlock full access across Learning, Hobbies, and Social.',
      'கற்றல், பொழுதுபோக்குகள் மற்றும் சமூகம் முழுவதும் முழு அணுகலைத் திறக்கவும்.',
      'ඉගෙනීම, විනෝදාංශ සහ සමාජය පුරා පූර්ණ ප්‍රවේශය විවෘත කරන්න.');
  String get currentPlan => _text('Current Plan', 'தற்போதைய திட்டம்', 'වත්මන් සැලැස්ම');
  String get freePlan => _text('Free Plan', 'இலவச திட்டம்', 'නොමිලේ සැලැස්ම');
  String get premiumPlan => _text('Premium Plan', 'பிரீமியம் திட்டம்', 'ප්‍රිමියම් සැලැස්ම');
  String get upgradeToPremium => _text('Upgrade to Premium', 'பிரீமியத்திற்கு மேம்படுத்தவும்', 'ප්‍රිමියම් වෙත උසස් කරන්න');
  String get subscribeNow => _text('Subscribe Now', 'இப்போதே குழுசேரவும்', 'දැන් දායක වන්න');
  String get chooseYourPlan => _text('Choose Your Plan', 'உங்கள் திட்டத்தைத் தேர்வுசெய்யவும்', 'ඔබේ සැලැස්ම තෝරන්න');
  String get plan1Month => _text('1 Month', '1 மாதம்', 'මාස 1');
  String get plan3Months => _text('3 Months', '3 மாதங்கள்', 'මාස 3');
  String get plan12Months => _text('12 Months', '12 மாதங்கள்', 'මාස 12');
  String get bestValue => _text('BEST VALUE', 'சிறந்த மதிப்பு', 'හොඳම වටිනාකම');
  String get save15Percent => _text('Save 15%', '15% சேமிக்கவும்', '15% ඉතිරි කරන්න');
  String get save33Percent => _text('Save 33%', '33% சேமிக்கவும்', '33% ඉතිරි කරන්න');
  String get premiumBenefit1 => _text(
      'Unlimited connections across Learning & Hobbies',
      'கற்றல் மற்றும் பொழுதுபோக்குகளில் வரம்பற்ற இணைப்புகள்',
      'ඉගෙනීම සහ විනෝදාංශ හරහා අසීමිත සම්බන්ධතා');
  String get premiumBenefit2 => _text(
      'Priority matching and discovery in Social module',
      'சமூக தொகுதியில் முன்னுரிமை பொருத்தம் மற்றும் கண்டுபிடிப்பு',
      'සමාජ මොඩියුලයේ ප්‍රමුඛතා ගැලපීම සහ සොයා ගැනීම');
  String get premiumBenefit3 => _text(
      'Advanced search filters, skill match & insights',
      'மேம்பட்ட தேடல் வடிப்பான்கள், திறன் பொருத்தம் மற்றும் நுண்ணறிவுகள்',
      'උසස් සෙවුම් පෙරහන්, කුසලතා ගැලපීම සහ තීක්ෂ්ණ බුද්ධිය');
  String get premiumBenefit4 => _text(
      'Verified Premium badge and ad-free experience',
      'சரிபார்க்கப்பட்ட பிரீமியம் பேட்ஜ் மற்றும் விளம்பரமில்லா அனுபவம்',
      'සත්‍යාපිත ප්‍රිමියම් ලාංඡනය සහ දැන්වීම්-රහිත අත්දැකීම');
  String get premiumTermsNotice => _text(
      'Subscription automatically renews unless cancelled at least 24 hours before the end of the period.',
      'காலம் முடிவடைவதற்கு குறைந்தது 24 மணி நேரத்திற்கு முன்பே ரத்து செய்யப்படாவிட்டால் சந்தா தானாகவே புதுப்பிக்கப்படும்.',
      'කාලසීමාව අවසන් වීමට අවම වශයෙන් පැය 24කට පෙර අවලංගු නොකළහොත් දායකත්වය ස්වයංක්‍රීයව අලුත් වේ.');
  String get paymentProcessingDeferred => _text(
      'Payment provider integration is pending. Subscriptions will be enabled in a future release.',
      'கட்டண வழங்குநர் ஒருங்கிணைப்பு நிலுவையில் உள்ளது. எதிர்கால வெளியீட்டில் சந்தாக்கள் இயக்கப்படும்.',
      'ගෙවීම් සපයන්නාගේ ඒකාබද්ධතාවය අපේක්ෂිතයි. අනාගත නිකුතුවකදී දායකත්ව සක්‍රිය කෙරේ.');

  // --- SET-06: Payment History ---
  String get paymentHistoryTitle => _text('Payment History', 'கட்டண வரலாறு', 'ගෙවීම් ඉතිහාසය');
  String get paymentHistorySubtitle => _text(
      'View your past transactions and subscription payments.',
      'உங்கள் கடந்தகால பரிவர்த்தனைகள் மற்றும் சந்தா கொடுப்பனவுகளைப் பார்க்கவும்.',
      'ඔබගේ අතීත ගනුදෙනු සහ දායකත්ව ගෙවීම් බලන්න.');
  String get filterAll => _text('All', 'அனைத்தும்', 'සියල්ල');
  String get filterSubscriptions => _text('Subscriptions', 'சந்தாக்கள்', 'දායකත්ව');
  String get filterCoins => _text('Coins', 'நாணயங்கள்', 'කාසි');
  String get noPaymentHistory => _text('No Payment History', 'கட்டண வரலாறு இல்லை', 'ගෙවීම් ඉතිහාසයක් නැත');
  String get noPaymentHistoryDesc => _text(
      'You have not made any purchases yet. Your transactions will appear here.',
      'நீங்கள் இதுவரை எந்த வாங்குதல்களையும் செய்யவில்லை. உங்கள் பரிவர்த்தனைகள் இங்கே தோன்றும்.',
      'ඔබ තවමත් කිසිදු මිලදී ගැනීමක් සිදු කර නැත. ඔබේ ගනුදෙනු මෙහි දිස්වනු ඇත.');
  String get completed => _text('Completed', 'முடிந்தது', 'සම්පූර්ණයි');
  String get pending => _text('Pending', 'நிலுவையில் உள்ளது', 'අපේක්ෂිතයි');
  String get failedStatus => _text('Failed', 'தோல்வியடைந்தது', 'අසාර්ථකයි');
  String get transactionDetails => _text('Transaction Details', 'பரிவர்த்தனை விவரங்கள்', 'ගනුදෙනු විස්තර');
  String get transactionId => _text('Transaction ID', 'பரிவர்த்தனை ஐடி', 'ගනුදෙනු අංකය');
  String get paymentMethod => _text('Payment Method', 'கட்டண முறை', 'ගෙවීම් ක්‍රමය');
  String get date => _text('Date', 'தேதி', 'දිනය');
  String get amount => _text('Amount', 'தொகை', 'මුදල');
  String get status => _text('Status', 'நிலை', 'තත්ත්වය');

  // --- SET-07: Coin Wallet ---
  String get coinWalletTitle => _text('Coin Wallet', 'நாணயப் பணப்பை', 'කාසි පසුම්බිය');
  String get coinWalletSubtitle => _text(
      'Manage and use your ANDRIL coins across modules.',
      'தொகுதிகள் முழுவதும் உங்கள் ANDRIL நாணயங்களை நிர்வகிக்கவும் பயன்படுத்தவும்.',
      'මොඩියුල හරහා ඔබගේ ANDRIL කාසි කළමනාකරණය කර භාවිතා කරන්න.');
  String get currentBalance => _text('Current Balance', 'தற்போதைய இருப்பு', 'වත්මන් ශේෂය');
  String get coinsUnit => _text('Coins', 'நாணயங்கள்', 'කාසි');
  String get topUpCoins => _text('Top Up', 'டாப் அப்', 'ටොප් අප්');
  String get transferCoins => _text('Transfer', 'பரிமாற்றம்', 'මාරු කරන්න');
  String get coinPackages => _text('Coin Packages', 'நாணய தொகுப்புகள்', 'කාසි පැකේජ');
  String get buyCoins => _text('Buy Coins', 'நாணயங்களை வாங்கவும்', 'කාසි මිලදී ගන්න');
  String get transferToUser => _text('Transfer to User', 'பயனருக்கு மாற்றவும்', 'පරිශීලකයාට මාරු කරන්න');
  String get recipientUsername => _text('Recipient Username / ID', 'பெறுநர் பயனர் பெயர் / ஐடி', 'ලබන්නාගේ නම / අංකය');
  String get amountInCoins => _text('Amount (Coins)', 'தொகை (நாணயங்கள்)', 'මුදල (කාසි)');
  String get enterValidCoinAmount => _text(
      'Please enter a valid positive coin amount.',
      'சரியான நேர்மறை நாணயத் தொகையை உள்ளிடவும்.',
      'කරුණාකර වලංගු ධන කාසි ප්‍රමාණයක් ඇතුළත් කරන්න.');
  String get recipientRequired => _text(
      'Recipient username or ID is required.',
      'பெறுநரின் பயனர் பெயர் அல்லது ஐடி தேவை.',
      'ලබන්නාගේ පරිශීලක නාමය හෝ අංකය අවශ්‍ය වේ.');
  String get coinWalletDeferredNotice => _text(
      'Coin purchases and transfers are managed via verified payment integration.',
      'நாணய வாங்குதல்கள் மற்றும் பரிமாற்றங்கள் சரிபார்க்கப்பட்ட கட்டண ஒருங்கிணைப்பு மூலம் நிர்வகிக்கப்படுகின்றன.',
      'කාසි මිලදී ගැනීම් සහ මාරු කිරීම් සත්‍යාපිත ගෙවීම් ඒකාබද්ධතාවය හරහා කළමනාකරණය කෙරේ.');
  String get walletSafetyNotice => _text(
      'Coins are virtual platform tokens for feature unlocks and cannot be converted back to fiat currency.',
      'நாணயங்கள் அம்சத் திறப்புகளுக்கான மெய்நிகர் தள டோக்கன்கள் மற்றும் அவற்றை ஃபியட் நாணயமாக மாற்ற முடியாது.',
      'කාසි යනු විශේෂාංග අගුළු ඇරීම සඳහා වන අථත්‍ය වේදිකා ටෝකන වන අතර ඒවා නැවත සාමාන්‍ය මුදල් බවට පරිවර්තනය කළ නොහැක.');

  // --- SET-08: Logout Confirmation ---
  String get logoutConfirmTitle => _text('Log Out of ANDRIL?', 'ANDRIL-லிருந்து வெளியேறவா?', 'ANDRIL වෙතින් ඉවත් වන්නද?');
  String get logoutConfirmMessage => _text(
      'You will need to sign in again to access your account and module profiles.',
      'உங்கள் கணக்கு மற்றும் தொகுதி சுயவிவரங்களை அணுக மீண்டும் உள்நுழைய வேண்டும்.',
      'ඔබගේ ගිණුමට සහ මොඩියුල පැතිකඩවලට ප්‍රවේශ වීමට ඔබට නැවත පුරනය වීමට අවශ්‍ය වනු ඇත.');
  String get confirmLogout => _text('Log Out', 'வெளியேறு', 'ඉවත් වන්න');

  // --- SET-09: Delete Account ---
  String get deleteAccountTitle => _text('Delete Account', 'கணக்கை நீக்கு', 'ගිණුම මකන්න');
  String get deleteAccountSubtitle => _text(
      'Permanently delete your ANDRIL account and all module data.',
      'உங்கள் ANDRIL கணக்கு மற்றும் அனைத்து தொகுதி தரவுகளையும் நிரந்தரமாக நீக்கவும்.',
      'ඔබගේ ANDRIL ගිණුම සහ සියලුම මොඩියුල දත්ත ස්ථිරවම මකන්න.');
  String get deleteWarningHeading => _text('Danger Zone', 'ஆபத்து மண்டலம்', 'අනතුරුදායක කලාපය');
  String get deleteWarningDesc => _text(
      'Deleting your account is permanent and cannot be undone. Please read carefully before continuing:',
      'உங்கள் கணக்கை நீக்குவது நிரந்தரமானது மற்றும் அதை மீட்டெடுக்க முடியாது. தொடர்வதற்கு முன் கவனமாக படிக்கவும்:',
      'ඔබගේ ගිණුම මකා දැමීම ස්ථිර වන අතර එය ආපසු හැරවිය නොහැක. ඉදිරියට යාමට පෙර කරුණාකර ප්‍රවේශමෙන් කියවන්න:');
  String get deleteConsequence1 => _text(
      'All profile data across Learning, Hobbies, and Social will be permanently deleted.',
      'கற்றல், பொழுதுபோக்குகள் மற்றும் சமூகம் முழுவதும் உள்ள அனைத்து சுயவிவரத் தரவுகளும் நிரந்தரமாக நீக்கப்படும்.',
      'ඉගෙනීම, විනෝදාංශ සහ සමාජය පුරා ඇති සියලුම පැතිකඩ දත්ත ස්ථිරවම මකා දැමෙනු ඇත.');
  String get deleteConsequence2 => _text(
      'Active premium subscriptions and coin balances will be forfeited immediately.',
      'செயலில் உள்ள பிரீமியம் சந்தாக்கள் மற்றும் நாணய இருப்புகள் உடனடியாக பறிமுதல் செய்யப்படும்.',
      'ක්‍රියාකාරී ප්‍රිමියම් දායකත්වයන් සහ කාසි ශේෂයන් වහාම අහිමි වනු ඇත.');
  String get deleteConsequence3 => _text(
      'You will lose all connection history, chats, and saved achievements permanently.',
      'அனைத்து இணைப்பு வரலாறு, அரட்டைகள் மற்றும் சேமிக்கப்பட்ட சாதனைகளை நீங்கள் நிரந்தரமாக இழப்பீர்கள்.',
      'ඔබට සියලු සම්බන්ධතා ඉතිහාසය, කතාබස් සහ සුරකින ලද ජයග්‍රහණ ස්ථිරවම අහිමි වනු ඇත.');
  String get deleteUnderstandCheckbox => _text(
      'I understand that this action is irreversible and my data will be permanently destroyed.',
      'இந்த நடவடிக்கை மாற்ற முடியாதது மற்றும் எனது தரவு நிரந்தரமாக அழிக்கப்படும் என்பதை நான் புரிந்துகொள்கிறேன்.',
      'මෙම ක්‍රියාව ආපසු හැරවිය නොහැකි බවත් මගේ දත්ත ස්ථිරවම විනාශ වන බවත් මම තේරුම් ගනිමි.');
  String get deleteConfirmationInstruction => _text(
      'Type DELETE to confirm account deletion:',
      'கணக்கு நீக்கத்தை உறுதிப்படுத்த DELETE என தட்டச்சு செய்யவும்:',
      'ගිණුම මකා දැමීම තහවුරු කිරීමට DELETE ටයිප් කරන්න:');
  String get deletePermanentBtn => _text('Permanently Delete Account', 'கணக்கை நிரந்தரமாக நீக்கு', 'ගිණුම ස්ථිරවම මකන්න');
  String get deleteAccountDeferredNotice => _text(
      'Account deletion requires backend identity reauthentication and is safely handled in controlled updates.',
      'கணக்கு நீக்குதலுக்கு பின்தள அடையாள மறு அங்கீகாரம் தேவைப்படுகிறது மற்றும் இது கட்டுப்படுத்தப்பட்ட புதுப்பிப்புகளில் பாதுகாப்பாக கையாளப்படுகிறது.',
      'ගිණුම මකා දැමීමට පසුබිම් අනන්‍යතා ප්‍රති-සත්‍යාපනය අවශ්‍ය වන අතර එය පාලිත යාවත්කාලීන කිරීම් වලදී ආරක්ෂිතව හසුරුවනු ලැබේ.');

  // --- SET-10: Invite Friends ---
  String get inviteFriendsTitle => _text('Invite Friends', 'நண்பர்களை அழைக்கவும்', 'මිතුරන්ට ආරාධනා කරන්න');
  String get inviteFriendsSubtitle => _text(
      'Share ANDRIL with your friends and peers.',
      'ANDRIL-ஐ உங்கள் நண்பர்கள் மற்றும் சகாக்களுடன் பகிர்ந்து கொள்ளுங்கள்.',
      'ඔබගේ මිතුරන් සහ සම වයසේ මිතුරන් සමඟ ANDRIL බෙදා ගන්න.');
  String get yourReferralCode => _text('Your Referral Code', 'உங்கள் பரிந்துரை குறியீடு', 'ඔබේ යොමු කිරීමේ කේතය');
  String get copyCode => _text('Copy Code', 'குறியீட்டை நகலெடு', 'කේතය පිටපත් කරන්න');
  String get codeCopied => _text('Referral code copied to clipboard!', 'பரிந்துரை குறியீடு நகலெடுக்கப்பட்டது!', 'යොමු කිරීමේ කේතය ක්ලිප්බෝඩ් එකට පිටපත් කරන ලදී!');
  String get shareLink => _text('Share Invitation Link', 'அழைப்பு இணைப்பைப் பகிரவும்', 'ආරාධනා සබැඳිය බෙදා ගන්න');
  String get shareVia => _text('Share via...', 'வழியாக பகிரவும்...', 'හරහා බෙදා ගන්න...');
  String get linkCopied => _text('Invitation link copied to clipboard!', 'அழைப்பு இணைப்பு நகலெடுக்கப்பட்டது!', 'ආරාධනා සබැඳිය පිටපත් කරන ලදී!');
  String get howReferralsWork => _text('How It Works', 'இது எப்படி வேலை செய்கிறது', 'මෙය ක්‍රියාත්මක වන ආකාරය');
  String get referralStep1 => _text(
      '1. Share your personal invitation code with friends.',
      '1. உங்கள் தனிப்பட்ட அழைப்புக் குறியீட்டை நண்பர்களுடன் பகிர்ந்து கொள்ளுங்கள்.',
      '1. ඔබේ පෞද්ගලික ආරාධනා කේතය මිතුරන් සමඟ බෙදා ගන්න.');
  String get referralStep2 => _text(
      '2. Friends register and complete their starter profile.',
      '2. நண்பர்கள் பதிவு செய்து தங்கள் தொடக்க சுயவிவரத்தை முடிக்கிறார்கள்.',
      '2. මිතුරන් ලියාපදිංචි වී ඔවුන්ගේ ආරම්භක පැතිකඩ සම්පූර්ණ කරයි.');
  String get referralStep3 => _text(
      '3. Both of you receive platform community perks.',
      '3. நீங்கள் இருவரும் தள சமூக சலுகைகளைப் பெறுவீர்கள்.',
      '3. ඔබ දෙදෙනාටම වේදිකා ප්‍රජා වරප්‍රසාද ලැබේ.');

  // --- SET-11: About ANDRIL ---
  String get aboutTitle => _text('About ANDRIL', 'ANDRIL பற்றி', 'ANDRIL පිළිබඳව');
  String get aboutSubtitle => _text(
      'Platform information, guidelines and legal policies.',
      'தள தகவல், வழிகாட்டுதல்கள் மற்றும் சட்டக் கொள்கைகள்.',
      'වේදිකා තොරතුරු, මාර්ගෝපදේශ සහ නීතිමය ප්‍රතිපත්ති.');
  String get appTagline => _text(
      'Connect, Learn, and Socialize with purposeful community boundaries.',
      'நோக்கமுள்ள சமூக எல்லைகளுடன் இணைக்கவும், கற்றுக்கொள்ளவும், பழகவும்.',
      'අරමුණු සහිත ප්‍රජා සීමාවන් සමඟ සම්බන්ධ වන්න, ඉගෙන ගන්න සහ සමාජගත වන්න.');
  String get appVersion => _text('Version 1.0.0 (Release 2026.11)', 'பதிப்பு 1.0.0 (வெளியீடு 2026.11)', 'අනුවාදය 1.0.0 (නිකුතුව 2026.11)');
  String get legalAndPolicies => _text('Legal & Policies', 'சட்டம் மற்றும் கொள்கைகள்', 'නීතිමය සහ ප්‍රතිපත්ති');
  String get termsOfService => _text('Terms of Service', 'சேவை விதிமுறைகள்', 'සේවා කොන්දේසි');
  String get privacyPolicyDoc => _text('Privacy Policy', 'தனியுரிமைக் கொள்கை', 'පෞද්ගලිකත්ව ප්‍රතිපත්තිය');
  String get communityGuidelines => _text('Community Guidelines', 'சமூக வழிகாட்டுதல்கள்', 'ප්‍රජා මාර්ගෝපදේශ');
  String get openSourceLicenses => _text('Open Source Licenses', 'திறந்த மூல உரிமங்கள்', 'විවෘත මූලාශ්‍ර බලපත්‍ර');
  String get supportAndFeedback => _text('Support & Feedback', 'ஆதரவு மற்றும் கருத்து', 'සහාය සහ ප්‍රතිපෝෂණ');
  String get helpCenter => _text('Help Center & FAQs', 'உதவி மையம் மற்றும் அடிக்கடி கேட்கப்படும் கேள்விகள்', 'උදවු මධ්‍යස්ථානය සහ නිතර අසන ප්‍රශ්න');
  String get contactSupport => _text('Contact Support', 'ஆதரவைத் தொடர்பு கொள்ளவும்', 'සහාය අමතන්න');
  String get copyrightNotice => _text(
      '© 2026 ANDRIL Platform. All rights reserved.',
      '© 2026 ANDRIL தளம். அனைத்து உரிமைகளும் பாதுகாக்கப்பட்டவை.',
      '© 2026 ANDRIL වේදිකාව. සියලුම හිමිකම් ඇවිරිණි.');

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
