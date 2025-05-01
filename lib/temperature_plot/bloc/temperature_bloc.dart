// import 'dart:async';
// import 'dart:convert';
//
// import 'package:bloc/bloc.dart';
// import 'package:http/http.dart' as http;
// import 'package:meta/meta.dart';
// import 'package:raspi_temp/settings/settings_saving/settings_savings.dart';
//
// import '../temperature_model.dart';
//
// part 'temperature_event.dart';
//
// part 'temperature_state.dart';
//
// class TemperatureBloc extends Bloc<TemperatureEvent, TemperatureState> {
//   TemperatureBloc({required end, required duration})
//       : super(TemperatureInitial(end: end, duration: duration)) {
//     on<TemperatureRefreshRequested>(onTemperatureRefreshRequested);
//     on<TemperatureRangeExtendStart>(onTemperatureRangeExtendStart);
//     on<TemperatureRangeResetRequested>(onTemperatureRangeResetRequested);
//   }
//
//   Future<void> onTemperatureRefreshRequested(TemperatureRefreshRequested event,
//       Emitter<TemperatureState> emit) async {
//     var newEnd = DateTime.now();
//     var prevTemp = tryCast<TemperatureFetched>(state)?.temperatures;
//     emit(TemperatureLoading(
//         end: newEnd, duration: state.duration, previousTemperatures: prevTemp));
//     try {
//       var temperatures =
//       await fetchTemperatures(newEnd.subtract(state.duration), newEnd);
//       emit(TemperatureFetched(
//           end: newEnd, duration: state.duration, temperatures: temperatures));
//     } catch (e) {
//       emit(TemperatureError(
//           end: newEnd, duration: state.duration, error: e.toString()));
//     }
//   }
//
//   Future<void> onTemperatureRangeExtendStart(TemperatureRangeExtendStart event,
//       Emitter<TemperatureState> emit) async {
//     var newDuration = state.duration + event.by;
//     var prevTemp = tryCast<TemperatureFetched>(state)?.temperatures;
//     emit(TemperatureLoading(end: state.end, duration: newDuration, previousTemperatures: prevTemp));
//     try {
//       var temperatures =
//       await fetchTemperatures(state.end.subtract(newDuration), state.end);
//       emit(TemperatureFetched(
//           end: state.end, duration: newDuration, temperatures: temperatures));
//     } catch (e) {
//       emit(TemperatureError(
//           end: state.end, duration: newDuration, error: e.toString()));
//     }
//   }
//
//   FutureOr<void> onTemperatureRangeResetRequested(
//       TemperatureRangeResetRequested event,
//       Emitter<TemperatureState> emit) async {
//     var newEnd = DateTime.now();
//     var newDuration = const Duration(days: 1);
//     emit(TemperatureLoading(end: newEnd, duration: newDuration));
//     try {
//       var temperatures =
//       await fetchTemperatures(newEnd.subtract(newDuration), newEnd);
//       emit(TemperatureFetched(
//           end: newEnd, duration: newDuration, temperatures: temperatures));
//     } catch (e) {
//       emit(TemperatureError(
//           end: newEnd, duration: newDuration, error: e.toString()));
//     }
//   }
// }
//
// T? tryCast<T>(dynamic x) {
//   return x is T ? x : null;
// }
//
// Future<TemperatureSeries> fetchTemperatures(DateTime from, DateTime to) async {
//   var fromS = (from.millisecondsSinceEpoch / 1000).round();
//   var toS = (to.millisecondsSinceEpoch / 1000).round();
//   var host = await SettingsSaving.loadServerUrl() ?? '';
//   var cred = await SettingsSaving.loadServerCredentials();
//   var resp = await http.get(
//     Uri.parse('$host/temp?from=$fromS&to=$toS'),
//     headers: cred?.generateAuthorizationHeader(),
//   );
//   if (resp.statusCode == 200) {
//     List<Record> interior = [];
//     List<Record> exterior = [];
//     for (var record in jsonDecode(resp.body)) {
//       var t = record["time"];
//       var i = record["int"];
//       var e = record["ext"];
//       if (i != null) {
//         interior.add(Record(timestamp: t, temp: i));
//       }
//       if (e != null) {
//         exterior.add(Record(timestamp: t, temp: e));
//       }
//     }
//     return TemperatureSeries(interior: interior, exterior: exterior);
//   } else {
//     var code = resp.statusCode;
//     var body = resp.body;
//     throw Exception('Failed to fetch temperatures: $code ($body)');
//   }
// }
//
// // List<Record> movingAverage(List<Record> input, int size) {
// //   List<Record> smoothed = [...input];
// //   for (var i = 0; i < input.length; i++) {
// //     var nb = 1;
// //     if (i != 0) {
// //       smoothed[i].temperature += input[i - 1].temperature;
// //       nb++;
// //     }
// //     if (i != input.length - 1) {
// //       smoothed[i].temperature += input[i + 1].temperature;
// //       nb++;
// //     }
// //     smoothed[i].temperature /= nb;
// //   }
// //   return smoothed;
// // }
