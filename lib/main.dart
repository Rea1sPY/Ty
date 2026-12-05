import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'core/store.dart';
import 'core/theme.dart';
import 'ui/menu_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
    systemNavigationBarColor: Color(0xFF060B1E),
  ));
  await Store.i.init();
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks(['Vazirmatn font'], await rootBundle.loadString('assets/licenses/OFL-Vazirmatn.txt'));
    yield LicenseEntryWithLineBreaks(['Kenney Interface Sounds'], await rootBundle.loadString('assets/licenses/CC0-Kenney.txt'));
  });
  runApp(const TypeJetApp());
}

class TypeJetApp extends StatelessWidget {
  const TypeJetApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'TypeJet',
        debugShowCheckedModeBanner: false,
        theme: buildTheme(),
        locale: const Locale('fa'),
        supportedLocales: const [Locale('fa')],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: const MenuScreen(),
      );
}
