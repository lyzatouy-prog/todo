import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Hive.initFlutter();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'ToDo',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.blue),
        useMaterial3: true,
      ),
      home: const MyHomePage(),
    );
  }
}

class MyHomePage extends StatefulWidget {
  const MyHomePage({super.key});

  @override
  State<MyHomePage> createState() => _MyHomePageState();
}

class _MyHomePageState extends State<MyHomePage> {
  BoxCollection? collection;
  CollectionBox<dynamic>? box;
  List<Map<String, dynamic>> data = [];
  bool isStorageReady = false;

  int? updateId;
  String updateTitle = '';

  final TextEditingController controllerTitle = TextEditingController();

  @override
  void initState() {
    super.initState();
    onRead();
  }

  Future<void> onRead() async {
    try {
      final openedCollection = await BoxCollection.open("db", {"data"});
      collection = openedCollection;
      box = await openedCollection.openBox("data");
      final storedData = await box!.get("tasks");
      if (!mounted) return;
      setState(() {
        data = storedData is List
            ? storedData
                  .whereType<Map>()
                  .map((item) => Map<String, dynamic>.from(item))
                  .toList()
            : [];
        isStorageReady = true;
      });
    } catch (error) {
      debugPrint("Could not read tasks: $error");
      if (!mounted) return;
      setState(() {
        isStorageReady = true;
      });
    }
  }

  @override
  void dispose() {
    controllerTitle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        title: Text("ToDo"),
      ), // AppBar
      body: ListView(
        children: [
          for (var d in data)
            Row(
              children: [
                if (updateId != d["id"]) ...[
                  Expanded(
                    child: Text(
                      "${d["title"]}",
                      style: const TextStyle(fontSize: 20),
                    ),
                  ),
                  Spacer(),
                  IconButton(
                    onPressed: () => onUpdate(d["id"] as int),
                    icon: const Icon(Icons.edit),
                  ),
                  IconButton(
                    onPressed: () => onDelete(d["id"] as int),
                    icon: const Icon(Icons.delete),
                  ),
                ] else ...[
                  Expanded(
                    child: TextField(
                      controller: controllerTitle,
                      onSubmitted: (_) => onSave(),
                    ),
                  ),
                  IconButton(onPressed: onClose, icon: const Icon(Icons.close)),
                  IconButton(onPressed: onSave, icon: const Icon(Icons.check)),
                ],
                const SizedBox(width: 20),
              ],
            ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: isStorageReady ? onCreate : null,
        child: const Icon(Icons.add),
      ),
    );
  }

  Future<void> onCreate() async {
    if (box == null) return;
    final id = DateTime.now().millisecondsSinceEpoch;
    setState(() {
      data.add({"id": id, "title": "New $id"});
    });
    try {
      await box!.put("tasks", data);
    } catch (error) {
      debugPrint("Could not create task: $error");
    }
  }

  Future<void> onDelete(int id) async {
    if (box == null) return;
    setState(() {
      data.removeWhere((e) => e["id"] == id);
    });
    try {
      await box!.put("tasks", data);
    } catch (error) {
      debugPrint("Could not delete task: $error");
    }
  }

  void onUpdate(int id) {
    updateId = id;
    updateTitle = data.firstWhere((e) => e["id"] == id)["title"].toString();
    controllerTitle.text = updateTitle;
    setState(() {});
  }

  void onClose() {
    updateId = null;
    setState(() {});
  }

  Future<void> onSave() async {
    if (updateId == null || box == null) return;
    updateTitle = controllerTitle.text;
    data.firstWhere((e) => e["id"] == updateId)["title"] = updateTitle;
    try {
      await box!.put("tasks", data);
      if (!mounted) return;
      setState(() {
        updateId = null;
      });
    } catch (error) {
      debugPrint("Could not save task: $error");
      if (!mounted) return;
      setState(() {
        updateId = null;
      });
    }
  }
}
