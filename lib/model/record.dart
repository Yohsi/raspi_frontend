class Record {
  final DateTime time;
  final double value;

  Record({required int timestamp, required this.value})
    : time = DateTime.fromMillisecondsSinceEpoch(timestamp * 1000);
}

// Map<String, List<Record>> normalizeSeries(Map<String, List<Record>> raw, DateTime from, DateTime to, Duration step) {
//   DateTime current = from;
//   while (current.isBefore(to)) {
//
//     current.add(step);
//   }
// }
