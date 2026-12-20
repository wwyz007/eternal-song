import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'providers/music_provider.dart';
import 'theme/app_theme.dart';
import 'screens/home_screen.dart';
import 'screens/search_screen.dart';
import 'screens/library_screen.dart';
import 'screens/running_screen.dart';

/// 全局底部导航索引切换器（供首页快捷入口跳转跑步页使用）
final ValueNotifier<int> pageIndex = ValueNotifier<int>(0);

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const EternalSongApp());
}

class EternalSongApp extends StatelessWidget {
  const EternalSongApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) {
        final provider = MusicProvider();
        provider.init();
        return provider;
      },
      child: MaterialApp(
        title: '永恒的歌',
        theme: AppTheme.light,
        debugShowCheckedModeBanner: false,
        home: const MainShell(),
      ),
    );
  }
}

/// 主壳：底部导航 + 页面切换
class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  final List<Widget> _pages = const [
    HomeScreen(),
    SearchScreen(),
    LibraryScreen(),
    RunningScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: pageIndex,
      builder: (context, index, _) {
        return Scaffold(
      body: IndexedStack(index: index, children: _pages),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: index,
        onTap: (i) => pageIndex.value = i,
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home), label: '发现'),
          BottomNavigationBarItem(icon: Icon(Icons.search), label: '搜索'),
          BottomNavigationBarItem(icon: Icon(Icons.library_music), label: '我的'),
          BottomNavigationBarItem(icon: Icon(Icons.directions_run), label: '跑步'),
        ],
      ),
        );
      },
    );
  }
}
