import 'package:flutter/material.dart'; 
import 'database_helper.dart'; 
// Here we are using a global variable. You can use something like 
// get_it in a production app. 
final dbHelper = DatabaseHelper(); 
Future<void> main() async { 
  WidgetsFlutterBinding.ensureInitialized(); 
  // initialize the database 
  await dbHelper.init(); 
  runApp(const MyApp()); 
} 
class MyApp extends StatelessWidget { 
  const MyApp({super.key}); 
  @override 
  Widget build(BuildContext context) { 
    return MaterialApp( 
      title: 'SQFlite Demo', 
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          ),
        ),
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
  final TextEditingController _idController = TextEditingController();
  List<Map<String, dynamic>> _rows = [];
  Map<String, dynamic>? _lastQueried;
  String? _status;
  bool _loading = false;

  @override
  void dispose() {
    _idController.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _refreshRows();
  }

  Future<void> _refreshRows() async {
    setState(() => _loading = true);
    final allRows = await dbHelper.queryAllRows();
    setState(() {
      _rows = allRows;
      _loading = false;
    });
  }

  // homepage layout 
  @override 
  Widget build(BuildContext context) { 
    return Scaffold(
      appBar: AppBar(
        title: const Text('sqflite'),
        backgroundColor: Theme.of(context).colorScheme.primary,
        foregroundColor: Theme.of(context).colorScheme.onPrimary,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _idController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Record ID',
                      hintText: 'Enter ID to query or delete',
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                ElevatedButton(onPressed: _queryById, child: const Text('Find')),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ElevatedButton(onPressed: _insert, child: const Text('Insert')),
                ElevatedButton(onPressed: _refreshRows, child: const Text('Refresh')),
                ElevatedButton(onPressed: _query, child: const Text('Query all')),
                ElevatedButton(onPressed: _update, child: const Text('Update')),
                ElevatedButton(onPressed: _delete, child: const Text('Delete last')),
                ElevatedButton(
                  onPressed: _confirmDeleteAll,
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
                  child: const Text('Delete all'),
                ),
              ],
            ),
            const SizedBox(height: 16),
            if (_status != null)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 6.0),
                child: Text(_status!, style: TextStyle(color: Theme.of(context).colorScheme.tertiary)),
              ),
            if (_lastQueried != null)
              Card(
                elevation: 2,
                margin: const EdgeInsets.symmetric(vertical: 8),
                child: Padding(
                  padding: const EdgeInsets.all(12.0),
                  child: Row(
                    children: [
                      const Icon(Icons.search, size: 20),
                      const SizedBox(width: 8),
                      Expanded(child: Text('Last queried: ${_lastQueried.toString()}')),
                    ],
                  ),
                ),
              ),
            const SizedBox(height: 12),
            const Divider(),
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : _rows.isEmpty
                      ? const Center(child: Text('No rows'))
                      : ListView.builder(
                          itemCount: _rows.length,
                          itemBuilder: (context, index) {
                            final row = _rows[index];
                            return Card(
                              margin: const EdgeInsets.symmetric(vertical: 6),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                              child: ListTile(
                                leading: CircleAvatar(
                                  backgroundColor: Theme.of(context).colorScheme.primaryContainer,
                                  foregroundColor: Theme.of(context).colorScheme.onPrimaryContainer,
                                  child: Text(row[DatabaseHelper.columnId].toString()),
                                ),
                                title: Text(row[DatabaseHelper.columnName].toString()),
                                subtitle: Text('age: ${row[DatabaseHelper.columnAge]}'),
                              ),
                            );
                          },
                        ),
            ),
          ],
        ),
      ),
    );
  } 

  // Button onPressed methods 
  Future<void> _insert() async { 
    // row to insert 
    Map<String, dynamic> row = { 
      DatabaseHelper.columnName: 'Bob', 
      DatabaseHelper.columnAge: 23 
    }; 
    final id = await dbHelper.insert(row); 
    await _refreshRows();
    setState(() => _status = 'Inserted row id: $id');
    debugPrint('inserted row id: $id');
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Inserted row id: $id')));
  } 

  Future<void> _query() async {
    await _refreshRows();
    setState(() => _status = 'Refreshed ${_rows.length} row(s)');
    debugPrint('query all rows: $_rows');
  }

  Future<void> _queryById() async {
    final text = _idController.text.trim();
    final id = int.tryParse(text);
    if (id == null) {
      setState(() => _status = 'Invalid id: "$text"');
      debugPrint('Invalid id: "$text"');
      return;
    }
    final row = await dbHelper.queryRow(id);
    setState(() {
      _lastQueried = row;
      _status = row == null ? 'No row found with id $id' : 'Found row $id';
    });
    debugPrint('row $id: $row');
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(_status!)));
  }

  Future<void> _update() async { 
    // row to update 
    Map<String, dynamic> row = { 
      DatabaseHelper.columnId: 1, 
      DatabaseHelper.columnName: 'Mary', 
      DatabaseHelper.columnAge: 32 
    }; 
    final rowsAffected = await dbHelper.update(row); 
    debugPrint('updated $rowsAffected row(s)'); 
  } 

  Future<void> _delete() async { 
    // Assuming that the number of rows is the id for the last row. 
    final id = await dbHelper.queryRowCount(); 
    final rowsDeleted = await dbHelper.delete(id); 
    await _refreshRows();
    setState(() => _status = 'deleted $rowsDeleted row(s): row $id');
    debugPrint('deleted $rowsDeleted row(s): row $id');
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Deleted row $id')));
  } 

  Future<void> _deleteAll() async {
    final deleted = await dbHelper.deleteAll();
    await _refreshRows();
    setState(() => _status = 'deleted all rows: $deleted');
    debugPrint('deleted all rows: $deleted');
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Deleted all rows: $deleted')));
  }

  Future<void> _confirmDeleteAll() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete all records?'),
        content: const Text('This will remove all records permanently.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Delete')),
        ],
      ),
    );
    if (ok == true) {
      await _deleteAll();
    }
  }
} 