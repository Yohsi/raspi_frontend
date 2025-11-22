import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:raspi_temp/model/record.dart';
import 'package:syncfusion_flutter_charts/charts.dart';

import '../../model/series.dart';

class Plot extends StatefulWidget {
  const Plot({
    super.key,
    required this.series,
    required this.start,
    required this.end,
    required this.fetchPreviousDay,
  });

  final Iterable<Series> series;
  final DateTime start;
  final DateTime end;
  final Function() fetchPreviousDay;

  @override
  State<Plot> createState() => _PlotState();
}

class _PlotState extends State<Plot> {
  // Map<String, ChartSeriesController> seriesControllers = {};
  bool canLoadMore = true;
  bool isLoadingMore = false;
  DateTime oldVisibleMin = DateTime.now().subtract(const Duration(days: 1));
  DateTime oldVisibleMax = DateTime.now();

  @override
  Widget build(BuildContext context) {
    List<CartesianSeries> lineSeries = [];
    for (var s in widget.series.where((s) => s.records.isNotEmpty)) {
      lineSeries.add(
        FastLineSeries<Record, DateTime>(
          animationDuration: 0,
          dataSource: s.records,
          xValueMapper: (Record record, _) => record.time,
          yValueMapper: (Record record, _) => record.value,
          color: s.color,
          name: s.name,
          width: 2,
          // onRendererCreated: (controller) =>
          //     seriesControllers[s.id] = controller,
        ),
      );
    }

    return SfCartesianChart(
      legend: Legend(
        isVisible: true,
        toggleSeriesVisibility: true,
        position: LegendPosition.bottom,
      ),
      primaryXAxis: DateTimeAxis(
        dateFormat: DateFormat.E("fr").add_Hm(),
        initialVisibleMinimum: oldVisibleMin,
        initialVisibleMaximum: oldVisibleMax,
        plotBands: generatePlotBands(oldVisibleMin, oldVisibleMax),
      ),
      primaryYAxis: NumericAxis(
        autoScrollingMode: AutoScrollingMode.start,
        numberFormat: NumberFormat.decimalPatternDigits(
          locale: "fr_FR",
          decimalDigits: 1,
        ),
        labelFormat: "{value} ${widget.series.first.unit}",
      ),
      trackballBehavior: TrackballBehavior(
        enable: true,
        activationMode: ActivationMode.singleTap,
        shouldAlwaysShow: false,
        tooltipDisplayMode: TrackballDisplayMode.nearestPoint,
        markerSettings: const TrackballMarkerSettings(
          markerVisibility: TrackballVisibilityMode.visible,
        ),
        hideDelay: 1,
        lineWidth: 0.5,
        tooltipSettings: const InteractiveTooltip(
          format: "point.x : point.y",
          canShowMarker: true,
        ),
      ),
      zoomPanBehavior: ZoomPanBehavior(
        enableMouseWheelZooming: true,
        enablePinching: true,
        enableDoubleTapZooming: true,
        enablePanning: true,
        zoomMode: ZoomMode.x,
      ),
      onActualRangeChanged: onActualRangeChanged,
      loadMoreIndicatorBuilder: getLoadMoreViewBuilder,
      series: lineSeries,
    );
  }

  List<PlotBand> generatePlotBands(DateTime start, DateTime end) {
    List<PlotBand> bands = [];
    var bandStart = start
        .subtract(const Duration(days: 1))
        .copyWith(
          hour: 21,
          minute: 0,
          second: 0,
          microsecond: 0,
          millisecond: 0,
        );
    var bandEnd = start.copyWith(
      hour: 8,
      minute: 0,
      second: 0,
      microsecond: 0,
      millisecond: 0,
    );

    while (bandStart.isBefore(end)) {
      bands.add(
        PlotBand(
          start: bandStart,
          end: bandEnd,
          color: Theme.of(context).colorScheme.surfaceContainerLow,
        ),
      );
      bandStart = bandStart.add(const Duration(days: 1));
      bandEnd = bandEnd.add(const Duration(days: 1));
    }
    return bands;
  }

  void onActualRangeChanged(ActualRangeChangedArgs args) {
    if (args.orientation == AxisOrientation.horizontal) {
      if (isLoadingMore) {
        isLoadingMore = false;
        args.visibleMin = oldVisibleMin.millisecondsSinceEpoch;
        args.visibleMax = oldVisibleMax.millisecondsSinceEpoch;
      } else {
        canLoadMore = true;
        oldVisibleMin = DateTime.fromMillisecondsSinceEpoch(
          args.visibleMin.round(),
        );
        oldVisibleMax = DateTime.fromMillisecondsSinceEpoch(
          args.visibleMax.round(),
        );
      }
    }
  }

  // todo: use FutureBuilder
  Widget getLoadMoreViewBuilder(
    BuildContext context,
    ChartSwipeDirection direction,
  ) {
    if (direction == ChartSwipeDirection.start && canLoadMore) {
      isLoadingMore = true;
      canLoadMore = false;
      widget.fetchPreviousDay();
      return const CircularProgressIndicator();
    }
    return SizedBox.fromSize(size: Size.zero);
  }
}
