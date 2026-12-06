import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'core/theme.dart';
import 'core/ads.dart';
import 'features/splash/splash_screen.dart';

import 'state/app_state.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AppState.I.init();
  AdsCfg.load();
  SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.dark,
  ));
  runApp(const FictivaReadApp());
  Future.delayed(const Duration(seconds: 3), () { try { Ads.init(); } catch (_) {} });
}

class FictivaReadApp extends StatelessWidget {
  const FictivaReadApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Fictiva Read',
      debugShowCheckedModeBanner: false,
      theme: buildFrTheme(),
      builder: (context, child) {
        // Everything is drawn 28% smaller so screens feel neat and balanced; text is nudged back up so it stays easy to read.
        const s = 0.72;
        final mq = MediaQuery.of(context);
        final w = mq.size.width / s, h = mq.size.height / s;
        return FittedBox(
          fit: BoxFit.fill,
          alignment: Alignment.topLeft,
          child: SizedBox(
            width: w,
            height: h,
            child: MediaQuery(
              data: mq.copyWith(size: Size(w, h), padding: mq.padding / s, viewPadding: mq.viewPadding / s, viewInsets: mq.viewInsets / s, textScaler: const TextScaler.linear(1.12)),
              child: child ?? const SizedBox.shrink(),
            ),
          ),
        );
      },
      home: const SplashScreen(),
    );
  }
}
