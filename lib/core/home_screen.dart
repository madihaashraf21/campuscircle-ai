import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../modules/auth_quiz/services/auth_service.dart';
import '../modules/auth_quiz/services/quiz_history_repository.dart';
import '../modules/auth_quiz/widgets/weak_topic_card.dart';
import 'app_theme.dart';
import 'widgets/fade_slide_in.dart';

class _HubItem {
  final IconData icon;
  final String title;
  final String subtitle;
  final String route;
  const _HubItem(this.icon, this.title, this.subtitle, this.route);
}

const _homeItems = [
  _HubItem(
    Icons.quiz,
    'AI Quiz',
    'Generate a quiz from your notes',
    '/quiz-input',
  ),
  _HubItem(
    Icons.summarize,
    'AI Notes Summary',
    'Summaries and key points from your notes',
    '/summary-input',
  ),
  _HubItem(
    Icons.school,
    'Find Mentors',
    'Connect with senior students',
    '/mentors',
  ),
  _HubItem(
    Icons.menu_book,
    'Study Resources',
    'Notes and past papers',
    '/resources',
  ),
];

const _mentorshipItems = [
  _HubItem(
    Icons.person,
    'My Profile',
    'Your details, subjects and skills',
    '/profile',
  ),
  _HubItem(
    Icons.school,
    'Senior Students',
    'Search mentors by subject and semester',
    '/mentors',
  ),
  _HubItem(
    Icons.mark_email_unread,
    'Mentorship Requests',
    'Sent and received requests',
    '/requests',
  ),
  _HubItem(
    Icons.block,
    'Blocked Users',
    'See and unblock people you blocked',
    '/blocked-users',
  ),
];

const _resourceItems = [
  _HubItem(
    Icons.menu_book,
    'Study Resources',
    'Browse, search and filter',
    '/resources',
  ),
  _HubItem(
    Icons.add_circle_outline,
    'Add Resource',
    'Add notes or a past paper',
    '/add-resource',
  ),
  _HubItem(
    Icons.bookmark,
    'Saved Resources',
    'Your bookmarks, available offline',
    '/saved-resources',
  ),
];

const _aiItems = [
  _HubItem(
    Icons.quiz,
    'AI Quiz',
    'Generate a quiz from your notes',
    '/quiz-input',
  ),
  _HubItem(
    Icons.history,
    'Quiz History',
    'Your previous attempts and progress',
    '/quiz-history',
  ),
  _HubItem(
    Icons.summarize,
    'AI Notes Summary',
    'Summaries and key points',
    '/summary-input',
  ),
  _HubItem(
    Icons.save_alt,
    'Saved Summaries',
    'Read your summaries offline',
    '/saved-summaries',
  ),
];

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with SingleTickerProviderStateMixin {
  int _tab = 0;
  TopicPerformance? _weakestTopic;

  // Fades the page in each time a bottom tab is picked
  late final AnimationController _tabFade = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 300),
    value: 1,
  );

  void _openTab(int i) {
    if (i == _tab) return;
    setState(() => _tab = i);
    _tabFade.forward(from: 0);
  }

  static const _titles = [
    'CampusCircle AI',
    'Mentorship',
    'Study Resources',
    'AI Study',
  ];

  @override
  void initState() {
    super.initState();
    _loadWeakestTopic();
  }

  @override
  void dispose() {
    _tabFade.dispose();
    super.dispose();
  }

  // Finds the quiz topic with the lowest average score (under 60%).
  Future<void> _loadWeakestTopic() async {
    try {
      final attempts = await QuizHistoryRepository().getAll();
      final history = attempts
          .where((a) => a.title.trim().isNotEmpty && a.totalQuestions > 0)
          .map(
            (a) => TopicPerformance(
              topic: a.title.trim(),
              score: a.correctAnswers,
              total: a.totalQuestions,
            ),
          )
          .toList();

      if (!mounted) return;
      setState(() {
        _weakestTopic = WeakTopicAnalyzer.findWeakestTopic(history);
      });
    } catch (_) {
      // No quiz history yet, so there is nothing to show
    }
  }

  // Notes from the newest quiz on this topic, so they do not need typing again
  Future<String> _latestNotesFor(String topic) async {
    try {
      final attempts = await QuizHistoryRepository().getAll();
      for (final a in attempts) {
        if (a.title.trim().toLowerCase() == topic.trim().toLowerCase() &&
            a.notes.isNotEmpty) {
          return a.notes;
        }
      }
    } catch (_) {
      // No saved history, so the notes stay empty
    }
    return '';
  }

  Future<void> _confirmLogout() async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Log out'),
        content: const Text('Are you sure you want to log out?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Log out'),
          ),
        ],
      ),
    );
    if (yes == true) {
      await AuthService().logout();
      if (mounted) {
        Navigator.pushNamedAndRemoveUntil(context, '/login', (route) => false);
      }
    }
  }

  Future<void> _confirmDeleteAccount() async {
    var typedPassword = '';
    final password = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete account'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'This will permanently delete your profile, your mentorship '
              'requests, the resources you shared, and everything saved on '
              'this phone. This cannot be undone.',
            ),
            const SizedBox(height: 16),
            TextField(
              obscureText: true,
              onChanged: (v) => typedPassword = v,
              decoration: const InputDecoration(
                labelText: 'Enter your password to confirm',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(ctx, typedPassword),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (password == null || password.isEmpty) return;

    try {
      await AuthService().deleteAccount(password);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Your account has been deleted')),
      );
      Navigator.pushNamedAndRemoveUntil(context, '/login', (route) => false);
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(AuthService.messageFor(e))));
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not delete the account. Please try again.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final name = FirebaseAuth.instance.currentUser?.displayName;
    final greeting = (name == null || name.isEmpty)
        ? 'Welcome!'
        : 'Welcome, $name!';

    return Scaffold(
      appBar: AppBar(
        title: AnimatedSwitcher(
          duration: const Duration(milliseconds: 250),
          child: Text(_titles[_tab], key: ValueKey(_tab)),
        ),
        actions: [
          IconButton(
            tooltip: 'Log out',
            icon: const Icon(Icons.logout),
            onPressed: _confirmLogout,
          ),
          PopupMenuButton<String>(
            onSelected: (value) {
              if (value == 'delete') _confirmDeleteAccount();
            },
            itemBuilder: (context) => const [
              PopupMenuItem(value: 'delete', child: Text('Delete account')),
            ],
          ),
        ],
      ),
      body: FadeTransition(
        opacity: CurvedAnimation(parent: _tabFade, curve: Curves.easeOut),
        // The key makes the cards animate in again on every tab switch
        child: KeyedSubtree(
          key: ValueKey(_tab),
          child: [
            _HubList(
              header: Padding(
                padding: const EdgeInsets.fromLTRB(4, 4, 4, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _GreetingCard(greeting: greeting),
                    if (_weakestTopic != null) ...[
                      const SizedBox(height: 12),
                      WeakTopicCard(
                        weakestTopic: _weakestTopic,
                        onPracticeTopic: (topic) async {
                          final notes = await _latestNotesFor(topic);
                          if (!context.mounted) return;
                          await Navigator.pushNamed(
                            context,
                            '/quiz-input',
                            arguments: {'focusTopic': topic, 'notes': notes},
                          );
                          _loadWeakestTopic();
                        },
                      ),
                    ],
                  ],
                ),
              ),
              items: _homeItems,
              onNavigate: (route) async {
                await Navigator.pushNamed(context, route);
                _loadWeakestTopic();
              },
            ),
            _HubList(
              items: _mentorshipItems,
              onNavigate: (route) => Navigator.pushNamed(context, route),
            ),
            _HubList(
              items: _resourceItems,
              onNavigate: (route) => Navigator.pushNamed(context, route),
            ),
            _HubList(
              items: _aiItems,
              onNavigate: (route) async {
                await Navigator.pushNamed(context, route);
                _loadWeakestTopic();
              },
            ),
          ][_tab],
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: _openTab,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.people_outline),
            selectedIcon: Icon(Icons.people),
            label: 'Mentorship',
          ),
          NavigationDestination(
            icon: Icon(Icons.menu_book_outlined),
            selectedIcon: Icon(Icons.menu_book),
            label: 'Resources',
          ),
          NavigationDestination(
            icon: Icon(Icons.auto_awesome_outlined),
            selectedIcon: Icon(Icons.auto_awesome),
            label: 'AI Study',
          ),
        ],
      ),
    );
  }
}

class _HubList extends StatelessWidget {
  final Widget? header;
  final List<_HubItem> items;
  final ValueChanged<String> onNavigate;

  const _HubList({this.header, required this.items, required this.onNavigate});

  // A different colour for each card icon
  static const _iconColors = [
    AppColors.accent,
    AppColors.primary,
    AppColors.coral,
    Color(0xFFE09A2B),
  ];

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (header != null) FadeSlideIn(child: header!),
        for (final (i, item) in items.indexed)
          FadeSlideIn(
            index: i + 1,
            child: Card(
              child: ListTile(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 6,
                ),
                leading: Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: _iconColors[i % _iconColors.length].withValues(
                      alpha: 0.15,
                    ),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    item.icon,
                    color: _iconColors[i % _iconColors.length],
                  ),
                ),
                title: Text(
                  item.title,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                subtitle: Text(item.subtitle),
                trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                onTap: () => onNavigate(item.route),
              ),
            ),
          ),
      ],
    );
  }
}

class _GreetingCard extends StatelessWidget {
  final String greeting;
  const _GreetingCard({required this.greeting});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        gradient: LinearGradient(
          colors: [scheme.primary, scheme.secondary],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  greeting,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'What would you like to do today?',
                  style: TextStyle(color: Colors.white70),
                ),
              ],
            ),
          ),
          const Icon(Icons.auto_awesome, color: Colors.white, size: 36),
        ],
      ),
    );
  }
}
