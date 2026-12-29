import 'package:flutter/material.dart';
import '../core/auth_service.dart';
import '../core/progress_service.dart';
import '../quiz/quiz_module.dart';
import '../video_lessons/feed_page.dart';
import '../paper_trading/paper_trading_page.dart';

class HomeShell extends StatefulWidget {
  final FinoraUser user;
  final AuthService auth;
  final VoidCallback onLogout;
  const HomeShell({super.key, required this.user, required this.auth, required this.onLogout});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int tab = 0;
  LearningProgress? progress;
  String? problem;
  bool opening = false;
  bool signingOut = false;
  bool cloudWarning = false;

  @override
  void initState() {
    super.initState();
    refresh();
    saveProfile();
  }

  Future<void> saveProfile() async {
    if (widget.user.isDemo) return;
    try {
      await widget.auth.saveCloudProfile(widget.user).timeout(const Duration(seconds: 8));
      if (mounted) setState(() => cloudWarning = false);
    } catch (_) {
      if (mounted) setState(() => cloudWarning = true);
    }
  }

  Future<void> refresh() async {
    try {
      final saved = await LearningProgress.load();
      if (mounted) setState(() { progress = saved; problem = null; });
    } catch (e) {
      if (mounted) setState(() => problem = 'Progress could not be loaded. Please retry.');
    }
  }

  Future<void> select(int index) async {
    if (opening || signingOut) return;
    if (index == 1) {
      opening = true;
      try {
        await LearningProgress.remember(1);
        if (!mounted) return;
        await Navigator.of(context).push(MaterialPageRoute(builder: (_) => const LessonFeedPage()));
      } finally {
        opening = false;
        if (mounted) await refresh();
      }
      return;
    }
    if (index == 2 || index == 3) await LearningProgress.remember(index);
    if (!mounted) return;
    setState(() => tab = index);
    await refresh();
  }

  Future<void> logout() async {
    if (signingOut) return;
    final confirmed = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(
      title: const Text('Sign out?'),
      content: const Text('Your learning progress stays saved on this device.'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
        FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Sign out')),
      ],
    ));
    if (confirmed != true || !mounted) return;
    setState(() => signingOut = true);
    try {
      await widget.auth.logout(widget.user);
      if (mounted) widget.onLogout();
    } catch (_) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Sign out failed. Try again.')));
    } finally {
      if (mounted) setState(() => signingOut = false);
    }
  }

  void leaderboard() {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => LeaderboardScreen(myXP: progress?.quiz.xp ?? 0)));
  }

  @override
  Widget build(BuildContext context) {
    final saved = progress;
    Widget body;
    if (tab == 2) {
      body = QuizHomeScreen(onProfile: () => select(4), onProgressChanged: refresh);
    } else if (tab == 3) {
      body = PaperTradingPage(key: ValueKey(widget.user.uid ?? 'demo'), userKey: widget.user.uid ?? 'demo');
    } else if (problem != null) {
      body = Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
        Text(problem!), const SizedBox(height: 14),
        FilledButton(onPressed: refresh, child: const Text('Retry')),
      ]));
    } else if (saved == null) {
      body = const Center(child: CircularProgressIndicator());
    } else if (tab == 4) {
      body = ProfilePage(user: widget.user, progress: saved, cloudWarning: cloudWarning,
        retryCloud: saveProfile, onLogout: signingOut ? null : logout);
    } else {
      body = DashboardPage(user: widget.user, progress: saved, select: select, leaderboard: leaderboard);
    }

    return Scaffold(
      body: Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 820), child: body)),
      bottomNavigationBar: NavigationBar(
        selectedIndex: tab, onDestinationSelected: select,
        backgroundColor: Colors.white, indicatorColor: palePurple,
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home_rounded, color: purple), label: 'Home'),
          NavigationDestination(icon: Icon(Icons.play_circle_outline), selectedIcon: Icon(Icons.play_circle_fill_rounded, color: purple), label: 'Reels'),
          NavigationDestination(icon: Icon(Icons.quiz_outlined), selectedIcon: Icon(Icons.quiz_rounded, color: purple), label: 'Quizzes'),
          NavigationDestination(icon: Icon(Icons.show_chart_rounded), selectedIcon: Icon(Icons.show_chart_rounded, color: purple), label: 'Stocks'),
          NavigationDestination(icon: Icon(Icons.person_outline), selectedIcon: Icon(Icons.person_rounded, color: purple), label: 'Profile'),
        ],
      ),
    );
  }
}

const _muted = Color(0xFF827C92);
const _cream = Color(0xFFFFF1D3);
const _green = Color(0xFF4CAF78);

Widget _heading(String title) => Text(title, style: const TextStyle(fontSize: 20, color: darkText, fontWeight: FontWeight.w800));

BoxDecoration _panel({Color color = Colors.white}) => BoxDecoration(
  color: color, borderRadius: BorderRadius.circular(22),
  border: Border.all(color: const Color(0xFFECE7F4)),
  boxShadow: const [BoxShadow(color: Color(0x095635A5), blurRadius: 12, offset: Offset(0, 4))],
);

class DashboardPage extends StatelessWidget {
  final FinoraUser user;
  final LearningProgress progress;
  final ValueChanged<int> select;
  final VoidCallback leaderboard;
  const DashboardPage({super.key, required this.user, required this.progress, required this.select, required this.leaderboard});

  @override
  Widget build(BuildContext context) {
    final first = user.name.split(RegExp(r'\s+')).first;
    final quiz = progress.quiz;
    final lessons = progress.videos.clamp(0, 9);
    return SafeArea(child: ListView(padding: const EdgeInsets.fromLTRB(22, 20, 22, 28), children: [
      Row(children: [
        const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('FINORA', style: TextStyle(color: purple, fontSize: 27, letterSpacing: 3, fontWeight: FontWeight.w900)),
          Text('Learn. Practice. Grow.', style: TextStyle(color: _muted, fontSize: 12)),
        ]),
        const Spacer(),
        IconButton(tooltip: 'Profile', onPressed: () => select(4), icon: const CircleAvatar(backgroundColor: palePurple, child: Icon(Icons.person_rounded, color: purple))),
      ]),
      const SizedBox(height: 26),
      Text('Hey, $first!', style: const TextStyle(color: darkText, fontWeight: FontWeight.w900, fontSize: 30)),
      const SizedBox(height: 5),
      const Text('Ready to level up your money skills?', style: TextStyle(color: _muted, fontSize: 15)),
      const SizedBox(height: 18),
      Container(
        padding: const EdgeInsets.all(17),
        decoration: _panel(color: palePurple),
        child: Row(children: [
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Small steps today, smarter money decisions tomorrow!', style: TextStyle(color: darkText, fontWeight: FontWeight.w800, fontSize: 19, height: 1.26)),
            const SizedBox(height: 14),
            FilledButton(onPressed: () => select(progress.lastFeature), child: const Text('Continue learning', textAlign: TextAlign.center)),
          ])),
          const SizedBox(width: 8),
          const FinoMascot(size: 108),
        ]),
      ),
      const SizedBox(height: 24),
      Row(children: [_heading('Your progress'), const Spacer(), Text('Level ${quiz.overallLevel}', style: const TextStyle(color: purple, fontWeight: FontWeight.w800))]),
      const SizedBox(height: 12),
      Row(children: [
        Expanded(child: _Stat(icon: Icons.bolt_rounded, iconColor: purple, number: '${quiz.xp}', label: 'Total XP')),
        const SizedBox(width: 8),
        Expanded(child: _Stat(icon: Icons.local_fire_department_rounded, iconColor: const Color(0xFFDE8A39), number: '${quiz.currentStreak} days', label: 'Day streak')),
        const SizedBox(width: 8),
        Expanded(child: _Stat(icon: Icons.play_circle_fill_rounded, iconColor: _green, number: '$lessons/9', label: 'Lessons')),
      ]),
      const SizedBox(height: 26),
      _heading('Your learning space'),
      const SizedBox(height: 12),
      LayoutBuilder(builder: (_, constraints) {
        final reels = _FeatureCard(label: 'LEARN', title: 'Financial Reels', description: 'Money concepts in quick, bite-sized videos.',
          icon: Icons.play_circle_fill_rounded, color: palePurple, detail: '$lessons of 9 lessons completed',
          value: lessons / 9, button: 'Watch Lessons', onTap: () => select(1));
        final quizzes = _FeatureCard(label: 'PRACTICE', title: 'Financial Quizzes', description: 'Test your knowledge and unlock new financial skills.',
          icon: Icons.emoji_events_rounded, color: _cream, detail: '${quiz.quizzes} quizzes · ${quiz.xp} XP',
          value: null, button: 'Start Quiz', onTap: () => select(2));
        final stocks = _FeatureCard(label: 'SIMULATE', title: 'Stock Market Simulator',
          description: 'Explore a simulated market and practise buying and selling stocks.',
          icon: Icons.show_chart_rounded, color: const Color(0xFFE0F1E5),
          detail: 'Virtual money • No real trades',
          value: null, button: 'Start Trading', onTap: () => select(3));
        return constraints.maxWidth >= 620
          ? Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Expanded(child: reels), const SizedBox(width: 12), Expanded(child: quizzes)]),
              const SizedBox(height: 12), stocks,
            ])
          : Column(children: [reels, const SizedBox(height: 12), quizzes, const SizedBox(height: 12), stocks]);
      }),
      const SizedBox(height: 20),
      OutlinedButton.icon(onPressed: leaderboard, icon: const Icon(Icons.leaderboard_rounded), label: const Text('View Leaderboard')),
      const SizedBox(height: 20),
      _heading('Recent achievements'),
      const SizedBox(height: 12),
      _Achievements(progress: progress),
      const SizedBox(height: 14),
      Container(padding: const EdgeInsets.all(16), decoration: _panel(), child: const Row(children: [
        Icon(Icons.lightbulb_outline_rounded, color: purple, size: 30), SizedBox(width: 12),
        Expanded(child: Text('Money tip: Track small purchases for a week to understand where your money goes.', style: TextStyle(color: darkText, height: 1.4))),
      ])),
    ]));
  }
}

class _Stat extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String number;
  final String label;
  const _Stat({required this.icon, required this.iconColor, required this.number, required this.label});
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 14),
    decoration: _panel(),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Icon(icon, color: iconColor, size: 25), const SizedBox(height: 9),
      FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: Text(number, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w900, color: darkText))),
      const SizedBox(height: 4),
      Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11, color: _muted)),
    ]),
  );
}

class _FeatureCard extends StatelessWidget {
  final String label, title, description, detail, button;
  final IconData icon;
  final Color color;
  final double? value;
  final VoidCallback onTap;
  const _FeatureCard({required this.label, required this.title, required this.description,
    required this.detail, required this.button, required this.icon, required this.color,
    required this.value, required this.onTap});
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(18), decoration: _panel(color: color),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label, style: const TextStyle(color: purple, fontSize: 11, fontWeight: FontWeight.w900, letterSpacing: 1.3)),
          const SizedBox(height: 4),
          Text(title, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: darkText)),
        ])),
        const SizedBox(width: 8),
        CircleAvatar(radius: 29, backgroundColor: Colors.white, child: Icon(icon, size: 34, color: purple)),
      ]),
      const SizedBox(height: 12),
      Text(description, style: const TextStyle(fontSize: 14, color: darkText, height: 1.4)),
      const SizedBox(height: 14),
      Text(detail, style: const TextStyle(fontSize: 12, color: purple, fontWeight: FontWeight.w700)),
      if (value != null) ...[
        const SizedBox(height: 8),
        TweenAnimationBuilder<double>(tween: Tween(begin: 0, end: value), duration: const Duration(milliseconds: 350),
          builder: (_, v, __) => LinearProgressIndicator(value: v, borderRadius: BorderRadius.circular(8), minHeight: 7, backgroundColor: Colors.white)),
      ],
      const SizedBox(height: 15),
      SizedBox(width: double.infinity, child: FilledButton(onPressed: onTap, child: Text(button))),
    ]),
  );
}

class _Achievements extends StatelessWidget {
  final LearningProgress progress;
  const _Achievements({required this.progress});
  @override
  Widget build(BuildContext context) {
    final badges = progress.quiz.unlockedBadges;
    if (progress.videos >= 1) badges.add('First lesson');
    if (progress.videos >= 9) badges.add('Reel explorer');
    if (badges.isEmpty) return Container(decoration: _panel(), padding: const EdgeInsets.all(16), child: const Row(children: [
      FinoMascot(size: 58, mood: FinoMood.encourage), SizedBox(width: 10),
      Expanded(child: Text('Complete a lesson or quiz to earn your first achievement.', style: TextStyle(color: darkText, height: 1.4))),
    ]));
    return Wrap(spacing: 8, runSpacing: 8, children: [
      for (final badge in badges)
        Chip(label: Text(badge), avatar: const Icon(Icons.stars_rounded, color: purple, size: 19), backgroundColor: Colors.white, side: const BorderSide(color: palePurple)),
    ]);
  }
}

class ProfilePage extends StatelessWidget {
  final FinoraUser user;
  final LearningProgress progress;
  final bool cloudWarning;
  final VoidCallback retryCloud;
  final VoidCallback? onLogout;
  const ProfilePage({super.key, required this.user, required this.progress, required this.cloudWarning, required this.retryCloud, required this.onLogout});

  @override
  Widget build(BuildContext context) => SafeArea(child: ListView(padding: const EdgeInsets.all(22), children: [
    const Text('Your profile', style: TextStyle(fontSize: 28, fontWeight: FontWeight.w900, color: darkText)),
    const SizedBox(height: 18),
    Container(padding: const EdgeInsets.all(20), decoration: _panel(color: palePurple), child: Column(children: [
      const FinoMascot(size: 108),
      const SizedBox(height: 12),
      Text(user.name, textAlign: TextAlign.center, style: const TextStyle(fontSize: 23, fontWeight: FontWeight.w900, color: darkText)),
      if (user.email.isNotEmpty) Text(user.email, textAlign: TextAlign.center, style: const TextStyle(color: _muted)),
      const SizedBox(height: 6),
      Text('Overall Level ${progress.quiz.overallLevel}', style: const TextStyle(color: purple, fontWeight: FontWeight.w700)),
      const SizedBox(height: 8),
      Text(user.isDemo ? 'Local demo profile' : 'Firebase account', style: const TextStyle(color: purple, fontWeight: FontWeight.w600)),
    ])),
    const SizedBox(height: 18),
    const Text('Learning progress is stored on this device.', style: TextStyle(color: _muted)),
    if (cloudWarning) ...[
      const SizedBox(height: 12),
      const Text('Cloud profile could not be saved. Local learning still works.'),
      TextButton(onPressed: retryCloud, child: const Text('Retry cloud profile')),
    ],
    const SizedBox(height: 18),
    Row(children: [
      Expanded(child: _Stat(icon: Icons.bolt_rounded, iconColor: purple, number: '${progress.quiz.xp}', label: 'Total XP')),
      const SizedBox(width: 10),
      Expanded(child: _Stat(icon: Icons.local_fire_department_rounded, iconColor: gold, number: '${progress.quiz.currentStreak} days', label: 'Day streak')),
    ]),
    const SizedBox(height: 10),
    Row(children: [
      Expanded(child: _Stat(icon: Icons.quiz_rounded, iconColor: purple, number: '${progress.quiz.quizzes}', label: 'Quizzes completed')),
      const SizedBox(width: 10),
      Expanded(child: _Stat(icon: Icons.play_circle_fill_rounded, iconColor: _green, number: '${progress.videos}/9', label: 'Videos completed')),
    ]),
    const SizedBox(height: 10),
    Text('Reel quizzes completed: ${progress.reelQuizzes}', style: const TextStyle(color: _muted)),
    const SizedBox(height: 25),
    _heading('Achievements'),
    const SizedBox(height: 12),
    _Achievements(progress: progress),
    const SizedBox(height: 26),
    OutlinedButton.icon(onPressed: onLogout, icon: const Icon(Icons.logout_rounded), label: const Text('Sign out')),
  ]));
}
