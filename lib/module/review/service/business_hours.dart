/// Business hours between two wall-clock US Central times: Mon-Fri 8:00-18:00, per the SLA
/// policy. No holiday calendar exists in the data room, so holidays count as working days.
double businessHoursBetween(DateTime start, DateTime end) {
  if (!end.isAfter(start)) return 0;
  var total = 0.0;
  var day = DateTime(start.year, start.month, start.day);
  while (day.isBefore(end)) {
    if (day.weekday <= DateTime.friday) {
      final open = day.add(const Duration(hours: 8));
      final close = day.add(const Duration(hours: 18));
      final from = start.isAfter(open) ? start : open;
      final to = end.isBefore(close) ? end : close;
      if (to.isAfter(from)) total += to.difference(from).inMinutes / 60;
    }
    day = DateTime(day.year, day.month, day.day + 1);
  }
  return total;
}
