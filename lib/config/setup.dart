import '../data/services/ios_store.dart';
import '../data/repositories/verse_repository.dart';
import '../ui/daily/view_models/daily_model.dart';

Future<DailyModel> setup() async =>
    DailyModel(await LocalVerses.load(IosStore()));
