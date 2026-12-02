import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:injectable/injectable.dart';

abstract class IClock {
  DateTime now();
}

DateTime dateOnly(DateTime value) => DateTime(value.year, value.month, value.day);

/// Uses `SIMULATED_TODAY` (yyyy-MM-dd) from env.env when set, so staleness rules can be shown
/// against the data room's as-of date. The time of day stays real.
@Singleton(as: IClock)
class SystemClock implements IClock {
  SystemClock() : _simulatedToday = _readSimulatedToday();

  final DateTime? _simulatedToday;

  static DateTime? _readSimulatedToday() {
    final raw = dotenv.maybeGet('SIMULATED_TODAY')?.trim();
    if (raw == null || raw.isEmpty) return null;
    return DateTime.tryParse(raw);
  }

  @override
  DateTime now() {
    final real = DateTime.now();
    final simulated = _simulatedToday;
    if (simulated == null) return real;
    return DateTime(
      simulated.year,
      simulated.month,
      simulated.day,
      real.hour,
      real.minute,
      real.second,
    );
  }
}
