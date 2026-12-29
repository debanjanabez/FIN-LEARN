import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_application_1/core/progress_preferences.dart';
import 'package:flutter_application_1/core/progress_service.dart';
import 'package:flutter_application_1/quiz/quiz_module.dart';
import 'package:flutter_application_1/video_lessons/progress_store.dart';
import 'package:flutter_application_1/video_lessons/models.dart' as reels;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    ProgressPreferences.selectUser(null);
  });
  tearDown(() => ProgressPreferences.selectUser(null));

  test('Six original categories each contain fifteen valid questions', () {
    expect(quizData.length, 6);
    for (final bank in quizData.values) {
      expect(bank.length, 15);
      for (final question in bank) {
        expect(question.options.length, 4);
        expect(question.answer, inInclusiveRange(0, 3));
      }
    }
  });

  test('Awarded quiz XP, category XP and same-day streak persist', () async {
    final p = await FinoraProgress.load();
    p.recordQuiz('Budgeting', 105, 5, 5);
    p.recordQuiz('Saving', 50, 3, 5);
    await p.save();
    final loaded = await FinoraProgress.load();
    expect(loaded.xp, 155);
    expect(loaded.quizzes, 2);
    expect(loaded.streak, 1);
    expect(loaded.currentStreak, 1);
    expect(loaded.xpFor('Budgeting'), 105);
    expect(loaded.levelFor('Budgeting'), 2);
    expect(loaded.xpFor('Saving'), 50);
    expect(loaded.unlockedBadges, contains('First Quiz'));
  });

  test('Video progress is idempotent and reel quiz keeps best score', () async {
    await ProgressStore.markCompleted('first');
    await ProgressStore.markCompleted('first');
    await ProgressStore.saveScore('quiz_1', 5, 7);
    await ProgressStore.saveScore('quiz_1', 2, 7);
    final p = await LearningProgress.load();
    expect(p.videos, 1);
    expect(p.reelQuizzes, 1);
    expect((await ProgressStore.loadScores())['quiz_1']['score'], 5);
    expect(p.quiz.xp, 0); // No new XP for reels.
  });

  test('Account-scoped progress cannot overwrite demo or another user', () async {
    final demo = await FinoraProgress.load();
    demo.recordQuiz('Saving', 75, 4, 5);
    await demo.save();
    ProgressPreferences.selectUser('user_a');
    final a = await FinoraProgress.load();
    expect(a.xp, 0);
    a.recordQuiz('Budgeting', 105, 5, 5);
    await a.save();
    await ProgressStore.markCompleted('first');
    ProgressPreferences.selectUser('user_b');
    expect((await FinoraProgress.load()).xp, 0);
    expect(await ProgressStore.loadCompleted(), isEmpty);
    ProgressPreferences.selectUser('user_a');
    expect((await FinoraProgress.load()).xp, 105);
    expect(await ProgressStore.loadCompleted(), contains('first'));
    ProgressPreferences.selectUser(null);
    expect((await FinoraProgress.load()).xp, 75);
  });

  test('Bundled reel manifest contains all nine lessons and two quiz slides', () async {
    final lessons = await reels.loadLessons();
    expect(lessons.length, 9);
    expect(lessons.map((lesson) => lesson.id).toSet().length, 9);
    final feed = reels.buildFeed(lessons);
    expect(feed.whereType<reels.VideoItem>().length, 9);
    expect(feed.whereType<reels.QuizItem>().length, 2);
    for (final lesson in lessons) {
      expect(lesson.videoAsset, startsWith('assets/video_lessons/videos/'));
    }
  });
}
