import 'package:cupertino_ui/cupertino_ui.dart';

import 'config/setup.dart';
import 'ui/core/ui/dawn.dart';
import 'ui/daily/view_models/daily_model.dart';
import 'ui/daily/widgets/daily_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(Seayat(await setup()));
}

class Seayat extends StatefulWidget {
  final DailyModel model;
  const Seayat(this.model, {super.key});
  @override
  State<Seayat> createState() => _SeayatState();
}

class _SeayatState extends State<Seayat> {
  late final AppLifecycleListener lifecycle;
  @override
  void initState() {
    super.initState();
    widget.model.refresh();
    lifecycle = AppLifecycleListener(onResume: widget.model.refresh);
  }

  @override
  void dispose() {
    lifecycle.dispose();
    widget.model.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => CupertinoApp(
    debugShowCheckedModeBanner: false,
    title: 'Seayat: Daily Quotes',
    theme: const CupertinoThemeData(
      brightness: Brightness.light,
      primaryColor: forest,
      scaffoldBackgroundColor: paper,
      textTheme: CupertinoTextThemeData(
        textStyle: TextStyle(color: forest, fontSize: 16),
      ),
    ),
    home: DailyScreen(widget.model),
    onGenerateRoute: (settings) {
      final verse = widget.model.lookup(settings.name);
      return CupertinoPageRoute(
        settings: settings,
        builder: (_) =>
            DailyScreen(widget.model, detail: verse ?? widget.model.today),
      );
    },
  );
}
