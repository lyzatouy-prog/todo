import 'package:flutter/material.dart';
import 'package:hive/hive.dart';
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
  var collection;
  var box;
  var data = [];

  var update_id = null;
  var update_title;

  TextEditingController? controller_title = TextEditingController();

  @override
  void initState() {
    super.initState();
    on_read();
  }

  Future<void> on_read() async {
    collection = await BoxCollection.open("db", {"data"});
    box = await collection.openBox("data");
    data = await box.get("tasks") ?? [];
    // print(data);
    setState(() {});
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
                if (update_id != d["id"]) ...[
                  //
                  Text("${d["title"]}", style: TextStyle(fontSize: 20)),
                  //
                  Spacer(),
                  IconButton(
                    onPressed: () => on_update(d["id"]),
                    icon: Icon(Icons.edit),
                  ), // IconButton
                  IconButton(
                    onPressed: () => on_delete(d["id"]),
                    icon: Icon(Icons.delete),
                  ), // IconButton
                ] else ...[
                  Expanded(
                    child: TextField(controller: controller_title), // TextField
                  ), // Expanded
                  IconButton(
                    onPressed: on_close,
                    icon: Icon(Icons.close),
                  ), // IconButton
                  IconButton(
                    onPressed: on_save,
                    icon: Icon(Icons.check),
                  ), // IconButton
                ],
                //
                SizedBox(width: 20),
              ],
            ), // Row
        ],
      ), // ListView
      floatingActionButton: FloatingActionButton(
        onPressed: on_create,
        child: Icon(Icons.add),
      ), // FloatingActionButton
    ); // Scaffold
  }

  void on_create() {
    data.add({
      "id": DateTime.now().millisecondsSinceEpoch,
      "title": "New ${DateTime.now().millisecondsSinceEpoch}",
    });
    box.put("tasks", data);
    setState(() {});
  }

  void on_delete(id) {
    data.removeWhere((e) => e["id"] == id);
    box.put("tasks", data);
    setState(() {});
  }

  void on_update(id) {
    //
    print(id);
    update_id = id;
    update_title = data.firstWhere((e) => e["id"] == id)["title"];
    controller_title?.text = update_title;
    setState(() {});
  }

  void on_close() {
    update_id = null;
    setState(() {});
  }

  void on_save() {
    update_title = controller_title?.text;
    data.firstWhere((e) => e["id"] == update_id)["title"] = update_title;
    box.put("tasks", data);
    update_id = null;
    setState(() {});
  }
}
