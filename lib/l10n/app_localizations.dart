import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class AppLocalizations {
  final Locale locale;
  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  AppLocalizations(this.locale);

  static const _supportedLocales = [
    Locale('fr'),
    Locale('en'),
  ];

  static List<Locale> get supportedLocales => _supportedLocales;

  static const _localizationsDelegate = _AppLocalizationsDelegate();
  static LocalizationsDelegate<AppLocalizations> get delegate =>
      _localizationsDelegate;

  late Map<String, String> _strings;

  Future<bool> load() async {
    final rawString = await rootBundle.loadString(
      'lib/l10n/app_${locale.languageCode}.arb',
    );
    final jsonMap = jsonDecode(rawString) as Map<String, dynamic>;
    _strings = jsonMap.map((key, value) => MapEntry(key, value.toString()));
    return true;
  }

  String translate(String key) {
    return _strings[key] ?? key;
  }

  // App Info
  String get appName => translate('appName');
  String get appTagline => translate('appTagline');
  String get welcome => translate('welcome');
  String get getStarted => translate('getStarted');
  String get adminAccess => translate('adminAccess');

  // Auth
  String get login => translate('login');
  String get loginSubtitle => translate('loginSubtitle');
  String get email => translate('email');
  String get emailHint => translate('emailHint');
  String get emailRequired => translate('emailRequired');
  String get emailInvalid => translate('emailInvalid');
  String get password => translate('password');
  String get passwordHint => translate('passwordHint');
  String get passwordRequired => translate('passwordRequired');
  String get passwordMinLength => translate('passwordMinLength');
  String get passwordForgot => translate('passwordForgot');
  String get loginButton => translate('loginButton');
  String get createAccount => translate('createAccount');
  String get createAccountButton => translate('createAccountButton');
  String get alreadyHaveAccount => translate('alreadyHaveAccount');
  String get signupTitle => translate('signupTitle');
  String get signupSubtitle => translate('signupSubtitle');
  String get fullName => translate('fullName');
  String get fullNameHint => translate('fullNameHint');
  String get fullNameRequired => translate('fullNameRequired');
  String get fullNameMinLength => translate('fullNameMinLength');
  String get phone => translate('phone');
  String get phoneHint => translate('phoneHint');
  String get phoneRequired => translate('phoneRequired');
  String get phoneInvalid => translate('phoneInvalid');
  String get confirmPassword => translate('confirmPassword');
  String get confirmPasswordHint => translate('confirmPasswordHint');
  String get confirmPasswordRequired => translate('confirmPasswordRequired');
  String get passwordsNotMatch => translate('passwordsNotMatch');
  String get accountCreated => translate('accountCreated');
  String get adminMode => translate('adminMode');
  String get adminSignup => translate('adminSignup');
  String get resetPasswordSent => translate('resetPasswordSent');
  String get resetPasswordError => translate('resetPasswordError');
  String get enterEmailForReset => translate('enterEmailForReset');

  // Navigation
  String get home => translate('home');
  String get map => translate('map');
  String get trainings => translate('trainings');
  String get equipment => translate('equipment');
  String get profile => translate('profile');
  String get admin => translate('admin');

  // Home
  String get hello => translate('hello');
  String get user => translate('user');
  String get searchOpportunity => translate('searchOpportunity');
  String get trends => translate('trends');
  String get viewAll => translate('viewAll');
  String get quickAccess => translate('quickAccess');
  String get opportunityMap => translate('opportunityMap');
  String get viewAllOffersOnMap => translate('viewAllOffersOnMap');
  String get agriculturalJobs => translate('agriculturalJobs');
  String get browseJobOffers => translate('browseJobOffers');
  String get miniTrainings => translate('miniTrainings');
  String get developYourSkills => translate('developYourSkills');
  String get sharedEquipment => translate('sharedEquipment');
  String get rentOrLoanEquipment => translate('rentOrLoanEquipment');
  String get buyMarketProducts => translate('buyMarketProducts');

  // Profile
  String get loginToViewProfile => translate('loginToViewProfile');
  String get profileUpdated => translate('profileUpdated');
  String get photoUrl => translate('photoUrl');
  String get administrator => translate('administrator');
  String get farmer => translate('farmer');
  String get saveChanges => translate('saveChanges');
  String get security => translate('security');
  String get helpFaq => translate('helpFaq');
  String get localStorageOnly => translate('localStorageOnly');
  String get imageNotUploaded => translate('imageNotUploaded');
  String get fileNotUploaded => translate('fileNotUploaded');
  String get uploadError => translate('uploadError');
  String get imageUploaded => translate('imageUploaded');
  String get googleFormLink => translate('googleFormLink');
  String get fillApplicationForm => translate('fillApplicationForm');

  // Help
  String get howCanWeHelp => translate('howCanWeHelp');
  String get faqDescription => translate('faqDescription');
  String get otherQuestion => translate('otherQuestion');
  String get describeProblem => translate('describeProblem');
  String get sendToSupport => translate('sendToSupport');
  String get cannotOpenEmailApp => translate('cannotOpenEmailApp');

  // Settings
  String get authentication => translate('authentication');
  String get twoFactorAuth => translate('twoFactorAuth');
  String get biometricLogin => translate('biometricLogin');
  String get changePassword => translate('changePassword');
  String get activeSessions => translate('activeSessions');
  String get comingSoon => translate('comingSoon');
  String get permissions => translate('permissions');
  String get locationAccess => translate('locationAccess');
  String get cameraAccess => translate('cameraAccess');
  String get contactAdminReset => translate('contactAdminReset');
  String get settingsSaved => translate('settingsSaved');
  String get languageRegion => translate('languageRegion');
  String get languageSet => translate('languageSet');
  String get alerts => translate('alerts');
  String get newJobOffers => translate('newJobOffers');
  String get upcomingTrainings => translate('upcomingTrainings');
  String get equipmentAvailability => translate('equipmentAvailability');
  String get system => translate('system');
  String get pushNotifications => translate('pushNotifications');
  String get emailMarketing => translate('emailMarketing');

  // Stats Banner
  String get statsBannerSessions => translate('statsBannerSessions');
  String get statsBannerRegistered => translate('statsBannerRegistered');
  String get statsBannerCertified => translate('statsBannerCertified');
  String get programsAvailable => translate('programsAvailable');
  String get statsBannerTools => translate('statsBannerTools');
  String get statsBannerZones => translate('statsBannerZones');
  String get statsBannerCost => translate('statsBannerCost');
  String get equipmentAvailable => translate('equipmentAvailable');
  String get searchTraining => translate('searchTraining');
  String get searchEquipment => translate('searchEquipment');

  // Map
  String get all => translate('all');
  String get offers => translate('offers');
  String get selectOpportunity => translate('selectOpportunity');
  String get locateFailed => translate('locateFailed');

  // Form
  String get newOpportunity => translate('newOpportunity');
  String get editOpportunity => translate('editOpportunity');
  String get latitude => translate('latitude');
  String get longitude => translate('longitude');
  String get iconEmoji => translate('iconEmoji');
  String get title => translate('title');
  String get organization => translate('organization');
  String get salaryBudget => translate('salaryBudget');
  String get mediaDocuments => translate('mediaDocuments');
  String get imageLink => translate('imageLink');
  String get videoLink => translate('videoLink');
  String get pdfLink => translate('pdfLink');
  String get pptLink => translate('pptLink');
  String get save => translate('save');
  String get required => translate('required');
  String get uploadFile => translate('uploadFile');
  String get latitudeHint => translate('latitudeHint');
  String get longitudeHint => translate('longitudeHint');
  String get iconHint => translate('iconHint');

  // Opportunities
  String get apply => translate('apply');
  String get applySuccess => translate('applySuccess');
  String get applyError => translate('applyError');
  String get loginToApply => translate('loginToApply');
  String get loginToFavorites => translate('loginToFavorites');
  String get opportunityDetails => translate('opportunityDetails');
  String get location => translate('location');
  String get salary => translate('salary');
  String get type => translate('type');
  String get contactDirect => translate('contactDirect');
  String get call => translate('call');
  String get whatsapp => translate('whatsapp');
  String get description => translate('description');
  String get requirements => translate('requirements');
  String get skills => translate('skills');
  String get illustrativeImage => translate('illustrativeImage');
  String get documentsTutorials => translate('documentsTutorials');
  String get watchVideo => translate('watchVideo');
  String get openPdf => translate('openPdf');
  String get viewPresentation => translate('viewPresentation');

  // Courses & trainings
  String get course => translate('course');
  String get courseEnrollFree => translate('courseEnrollFree');
  String get courseStart => translate('courseStart');
  String get courseContinue => translate('courseContinue');
  String get courseCompleted => translate('courseCompleted');
  String get certificateDownload => translate('certificateDownload');
  String get certificateNumber => translate('certificateNumber');
  String get congratulations => translate('congratulations');
  String get congratulationsBody => translate('congratulationsBody');

  // Notifications
  String get myNotifications => translate('myNotifications');
  String get myCertificates => translate('myCertificates');
  String get cart => translate('cart');
  String get cartEmpty => translate('cartEmpty');
  String get addToCart => translate('addToCart');
  String get addedToCart => translate('addedToCart');
  String get checkout => translate('checkout');
  String get myOrders => translate('myOrders');
  String get noOrders => translate('noOrders');
  String get orderConfirmed => translate('orderConfirmed');
  String get items => translate('items');
  String get days => translate('days');
  String get rentalDuration => translate('rentalDuration');
  String get allCities => translate('allCities');
  String get last7Days => translate('last7Days');
  String get last30Days => translate('last30Days');
  String get published => translate('published');
  String get pendingValidation => translate('pendingValidation');
  String get approve => translate('approve');
  String get publicationStatus => translate('publicationStatus');
  String get markAllRead => translate('markAllRead');
  String get noNotifications => translate('noNotifications');
  String get unreadNotifications => translate('unreadNotifications');

  // Profile & Settings
  String get editProfile => translate('editProfile');
  String get settings => translate('settings');
  String get help => translate('help');
  String get logout => translate('logout');
  String get darkMode => translate('darkMode');
  String get notifications => translate('notifications');
  String get language => translate('language');
  String get french => translate('french');
  String get english => translate('english');
  String get offlineMode => translate('offlineMode');
  String get cacheStats => translate('cacheStats');
  String get clearCache => translate('clearCache');

  // Common
  String get search => translate('search');
  String get filter => translate('filter');
  String get sortBy => translate('sortBy');
  String get noResults => translate('noResults');
  String get loading => translate('loading');
  String get error => translate('error');
  String get retry => translate('retry');

  // Error Messages
  String get networkError => translate('networkError');
  String get emailAlreadyInUse => translate('emailAlreadyInUse');
  String get weakPassword => translate('weakPassword');
  String get userNotFound => translate('userNotFound');
  String get wrongPassword => translate('wrongPassword');
  String get accountDisabled => translate('accountDisabled');

  // Status
  String get opportunities => translate('opportunities');
  String get myApplications => translate('myApplications');
  String get favorites => translate('favorites');
  String get pending => translate('pending');
  String get approved => translate('approved');
  String get rejected => translate('rejected');

  // Opportunity Types
  String get employment => translate('employment');
  String get training => translate('training');
  String get material => translate('material');

  // Legal
  String get faq => translate('faq');
  String get privacyPolicy => translate('privacyPolicy');
  String get termsOfService => translate('termsOfService');
  String get contactSupport => translate('contactSupport');
  String get version => translate('version');

  // Payments & pricing rules
  String get price => translate('price');
  String get free => translate('free');
  String get registerFree => translate('registerFree');
  String get materialMode => translate('materialMode');
  String get buy => translate('buy');
  String get rent => translate('rent');
  String get both => translate('both');
  String get pay => translate('pay');
  String get payment => translate('payment');
  String get orangeMoney => translate('orangeMoney');
  String get moovMoney => translate('moovMoney');
  String get card => translate('card');
  String get paymentPhone => translate('paymentPhone');
  String get paymentPhoneHint => translate('paymentPhoneHint');
  String get paymentMethod => translate('paymentMethod');
  String get paymentDemoNotice => translate('paymentDemoNotice');
  String get paymentLiveNotice => translate('paymentLiveNotice');
  String get paymentSuccess => translate('paymentSuccess');
  String get paymentError => translate('paymentError');
  String get paymentReference => translate('paymentReference');
  String get paymentStatus => translate('paymentStatus');
  String get completed => translate('completed');
  String get processing => translate('processing');
  String get failed => translate('failed');
  String get myPayments => translate('myPayments');
  String get adminPayments => translate('adminPayments');
  String get noPayments => translate('noPayments');
  String get loginToPay => translate('loginToPay');
  String get openPaymentPage => translate('openPaymentPage');
  String get priceAdminFixed => translate('priceAdminFixed');
  String get freeAnnouncement => translate('freeAnnouncement');
  String get cardNoData => translate('cardNoData');
  String get amount => translate('amount');

  // Market, premium formations and voice input
  String get market => translate('market');
  String get quantity => translate('quantity');
  String get stock => translate('stock');
  String get availableStock => translate('availableStock');
  String get outOfStock => translate('outOfStock');
  String get priceUnavailable => translate('priceUnavailable');
  String get total => translate('total');
  String get wave => translate('wave');
  String get productImages => translate('productImages');
  String get addImage => translate('addImage');
  String get premiumFormations => translate('premiumFormations');
  String get premiumFormationsSubtitle => translate('premiumFormationsSubtitle');
  String get noPremiumFormations => translate('noPremiumFormations');
  String get freePreview => translate('freePreview');
  String get pdfSummary => translate('pdfSummary');
  String get buyPdfAccess => translate('buyPdfAccess');
  String get buyVideoAccess => translate('buyVideoAccess');
  String get firstVideoFree => translate('firstVideoFree');
  String get lockedContent => translate('lockedContent');
  String get unlockedContent => translate('unlockedContent');
  String get accessGranted => translate('accessGranted');
  String get alreadyPurchased => translate('alreadyPurchased');
  String get content => translate('content');
  String get format => translate('format');
  String get pdfFormat => translate('pdfFormat');
  String get videoFormat => translate('videoFormat');
  String get coverImage => translate('coverImage');
  String get videos => translate('videos');
  String get addVideo => translate('addVideo');
  String get editVideo => translate('editVideo');
  String get videoTitle => translate('videoTitle');
  String get videoDescription => translate('videoDescription');
  String get uploadVideo => translate('uploadVideo');
  String get pricePdfAccess => translate('pricePdfAccess');
  String get priceVideoAccess => translate('priceVideoAccess');
  String get purchaseAccess => translate('purchaseAccess');
  String get contentLockedHint => translate('contentLockedHint');
  String get voiceInput => translate('voiceInput');
  String get listening => translate('listening');
  String get voiceUnavailable => translate('voiceUnavailable');
  String get microphonePermission => translate('microphonePermission');
  String get stopListening => translate('stopListening');
  String get speakNow => translate('speakNow');
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) {
    return ['fr', 'en'].contains(locale.languageCode);
  }

  @override
  Future<AppLocalizations> load(Locale locale) async {
    final localizations = AppLocalizations(locale);
    await localizations.load();
    return localizations;
  }

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}
