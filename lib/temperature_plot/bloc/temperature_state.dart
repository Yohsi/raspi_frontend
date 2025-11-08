// part of 'temperature_bloc.dart';
//
// @immutable
// abstract class TemperatureState {
//   const TemperatureState({required this.end, required this.duration});
//
//   final DateTime end;
//   final Duration duration;
// }
//
// class TemperatureInitial extends TemperatureState {
//   const TemperatureInitial({required super.end, required super.duration});
// }
//
// class TemperatureFetched extends TemperatureState {
//   const TemperatureFetched(
//       {required super.end, required super.duration, required this.temperatures});
//
//   final TemperatureSeries temperatures;
// }
//
// class TemperatureError extends TemperatureState {
//   const TemperatureError(
//       {required super.end, required super.duration, required this.error});
//
//   final String error;
// }
//
// class TemperatureLoading extends TemperatureState {
//   const TemperatureLoading({required super.end, required super.duration, this.previousTemperatures});
//
//   final TemperatureSeries? previousTemperatures;
// }
