import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_gu.dart';
import 'app_localizations_hi.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'gen/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('gu'),
    Locale('hi'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'Gir Puzzle'**
  String get appTitle;

  /// No description provided for @tourismBrand.
  ///
  /// In en, this message translates to:
  /// **'Gujarat Tourism · Sasan Gir'**
  String get tourismBrand;

  /// No description provided for @brandTop.
  ///
  /// In en, this message translates to:
  /// **'Gujarat'**
  String get brandTop;

  /// No description provided for @brandBottom.
  ///
  /// In en, this message translates to:
  /// **'Tourism'**
  String get brandBottom;

  /// No description provided for @locationLine.
  ///
  /// In en, this message translates to:
  /// **'Sasan Gir, India'**
  String get locationLine;

  /// No description provided for @tagline.
  ///
  /// In en, this message translates to:
  /// **'Discover the wild. Solve the adventure.'**
  String get tagline;

  /// No description provided for @startExploring.
  ///
  /// In en, this message translates to:
  /// **'Start Exploring'**
  String get startExploring;

  /// No description provided for @chooseGame.
  ///
  /// In en, this message translates to:
  /// **'Choose a Game'**
  String get chooseGame;

  /// No description provided for @catPicture.
  ///
  /// In en, this message translates to:
  /// **'Picture Adventures'**
  String get catPicture;

  /// No description provided for @catWildlife.
  ///
  /// In en, this message translates to:
  /// **'Wildlife Discoveries'**
  String get catWildlife;

  /// No description provided for @catCreative.
  ///
  /// In en, this message translates to:
  /// **'Creative Challenges'**
  String get catCreative;

  /// No description provided for @playNow.
  ///
  /// In en, this message translates to:
  /// **'Play'**
  String get playNow;

  /// No description provided for @back.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get back;

  /// No description provided for @home.
  ///
  /// In en, this message translates to:
  /// **'Games'**
  String get home;

  /// No description provided for @restart.
  ///
  /// In en, this message translates to:
  /// **'Restart'**
  String get restart;

  /// No description provided for @hint.
  ///
  /// In en, this message translates to:
  /// **'Peek'**
  String get hint;

  /// No description provided for @hintHold.
  ///
  /// In en, this message translates to:
  /// **'Hold to peek'**
  String get hintHold;

  /// No description provided for @hintShown.
  ///
  /// In en, this message translates to:
  /// **'Hint'**
  String get hintShown;

  /// No description provided for @nextPuzzle.
  ///
  /// In en, this message translates to:
  /// **'Next puzzle'**
  String get nextPuzzle;

  /// No description provided for @moves.
  ///
  /// In en, this message translates to:
  /// **'Moves'**
  String get moves;

  /// No description provided for @time.
  ///
  /// In en, this message translates to:
  /// **'Time'**
  String get time;

  /// No description provided for @progress.
  ///
  /// In en, this message translates to:
  /// **'Progress'**
  String get progress;

  /// No description provided for @pieces.
  ///
  /// In en, this message translates to:
  /// **'pieces'**
  String get pieces;

  /// No description provided for @picture.
  ///
  /// In en, this message translates to:
  /// **'Picture'**
  String get picture;

  /// No description provided for @setup.
  ///
  /// In en, this message translates to:
  /// **'Picture & level'**
  String get setup;

  /// No description provided for @pickPicture.
  ///
  /// In en, this message translates to:
  /// **'Pick a picture'**
  String get pickPicture;

  /// No description provided for @pickLevel.
  ///
  /// In en, this message translates to:
  /// **'Pick a level'**
  String get pickLevel;

  /// No description provided for @morePieces.
  ///
  /// In en, this message translates to:
  /// **'More piece counts'**
  String get morePieces;

  /// No description provided for @apply.
  ///
  /// In en, this message translates to:
  /// **'Play'**
  String get apply;

  /// No description provided for @close.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get close;

  /// No description provided for @diffBeginner.
  ///
  /// In en, this message translates to:
  /// **'Beginner'**
  String get diffBeginner;

  /// No description provided for @diffEasy.
  ///
  /// In en, this message translates to:
  /// **'Easy'**
  String get diffEasy;

  /// No description provided for @diffMedium.
  ///
  /// In en, this message translates to:
  /// **'Medium'**
  String get diffMedium;

  /// No description provided for @diffAdvanced.
  ///
  /// In en, this message translates to:
  /// **'Advanced'**
  String get diffAdvanced;

  /// No description provided for @diffExpert.
  ///
  /// In en, this message translates to:
  /// **'Expert'**
  String get diffExpert;

  /// No description provided for @settings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settings;

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @sound.
  ///
  /// In en, this message translates to:
  /// **'Sound'**
  String get sound;

  /// No description provided for @soundOn.
  ///
  /// In en, this message translates to:
  /// **'On'**
  String get soundOn;

  /// No description provided for @soundOff.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get soundOff;

  /// No description provided for @conservationTitle.
  ///
  /// In en, this message translates to:
  /// **'Protecting Gir'**
  String get conservationTitle;

  /// No description provided for @conservationBody.
  ///
  /// In en, this message translates to:
  /// **'Gir National Park and Wildlife Sanctuary is the only natural home of the Asiatic lion. Keep a safe distance from animals and keep the forest clean.'**
  String get conservationBody;

  /// No description provided for @idleWarning.
  ///
  /// In en, this message translates to:
  /// **'Still exploring Gir? Touch anywhere to stay · {seconds}s'**
  String idleWarning(int seconds);

  /// No description provided for @wellDone.
  ///
  /// In en, this message translates to:
  /// **'Well done, explorer!'**
  String get wellDone;

  /// No description provided for @didYouKnow.
  ///
  /// In en, this message translates to:
  /// **'Did you know?'**
  String get didYouKnow;

  /// No description provided for @playAgain.
  ///
  /// In en, this message translates to:
  /// **'Play again'**
  String get playAgain;

  /// No description provided for @backToGames.
  ///
  /// In en, this message translates to:
  /// **'Back to games'**
  String get backToGames;

  /// No description provided for @rotate.
  ///
  /// In en, this message translates to:
  /// **'Turn'**
  String get rotate;

  /// No description provided for @flip.
  ///
  /// In en, this message translates to:
  /// **'Flip'**
  String get flip;

  /// No description provided for @tapToRotate.
  ///
  /// In en, this message translates to:
  /// **'Tap a piece to turn it'**
  String get tapToRotate;

  /// No description provided for @page.
  ///
  /// In en, this message translates to:
  /// **'Page'**
  String get page;

  /// No description provided for @previous.
  ///
  /// In en, this message translates to:
  /// **'Previous'**
  String get previous;

  /// No description provided for @nextPage.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get nextPage;

  /// No description provided for @loading.
  ///
  /// In en, this message translates to:
  /// **'Loading…'**
  String get loading;

  /// No description provided for @boardA.
  ///
  /// In en, this message translates to:
  /// **'Picture A'**
  String get boardA;

  /// No description provided for @boardB.
  ///
  /// In en, this message translates to:
  /// **'Picture B'**
  String get boardB;

  /// No description provided for @trackFact.
  ///
  /// In en, this message translates to:
  /// **'Tracking tip'**
  String get trackFact;

  /// No description provided for @habWoodland.
  ///
  /// In en, this message translates to:
  /// **'Dry deciduous woodland'**
  String get habWoodland;

  /// No description provided for @habGrassland.
  ///
  /// In en, this message translates to:
  /// **'Grassland'**
  String get habGrassland;

  /// No description provided for @habScrub.
  ///
  /// In en, this message translates to:
  /// **'Scrubland'**
  String get habScrub;

  /// No description provided for @habRocky.
  ///
  /// In en, this message translates to:
  /// **'Rocky hills'**
  String get habRocky;

  /// No description provided for @habWater.
  ///
  /// In en, this message translates to:
  /// **'Water body'**
  String get habWater;

  /// No description provided for @zoneSky.
  ///
  /// In en, this message translates to:
  /// **'Sky'**
  String get zoneSky;

  /// No description provided for @forestReady.
  ///
  /// In en, this message translates to:
  /// **'Your Gir forest is alive!'**
  String get forestReady;

  /// No description provided for @tangramPieces.
  ///
  /// In en, this message translates to:
  /// **'Shapes'**
  String get tangramPieces;

  /// No description provided for @scene.
  ///
  /// In en, this message translates to:
  /// **'Scene'**
  String get scene;

  /// No description provided for @game1Title.
  ///
  /// In en, this message translates to:
  /// **'Classic Jigsaw'**
  String get game1Title;

  /// No description provided for @game1How.
  ///
  /// In en, this message translates to:
  /// **'Drag each piece onto the board. It snaps when close!'**
  String get game1How;

  /// No description provided for @game2Title.
  ///
  /// In en, this message translates to:
  /// **'Tile Swap'**
  String get game2Title;

  /// No description provided for @game2How.
  ///
  /// In en, this message translates to:
  /// **'Drag a tile onto another to swap them.'**
  String get game2How;

  /// No description provided for @game3Title.
  ///
  /// In en, this message translates to:
  /// **'Strip Puzzle'**
  String get game3Title;

  /// No description provided for @game3How.
  ///
  /// In en, this message translates to:
  /// **'Drag the strips into the right order.'**
  String get game3How;

  /// No description provided for @game4Title.
  ///
  /// In en, this message translates to:
  /// **'Rotate & Arrange'**
  String get game4Title;

  /// No description provided for @game4How.
  ///
  /// In en, this message translates to:
  /// **'Drag tiles to place them. Tap a tile to turn it.'**
  String get game4How;

  /// No description provided for @game5Title.
  ///
  /// In en, this message translates to:
  /// **'Missing Pieces'**
  String get game5Title;

  /// No description provided for @game5How.
  ///
  /// In en, this message translates to:
  /// **'Drag the right pieces into the empty holes. Watch out for look-alikes!'**
  String get game5How;

  /// No description provided for @game6Title.
  ///
  /// In en, this message translates to:
  /// **'Wildlife Tangram'**
  String get game6Title;

  /// No description provided for @game6How.
  ///
  /// In en, this message translates to:
  /// **'Drag the shapes into the outline. Tap a shape to turn it.'**
  String get game6How;

  /// No description provided for @game7Title.
  ///
  /// In en, this message translates to:
  /// **'Double Trouble'**
  String get game7Title;

  /// No description provided for @game7How.
  ///
  /// In en, this message translates to:
  /// **'Two pictures share one tray. Put every piece on the right picture.'**
  String get game7How;

  /// No description provided for @game8Title.
  ///
  /// In en, this message translates to:
  /// **'Match the Shadow'**
  String get game8Title;

  /// No description provided for @game8How.
  ///
  /// In en, this message translates to:
  /// **'Drag each animal onto its shadow.'**
  String get game8How;

  /// No description provided for @game9Title.
  ///
  /// In en, this message translates to:
  /// **'Track the Footprints'**
  String get game9Title;

  /// No description provided for @game9How.
  ///
  /// In en, this message translates to:
  /// **'Drag each footprint to the animal that made it.'**
  String get game9How;

  /// No description provided for @game10Title.
  ///
  /// In en, this message translates to:
  /// **'Find My Home'**
  String get game10Title;

  /// No description provided for @game10How.
  ///
  /// In en, this message translates to:
  /// **'Drag each animal to a place where it lives.'**
  String get game10How;

  /// No description provided for @game11Title.
  ///
  /// In en, this message translates to:
  /// **'Build the Animal'**
  String get game11Title;

  /// No description provided for @game11How.
  ///
  /// In en, this message translates to:
  /// **'Drag the pieces onto the outline to build the animal.'**
  String get game11How;

  /// No description provided for @game12Title.
  ///
  /// In en, this message translates to:
  /// **'Feeding Time'**
  String get game12Title;

  /// No description provided for @game12How.
  ///
  /// In en, this message translates to:
  /// **'Drag each food to an animal that eats it.'**
  String get game12How;

  /// No description provided for @game13Title.
  ///
  /// In en, this message translates to:
  /// **'Know My Name'**
  String get game13Title;

  /// No description provided for @game13How.
  ///
  /// In en, this message translates to:
  /// **'Drag each name onto the right animal.'**
  String get game13How;

  /// No description provided for @game14Title.
  ///
  /// In en, this message translates to:
  /// **'Build the Gir Forest'**
  String get game14Title;

  /// No description provided for @game14How.
  ///
  /// In en, this message translates to:
  /// **'Drag each animal to where it lives in the forest.'**
  String get game14How;

  /// No description provided for @comingSoon.
  ///
  /// In en, this message translates to:
  /// **'Coming soon'**
  String get comingSoon;

  /// No description provided for @comingSoonBody.
  ///
  /// In en, this message translates to:
  /// **'The watercolour paintings for this game are still being made.'**
  String get comingSoonBody;

  /// No description provided for @leaveTitle.
  ///
  /// In en, this message translates to:
  /// **'Leave this game?'**
  String get leaveTitle;

  /// No description provided for @leaveBody.
  ///
  /// In en, this message translates to:
  /// **'You are playing right now. If you go back, your progress will be lost.'**
  String get leaveBody;

  /// No description provided for @keepPlaying.
  ///
  /// In en, this message translates to:
  /// **'Keep playing'**
  String get keepPlaying;

  /// No description provided for @leaveGame.
  ///
  /// In en, this message translates to:
  /// **'Leave game'**
  String get leaveGame;

  /// No description provided for @filterTitle.
  ///
  /// In en, this message translates to:
  /// **'Filter games'**
  String get filterTitle;

  /// No description provided for @allGames.
  ///
  /// In en, this message translates to:
  /// **'All games'**
  String get allGames;

  /// No description provided for @viewDeck.
  ///
  /// In en, this message translates to:
  /// **'Card view'**
  String get viewDeck;

  /// No description provided for @viewList.
  ///
  /// In en, this message translates to:
  /// **'List view'**
  String get viewList;

  /// No description provided for @viewTile.
  ///
  /// In en, this message translates to:
  /// **'Tile view'**
  String get viewTile;

  /// No description provided for @finishHint.
  ///
  /// In en, this message translates to:
  /// **'Now head to the next part of the exhibition.'**
  String get finishHint;

  /// No description provided for @done.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get done;

  /// No description provided for @returningIn.
  ///
  /// In en, this message translates to:
  /// **'Back to the games in {seconds}s'**
  String returningIn(int seconds);

  /// No description provided for @replay.
  ///
  /// In en, this message translates to:
  /// **'Play again'**
  String get replay;

  /// No description provided for @timeUpTitle.
  ///
  /// In en, this message translates to:
  /// **'Time\'s up'**
  String get timeUpTitle;

  /// No description provided for @timeUpHint.
  ///
  /// In en, this message translates to:
  /// **'Let\'s try another game.'**
  String get timeUpHint;

  /// No description provided for @newPuzzleTitle.
  ///
  /// In en, this message translates to:
  /// **'Start a new puzzle?'**
  String get newPuzzleTitle;

  /// No description provided for @newPuzzleBody.
  ///
  /// In en, this message translates to:
  /// **'Your progress in this puzzle will not be saved.'**
  String get newPuzzleBody;

  /// No description provided for @startNew.
  ///
  /// In en, this message translates to:
  /// **'Start new'**
  String get startNew;

  /// No description provided for @allDone.
  ///
  /// In en, this message translates to:
  /// **'All done!'**
  String get allDone;

  /// No description provided for @effects.
  ///
  /// In en, this message translates to:
  /// **'Display effects'**
  String get effects;

  /// No description provided for @effectsFull.
  ///
  /// In en, this message translates to:
  /// **'Full'**
  String get effectsFull;

  /// No description provided for @effectsLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get effectsLight;

  /// No description provided for @pinTitle.
  ///
  /// In en, this message translates to:
  /// **'Enter code'**
  String get pinTitle;

  /// No description provided for @pinHint.
  ///
  /// In en, this message translates to:
  /// **'Enter the 6-digit code to change this.'**
  String get pinHint;

  /// No description provided for @pinWrong.
  ///
  /// In en, this message translates to:
  /// **'Wrong code, try again'**
  String get pinWrong;

  /// No description provided for @rotateHelpTitle.
  ///
  /// In en, this message translates to:
  /// **'How to play'**
  String get rotateHelpTitle;

  /// No description provided for @rotateHelpBody.
  ///
  /// In en, this message translates to:
  /// **'Tap a square to turn it.\nTurn every square until the picture looks right. You can also drag a square to swap it with another.'**
  String get rotateHelpBody;

  /// No description provided for @gotIt.
  ///
  /// In en, this message translates to:
  /// **'Got it'**
  String get gotIt;

  /// No description provided for @exitApp.
  ///
  /// In en, this message translates to:
  /// **'Exit app'**
  String get exitApp;

  /// No description provided for @removeLock.
  ///
  /// In en, this message translates to:
  /// **'Remove kiosk lock'**
  String get removeLock;

  /// No description provided for @gameResting.
  ///
  /// In en, this message translates to:
  /// **'This game is taking a short rest. Please try another one.'**
  String get gameResting;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'gu', 'hi'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'gu':
      return AppLocalizationsGu();
    case 'hi':
      return AppLocalizationsHi();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
