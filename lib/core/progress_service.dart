import '../quiz/quiz_module.dart';
import '../video_lessons/progress_store.dart';
import 'progress_preferences.dart';

class LearningProgress {
  final FinoraProgress quiz;
  final int videos;
  final int lastFeature;
  final int reelQuizzes;
  const LearningProgress(this.quiz, this.videos, this.lastFeature, this.reelQuizzes);

  static Future<LearningProgress> load() async {
    final prefs = await ProgressPreferences.getInstance();
    final completed = await ProgressStore.loadCompleted();
    final scores = await ProgressStore.loadScores();
    final last = prefs.getInt('finora_last_feature');
    return LearningProgress(await FinoraProgress.load(), completed.length,
      last == 3 ? 3 : last == 2 ? 2 : 1, scores.length);
  }

  static Future<void> remember(int feature) async {
    final prefs = await ProgressPreferences.getInstance();
    await prefs.setInt('finora_last_feature', feature);
  }
}
