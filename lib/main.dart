import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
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
  Box<dynamic>? box;
  List<Map<String, dynamic>> data = [];
  bool isStorageReady = false;
  bool isSaving = false;

  int? updateId;

  final TextEditingController controllerTitle = TextEditingController();

  @override
  void initState() {
    super.initState();
    onRead();
  }

  Future<void> onRead() async {
    try {
      await Hive.initFlutter();
      box = await Hive.openBox("todo_tasks");
      dynamic storedData = box!.get("tasks");
      if (kIsWeb) {
        try {
          final oldCollection = await BoxCollection.open("db", {"data"});
          final oldBox = await oldCollection.openBox<dynamic>("data");
          final oldValue = await oldBox.get("tasks");
          if (oldValue != null) {
            try {
              final oldData = _decodeTasks(oldValue);
              if (oldValue is List ||
                  oldValue is Uint8List ||
                  oldValue is ByteBuffer) {
                await box!.put("tasks", oldData);
                storedData = oldData;
              }
            } on FormatException {
              debugPrint("Could not decode previously stored web tasks.");
            }
          }
          oldCollection.close();
        } catch (error) {
          debugPrint("Could not migrate previously stored web tasks: $error");
        }
      }
      final loadedData = _decodeTasks(storedData);
      if (!mounted) return;
      setState(() {
        data = loadedData;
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
                      enabled: !isSaving,
                    ),
                  ),
                  IconButton(
                    onPressed: isSaving ? null : onClose,
                    icon: const Icon(Icons.close),
                  ),
                  IconButton(
                    onPressed: isSaving ? null : onSave,
                    icon: const Icon(Icons.check),
                  ),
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
    if (!_canPersist) return;
    final id = DateTime.now().millisecondsSinceEpoch;
    setState(() {
      data.add({"id": id, "title": "New $id"});
    });
    try {
      await _persistTasks(data);
    } catch (error) {
      debugPrint("Could not create task: $error");
    }
  }

  Future<void> onDelete(int id) async {
    if (!_canPersist) return;
    setState(() {
      data.removeWhere((e) => e["id"] == id);
    });
    try {
      await _persistTasks(data);
    } catch (error) {
      debugPrint("Could not delete task: $error");
    }
  }

  void onUpdate(int id) {
    updateId = id;
    controllerTitle.text = data
        .firstWhere((e) => e["id"] == id)["title"]
        .toString();
    setState(() {});
  }

  void onClose() {
    updateId = null;
    controllerTitle.clear();
    setState(() {});
  }

  Future<void> onSave() async {
    if (updateId == null || !_canPersist) return;
    final id = updateId!;
    final title = controllerTitle.text;
    final updatedData = data
        .map(
          (task) => task["id"] == id
              ? <String, dynamic>{"id": id, "title": title}
              : task,
        )
        .toList();
    setState(() {
      isSaving = true;
    });
    try {
      await _persistTasks(updatedData);
      if (!mounted) return;
      setState(() {
        data = updatedData;
        updateId = null;
        isSaving = false;
      });
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Saved: $title')));
    } catch (error) {
      debugPrint("Could not save task: $error");
      if (!mounted) return;
      setState(() {
        isSaving = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not save the change. Try again.')),
      );
    }
  }

  bool get _canPersist => box != null;

  Future<void> _persistTasks(List<Map<String, dynamic>> tasks) async {
    await box!.put("tasks", tasks);
  }

  List<Map<String, dynamic>> _decodeTasks(dynamic storedData) {
    if (storedData is Uint8List) {
      storedData = jsonDecode(utf8.decode(storedData));
    } else if (storedData is ByteBuffer) {
      storedData = jsonDecode(utf8.decode(storedData.asUint8List()));
    }
    return storedData is List
        ? storedData
              .whereType<Map>()
              .map((item) => Map<String, dynamic>.from(item))
              .toList()
        : [];
  }
}
