import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../modules/auth_quiz/services/auth_service.dart';

class _HubItem {
  final IconData icon;
  final String title;
  final String subtitle;
  final String route;
  const _HubItem(this.icon, this.title, this.subtitle, this.route);
}

const _homeItems = [
  _HubItem(Icons.quiz, 'AI Quiz', 'Generate a quiz from your notes', '/quiz-input'),
  _HubItem(Icons.summarize, 'AI Notes Summary',
      'Summaries and key points from your notes', '/summary-input'),
  _HubItem(Icons.school, 'Find Mentors', 'Connect with senior students', '/mentors'),
  _HubItem(Icons.menu_book, 'Study Resources', 'Notes and past papers', '/resources'),
];

const _mentorshipItems = [
  _HubItem(Icons.person, 'My Profile',
      'Your details, subjects and skills', '/profile'),
  _HubItem(Icons.school, 'Senior Students',
      'Search mentors by subject and semester', '/mentors'),
  _HubItem(Icons.mark_email_unread, 'Mentorship Requests',
      'Sent and received requests', '/requests'),
];

const _resourceItems = [
  _HubItem(Icons.menu_book, 'Study Resources',
      'Browse, search and filter', '/resources'),
  _HubItem(Icons.add_circle_outline, 'Add Resource',
      'Add notes or a past paper', '/add-resource'),
  _HubItem(Icons.bookmark, 'Saved Resources',
      'Your bookmarks, available offline', '/saved-resources'),
];

const _aiItems = [
  _HubItem(Icons.quiz, 'AI Quiz', 'Generate a quiz from your notes', '/quiz-input'),
  _HubItem(Icons.history, 'Quiz History',
      'Your previous attempts and progress', '/quiz-history'),
  _HubItem(Icons.summarize, 'AI Notes Summary',
      'Summaries and key points', '/summary-input'),
  _HubItem(Icons.save_alt, 'Saved Summaries',
      'Read your summaries offline', '/saved-summaries'),
];

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _tab = 0;
  static const _titles = [
    'CampusCircle AI',
    'Mentorship',
    'Study Resources',
    'AI Study',
  ];

  Future<void> _confirmLogout() async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Log out'),
        content: const Text('Are you sure you want to log out?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Log out')),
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

  @override
  Widget build(BuildContext context) {
    final name = FirebaseAuth.instance.currentUser?.displayName;
    final greeting = (name == null || name.isEmpty) ? 'Welcome!' : 'Welcome, $name!';

    return Scaffold(
      appBar: AppBar(
        title: Text(_titles[_tab]),
        actions: [
          IconButton(
            tooltip: 'Log out',
            icon: const Icon(Icons.logout),
            onPressed: _confirmLogout,
          ),
        ],
      ),
      body: IndexedStack(
        index: _tab,
        children: [
          _HubList(
            header: Padding(
              padding: const EdgeInsets.fromLTRB(4, 4, 4, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(greeting,
                      style: const TextStyle(
                          fontSize: 22, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 4),
                  const Text('What would you like to do today?'),
                ],
              ),
            ),
            items: _homeItems,
          ),
          const _HubList(items: _mentorshipItems),
          const _HubList(items: _resourceItems),
          const _HubList(items: _aiItems),
        ],
      ),
      bottomNavigationBar: BottomNavigationBar(
        type: BottomNavigationBarType.fixed,
        currentIndex: _tab,
        onTap: (i) => setState(() => _tab = i),
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home), label: 'Home'),
          BottomNavigationBarItem(icon: Icon(Icons.people), label: 'Mentorship'),
          BottomNavigationBarItem(icon: Icon(Icons.menu_book), label: 'Resources'),
          BottomNavigationBarItem(icon: Icon(Icons.auto_awesome), label: 'AI Study'),
        ],
      ),
    );
  }
}

class _HubList extends StatelessWidget {
  final Widget? header;
  final List<_HubItem> items;
  const _HubList({this.header, required this.items});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        ?header,
        for (final item in items)
          Card(
            child: ListTile(
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              leading: CircleAvatar(
                backgroundColor: Theme.of(context).colorScheme.primaryContainer,
                child: Icon(item.icon,
                    color: Theme.of(context).colorScheme.onPrimaryContainer),
              ),
              title: Text(item.title,
                  style: const TextStyle(fontWeight: FontWeight.w600)),
              subtitle: Text(item.subtitle),
              trailing: const Icon(Icons.arrow_forward_ios, size: 16),
              onTap: () => Navigator.pushNamed(context, item.route),
            ),
          ),
      ],
    );
  }
}