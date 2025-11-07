import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:raspi_temp/api/api.dart';
import 'package:raspi_temp/model/record.dart';
import 'package:raspi_temp/settings/settings_saving/settings_savings.dart';
import 'package:raspi_temp/theme/colors.dart';
import 'package:syncfusion_flutter_charts/charts.dart';

class TemperaturePlot extends StatefulWidget {
  const TemperaturePlot({super.key});

  @override
  State<TemperaturePlot> createState() {
    return _TemperaturePlotState();
  }
}

class _TemperaturePlotState extends State<TemperaturePlot> {
  Map<String, List<Record>> series = {};
  DateTime start = DateTime.now().subtract(const Duration(days: 2));
  DateTime end = DateTime.now();
  late List<String> seriesNames;

  bool isLoadingMore = false;
  DateTime axisVisibleMin = DateTime.now().subtract(const Duration(days: 1));
  DateTime axisVisibleMax = DateTime.now();
  Map<String, ChartSeriesController> seriesControllers = {};

  late Api api;

  @override
  void initState() {
    super.initState();
    fetchTemp();
  }

  Future<void> fetchTemp() async {
    var host = await SettingsSaving.loadServerUrl() ?? "";
    var credentials = await SettingsSaving.loadServerCredentials();
    api = Api(host: host, credentials: credentials);
    seriesNames = await api.fetchSeriesNames();
    var s = await api.fetchRecords(start, end, seriesNames);
    setState(() {
      series = s;
    });
  }

  Future<void> fetchPreviousDay() async {
    var newStart = start.subtract(const Duration(days: 1));
    var s = await api.fetchRecords(newStart, start, seriesNames);
    setState(() {
      for (var kv in s.entries) {
        series[kv.key]?.insertAll(0, kv.value);
      }
      start = newStart;
    });
    // for (var kv in seriesControllers.entries) {
    //   var i = 0;
    //   kv.value.updateDataSource(addedDataIndexes: List<int>.generate(s[kv.key]!.length, (index) => i++));
    // }
  }

  Future<void> fetchNextDay() async {
    var now = DateTime.now();
    var endPlusOneDay = end.add(const Duration(days: 1));
    var newEnd = endPlusOneDay.isBefore(now) ? endPlusOneDay : now;
    var s = await api.fetchRecords(end, newEnd, seriesNames);
    setState(() {
      for (var kv in s.entries) {
        series[kv.key]?.addAll(kv.value);
      }
      end = newEnd;
    });
    // for (var kv in seriesControllers.entries) {
    //   var i = 0;
    //   kv.value.updateDataSource(addedDataIndexes: List<int>.generate(s[kv.key]!.length, (index) => i++));
    // }
  }

  @override
  Widget build(BuildContext context) {
    List<CartesianSeries> lineSeries = [];
    for (var kv in series.entries) {
      lineSeries.add(FastLineSeries<Record, DateTime>(
        animationDuration: 0,
        dataSource: kv.value,
        xValueMapper: (Record record, _) => record.getTime(),
        yValueMapper: (Record record, _) => record.value,
        color: kv.key.contains("ext")
            ? RaspiColors.EXTERIOR
            : RaspiColors.INTERIOR,
        name: kv.key,
        width: 2,
        onRendererCreated: (controller) =>
            seriesControllers[kv.key] = controller,
      ));
    }

    return SfCartesianChart(
      primaryXAxis: DateTimeAxis(
        dateFormat: DateFormat.E("fr").add_Hm(),
        initialVisibleMinimum: axisVisibleMin,
        initialVisibleMaximum: axisVisibleMax,
        plotBands: [
          PlotBand(
            isVisible: true,
            isRepeatable: true,
            color: Theme.of(context).colorScheme.surfaceContainerHighest,
            repeatEvery: 24,
            size: 11,
            sizeType: DateTimeIntervalType.hours,
            repeatUntil: DateTime.now(),
            start: start
                .subtract(const Duration(days: 1))
                .copyWith(hour: 21, minute: 0, second: 0),
          ),
        ],
      ),
      primaryYAxis: NumericAxis(
        autoScrollingMode: AutoScrollingMode.start,
        numberFormat: NumberFormat.decimalPatternDigits(
            locale: "fr_FR", decimalDigits: 1),
        labelFormat: "{value}°C",
      ),
      trackballBehavior: TrackballBehavior(
          enable: true,
          activationMode: ActivationMode.singleTap,
          shouldAlwaysShow: false,
          tooltipDisplayMode: TrackballDisplayMode.groupAllPoints,
          markerSettings: const TrackballMarkerSettings(
            markerVisibility: TrackballVisibilityMode.visible,
          ),
          hideDelay: 1,
          lineWidth: 0.5,
          tooltipSettings: const InteractiveTooltip(
              format: "point.x : point.y", canShowMarker: true)),
      zoomPanBehavior: ZoomPanBehavior(
          enableMouseWheelZooming: true,
          enablePinching: true,
          enableDoubleTapZooming: true,
          enablePanning: true,
          zoomMode: ZoomMode.x),
      // onActualRangeChanged: onActualRangeChanged,
      series: lineSeries,
      loadMoreIndicatorBuilder:
          (BuildContext context, ChartSwipeDirection direction) =>
              getLoadMoreViewBuilder(context, direction),
    );
    //   } else if (state is TemperatureError) {
    //     return Center(
    //       child: Text(
    //         state.error,
    //         style: const TextStyle(color: Colors.red, fontSize: 18),
    //       ),
    //     );
    //   } else if (state is TemperatureLoading) {
    //     List<Widget> stack = [];
    //     // if (state.previousTemperatures != null) {
    //     //   stack.add(
    //     //       graph(state.previousTemperatures!, state.end, state.duration));
    //     // }
    //     stack.add(const Center(child: CircularProgressIndicator()));
    //     return Stack(children: stack);
    //   } else if (state is TemperatureInitial) {
    //     context.read<TemperatureBloc>().add(TemperatureRefreshRequested());
    //     return const Center(child: CircularProgressIndicator());
    //   } else {
    //     return const Text("logic error");
    //   }
    // });
  }

  // SfCartesianChart graph(
  //     TemperatureSeries temperatures, DateTime end, Duration duration) {
  //   return
  // }

  List<PlotBand> generatePlotBands(DateTime end, Duration duration) {
    List<PlotBand> bands = [];
    var start = end.subtract(duration);
    var bandStart = start.subtract(const Duration(days: 1)).copyWith(
        hour: 21, minute: 0, second: 0, microsecond: 0, millisecond: 0);
    var bandEnd = start.copyWith(
        hour: 8, minute: 0, second: 0, microsecond: 0, millisecond: 0);

    while (bandStart.isBefore(end)) {
      bands.add(PlotBand(start: bandStart, end: bandEnd));
      bandStart.add(const Duration(days: 1));
      bandEnd.add(const Duration(days: 1));
    }
    return bands;
  }

  void onActualRangeChanged(ActualRangeChangedArgs args) {
    if (args.orientation == AxisOrientation.horizontal) {
      if (!isLoadingMore) {
        axisVisibleMin = DateTime.fromMillisecondsSinceEpoch(args.visibleMin);
        axisVisibleMax = DateTime.fromMillisecondsSinceEpoch(args.visibleMax);
      }
      isLoadingMore = false;
    }
  }

  Widget getLoadMoreViewBuilder(
      BuildContext context, ChartSwipeDirection direction) {
    if (direction == ChartSwipeDirection.start) {
      isLoadingMore = true;
      fetchPreviousDay();
      return const CircularProgressIndicator();
    } else {
      isLoadingMore = true;
      fetchNextDay();
      return const CircularProgressIndicator();
    }
  }
}
