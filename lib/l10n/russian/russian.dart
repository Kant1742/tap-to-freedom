import 'events.dart';
import 'family.dart';
import 'interface.dart';
import 'jobs.dart';
import 'life_story.dart';
import 'screens.dart';
import 'story.dart';

/// Every Russian text, by its English one.
const Map<String, String> russianTexts = {
  ...russianInterface,
  ...russianStory,
  ...russianJobs,
  ...russianEvents,
  ...russianFamily,
  ...russianScreens,
  ...russianLifeStory,
};
