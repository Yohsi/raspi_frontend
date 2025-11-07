import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:intl/intl_standalone.dart';
import 'package:raspi_temp/settings/settings_saving/theme_saver.dart';
import 'package:raspi_temp/settings/ui/settings_page.dart';
import 'package:raspi_temp/temperature_plot/ui/plot.dart';
import 'package:raspi_temp/theme/colors.dart';
import 'package:theme_mode_handler/theme_mode_handler.dart';

import 'api/api.dart';
import 'model/series.dart';
import 'settings/settings_saving/settings_savings.dart';

Future<void> main() async {
  await initializeDateFormatting(null, null);
  var locale = await findSystemLocale();
  Intl.systemLocale = locale;
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ThemeModeHandler(
      manager: ThemeSaver(),
      defaultTheme: ThemeMode.system,
      builder: (themeMode) => MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'Flutter Demo',
        theme: ThemeData(
          useMaterial3: true,
          colorSchemeSeed: RaspiColors.SEED,
          brightness: Brightness.light,
        ),
        darkTheme: ThemeData(
          useMaterial3: true,
          colorSchemeSeed: RaspiColors.SEED,
          brightness: Brightness.dark,
        ),
        themeMode: themeMode,
        home: const HomePage(),
      ),
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({
    super.key,
  });

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  late Api api;
  Map<String, Series> series = {};
  Map<String, DateTime> start = {};
  Map<String, DateTime> end = {};

  @override
  void initState() {
    super.initState();
    fetchSeries();
  }

  Future<void> fetchSeries() async {
    DateTime defaultStart = DateTime.now().subtract(const Duration(days: 2));
    DateTime defaultEnd = DateTime.now();

    var host = await SettingsSaving.loadServerUrl() ?? "";
    var credentials = await SettingsSaving.loadServerCredentials();
    api = Api(host: host, credentials: credentials);
    for (var s in await api.fetchSeries()) {
      series[s.id] = s;
      start[s.category] = defaultStart;
      end[s.category] = defaultEnd;
    }
    var records = await api.fetchRecords(
        defaultStart, defaultEnd, series.keys.toList(growable: false));

    setState(() {
      for (var entry in records.entries) {
        series[entry.key]!.records = entry.value;
      }
    });
  }

  Future<void> updateSeries() async {
    DateTime defaultStart = DateTime.now().subtract(const Duration(days: 2));
    DateTime defaultEnd = DateTime.now();

    start.updateAll((key, value) => defaultStart);
    end.updateAll((key, value) => defaultEnd);

    var records = await api.fetchRecords(
        defaultStart, defaultEnd, series.keys.toList(growable: false));

    setState(() {
      for (var entry in records.entries) {
        series[entry.key]!.records = entry.value;
      }
    });
  }

  Future<void> fetchPreviousDay(String category) async {
    var filteredSeries = series.entries
        .where((entry) => entry.value.category == category)
        .map((entry) => entry.key)
        .toList(growable: false);
    var newStart = start[category]!.subtract(const Duration(days: 1));
    var records =
        await api.fetchRecords(newStart, start[category]!, filteredSeries);
    setState(() {
      start[category] = newStart;
      for (var entry in records.entries) {
        series[entry.key]!.records.insertAll(0, entry.value);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    var categories = series.values.map((s) => s.category).toSet();
    var intSeries =
        series.values.where((s) => s.id == "ds18b20_temp").firstOrNull;
    var extSeries = series.values.where((s) => s.id == "ext_temp").firstOrNull;

    return DefaultTabController(
        length: categories.length,
        child: Scaffold(
            appBar: AppBar(
                title: const Text("Température"),
                actions: [
                  // IconButton(
                  //   icon: const Icon(Icons.zoom_in_map_rounded),
                  //   onPressed: () {
                  //     context
                  //         .read<TemperatureBloc>()
                  //         .add(TemperatureRangeResetRequested());
                  //   },
                  // ),
                  IconButton(
                    icon: const Icon(Icons.refresh_rounded),
                    onPressed: () {
                      updateSeries();
                    },
                  ),
                  IconButton(
                    icon: const Icon(Icons.settings_rounded),
                    onPressed: () {
                      Navigator.of(context).push(MaterialPageRoute(
                          builder: (context) => const SettingsPage()));
                    },
                  ),
                ],
                bottom: TabBar(
                  tabs: categories.map((c) => Tab(text: c)).toList(),
                )),
            body: Column(
              mainAxisSize: MainAxisSize.max,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    Column(
                      children: [
                        Text(intSeries?.name ?? "-",
                            style: TextStyle(
                                color: intSeries?.color ?? Colors.grey,
                                fontSize: 16)),
                        Text(
                            "${intSeries?.records.lastOrNull?.value.toStringAsFixed(1) ?? "-.-"}°C",
                            style: const TextStyle(fontSize: 24)),
                      ],
                    ),
                    Column(
                      children: [
                        Text(extSeries?.name ?? "-",
                            style: TextStyle(
                                color: extSeries?.color ?? Colors.grey,
                                fontSize: 16)),
                        Text(
                            "${extSeries?.records.lastOrNull?.value.toStringAsFixed(1) ?? "-.-"}°C",
                            style: const TextStyle(fontSize: 24)),
                      ],
                    ),
                  ],
                ),
                Expanded(
                  child: TabBarView(
                    children: categories
                        .map((c) => Plot(
                              series:
                                  series.values.where((s) => s.category == c),
                              start: start[c]!,
                              end: end[c]!,
                              fetchPreviousDay: () {
                                fetchPreviousDay(c);
                              },
                            ))
                        .toList(),
                  ),
                )
              ],
            )));
  }
}
