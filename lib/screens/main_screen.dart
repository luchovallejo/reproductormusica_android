import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../utils/theme_provider.dart';
import '../widgets/mini_player_bar.dart';
import 'home_screen.dart';
import 'search_screen.dart';
import 'library_screen.dart';
import 'albums_themes_screen.dart'; // ✅ NUEVO

class MainScreen extends StatefulWidget {
  const MainScreen({Key? key}) : super(key: key);

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _currentIndex = 0;

  // ✅ Key para poder refrescar la Biblioteca al entrar a su tab
  final GlobalKey<LibraryScreenState> _libraryKey =
      GlobalKey<LibraryScreenState>();

  late final List<Widget> _screens = [
    const HomeScreen(),
    const SearchScreen(),
    LibraryScreen(key: _libraryKey),
    const AlbumsThemesScreen(), // ✅ NUEVO: Álbumes y Temas
  ];

  @override
  Widget build(BuildContext context) {
    // ✅ Colores dinámicos según el tema elegido
    final theme = Provider.of<ThemeProvider>(context).current;

    return Scaffold(
      backgroundColor: theme.backgroundColor,
      body: SafeArea(
        child: Column(
          children: [
            // ✅ IndexedStack conserva el estado de cada tab
            // (la búsqueda no se borra al cambiar de tab y volver)
            Expanded(
              child: IndexedStack(index: _currentIndex, children: _screens),
            ),
            const MiniPlayerBar(),
          ],
        ),
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (i) {
          setState(() => _currentIndex = i);
          // ✅ Al entrar a Biblioteca, recargar playlists/carátulas/top 30
          if (i == 2) _libraryKey.currentState?.refresh();
        },
        type: BottomNavigationBarType.fixed, // ✅ necesario con 4+ tabs
        backgroundColor: Colors.black,
        selectedItemColor: theme.primaryColor,
        unselectedItemColor: Colors.grey,
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home), label: 'Inicio'),
          BottomNavigationBarItem(icon: Icon(Icons.search), label: 'Buscar'),
          BottomNavigationBarItem(
              icon: Icon(Icons.library_music), label: 'Biblioteca'),
          BottomNavigationBarItem(icon: Icon(Icons.album), label: 'Álbumes'),
        ],
      ),
    );
  }
}
