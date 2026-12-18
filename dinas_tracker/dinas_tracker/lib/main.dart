import 'package:flutter/material.dart';
import 'pages/history_page.dart';
import 'pages/tracker_page.dart';
import 'services/trip_storage.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await TripStorage.instance.init();
  runApp(const DinasTrackerApp());
}

class DinasTrackerApp extends StatelessWidget {
  const DinasTrackerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Dinas Tracker',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(colorSchemeSeed: Colors.indigo),
      home: const MainShell(),
    );
  }
}

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_index == 0 ? 'Lacak Perjalanan Dinas' : 'Riwayat Dinas'),
      ),
      body: _index == 0 ? const TrackerPage() : const HistoryPage(),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.map_outlined),
            selectedIcon: Icon(Icons.map),
            label: 'Lacak',
          ),
          NavigationDestination(
            icon: Icon(Icons.history_outlined),
            selectedIcon: Icon(Icons.history),
            label: 'Riwayat',
          ),
        ],
      ),
    );
  }
}