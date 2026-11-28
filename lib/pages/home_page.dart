import 'package:flutter/material.dart';
import 'package:warsaw_public_transport/pages/map_page.dart';
import 'package:warsaw_public_transport/pages/stops_page.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int _selectedTab = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // IndexedStack zeby mapa nie resetowala sie przy przelaczaniu
      body: IndexedStack(
        index: _selectedTab,
        children: const [
          StopsPage(),
          MapPage(),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedTab,
        onDestinationSelected: (i) {
          setState(() => _selectedTab = i);
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.signpost_outlined),
            selectedIcon: Icon(Icons.signpost),
            label: 'Przystanki',
          ),
          NavigationDestination(
            icon: Icon(Icons.map_outlined),
            selectedIcon: Icon(Icons.map),
            label: 'Mapa',
          ),
        ],
      ),
    );
  }
}
