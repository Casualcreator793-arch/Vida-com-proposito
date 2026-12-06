import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'store.dart';
import 'notify.dart';
import 'screens.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Hive.initFlutter();
  await Store.i.load();
  await Notify.init();
  runApp(const App());
}

class App extends StatelessWidget {
  const App({super.key});
  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: Store.i,
        builder: (_, __) => MaterialApp(
          title: 'Vida com Propósito',
          debugShowCheckedModeBanner: false,
          themeMode: Store.i.dark ? ThemeMode.dark : ThemeMode.light,
          theme: ThemeData(useMaterial3: true, colorSchemeSeed: const Color(0xFF3F6FD8)),
          darkTheme: ThemeData(useMaterial3: true, brightness: Brightness.dark, colorSchemeSeed: const Color(0xFF3F6FD8)),
          home: const Shell(),
        ),
      );
}
