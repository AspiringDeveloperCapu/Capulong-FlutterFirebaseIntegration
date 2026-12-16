import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'firebase_options.dart';
import 'student_validation.dart';

/// Host used to reach the local Cloud Firestore emulator.
///
/// - Chrome running on this computer uses `127.0.0.1`.
/// - The Android emulator reaches the host computer through `10.0.2.2`.
String emulatorHost() {
  if (kIsWeb) {
    return '127.0.0.1';
  }
  if (defaultTargetPlatform == TargetPlatform.android) {
    return '10.0.2.2';
  }
  return '127.0.0.1';
}

Future<void> main() async {
  // Section A: initialize Firebase and select the emulator before any record
  // is accessed.
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  final db = FirebaseFirestore.instance;
  db.settings = const Settings(persistenceEnabled: false);
  db.useFirestoreEmulator(emulatorHost(), 8080);

  runApp(StudentRecordsApp(projectId: Firebase.app().options.projectId));
}

class StudentRecordsApp extends StatelessWidget {
  const StudentRecordsApp({super.key, required this.projectId});

  /// Project ID shown in the app; must be the same project the emulator uses.
  final String projectId;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Student Records',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.indigo),
        useMaterial3: true,
      ),
      home: StudentRecordsPage(projectId: projectId),
    );
  }
}

class StudentRecordsPage extends StatefulWidget {
  const StudentRecordsPage({super.key, required this.projectId});

  final String projectId;

  @override
  State<StudentRecordsPage> createState() => _StudentRecordsPageState();
}

class _StudentRecordsPageState extends State<StudentRecordsPage> {
  final TextEditingController _idController = TextEditingController();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _courseController = TextEditingController();
  bool _busy = false;

  FirebaseFirestore get _db => FirebaseFirestore.instance;

  /// The `students` collection. Each Student ID is a document ID.
  CollectionReference<Map<String, dynamic>> get _students =>
      _db.collection('students');

  @override
  void dispose() {
    _idController.dispose();
    _nameController.dispose();
    _courseController.dispose();
    super.dispose();
  }

  void _show(String message, {bool error = false}) {
    if (!mounted) {
      return;
    }
    final ColorScheme scheme = Theme.of(context).colorScheme;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: error ? scheme.error : null,
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 8),
        ),
      );
  }

  /// Shared validation used by both Save and Edit.
  String? _validateForm() {
    return validateStudentDetails(
      studentId: _idController.text,
      name: _nameController.text,
      course: _courseController.text,
    );
  }

  Future<void> _run(Future<void> Function() action) async {
    setState(() => _busy = true);
    try {
      await action();
    } catch (error) {
      _show('Unexpected error: $error', error: true);
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  /// CREATE — `transaction.set`: checks and creates together, so duplicate
  /// Student IDs are rejected.
  Future<void> _save() => _run(() async {
        final String? error = _validateForm();
        if (error != null) {
          _show(error, error: true);
          return;
        }
        final String studentId = _idController.text.trim();
        final String name = _nameController.text.trim();
        final String course = normalizeCourse(_courseController.text);

        try {
          await _db.runTransaction<void>(
            (Transaction transaction) async {
              final DocumentReference<Map<String, dynamic>> ref =
                  _students.doc(studentId);
              final DocumentSnapshot<Map<String, dynamic>> existing =
                  await transaction.get(ref);
              if (existing.exists) {
                throw _DuplicateStudentId(studentId);
              }
              transaction.set(ref, <String, Object>{
                'studentId': studentId,
                'name': name,
                'course': course,
              });
            },
          );
          _show('Saved $studentId • $name • $course');
        } on _DuplicateStudentId catch (duplicate) {
          _show(
            'Student ID ${duplicate.studentId} already exists. '
            'Use Edit to change that record.',
            error: true,
          );
        } catch (error) {
          // The Firestore web SDK wraps exceptions thrown inside a
          // transaction, so the duplicate is also detected by message.
          if (error.toString().contains('Duplicate Student ID')) {
            _show(
              'Student ID $studentId already exists. '
              'Use Edit to change that record.',
              error: true,
            );
          } else {
            rethrow;
          }
        }
      });

  /// READ — `get`: loads one document by its exact Student ID.
  Future<void> _search() => _run(() async {
        final String studentId = _idController.text.trim();
        if (studentId.isEmpty) {
          _show('Enter a Student ID first, then press Search.', error: true);
          return;
        }
        final DocumentSnapshot<Map<String, dynamic>> snapshot =
            await _students.doc(studentId).get();
        if (!snapshot.exists) {
          setState(() {
            _nameController.clear();
            _courseController.clear();
          });
          _show('No record found for $studentId.', error: true);
          return;
        }
        final Map<String, dynamic> data = snapshot.data()!;
        setState(() {
          _nameController.text = (data['name'] ?? '') as String;
          _courseController.text = (data['course'] ?? '') as String;
        });
        _show(
          'Found $studentId • ${data['name']} • ${data['course']}',
        );
      });

  /// UPDATE — `update`: changes name and course on an existing document. The
  /// Student ID stays the same.
  Future<void> _edit() => _run(() async {
        final String? error = _validateForm();
        if (error != null) {
          _show(error, error: true);
          return;
        }
        final String studentId = _idController.text.trim();
        final String name = _nameController.text.trim();
        final String course = normalizeCourse(_courseController.text);

        final DocumentReference<Map<String, dynamic>> ref =
            _students.doc(studentId);
        final DocumentSnapshot<Map<String, dynamic>> existing =
            await ref.get();
        if (!existing.exists) {
          _show(
            'Cannot edit: no record with Student ID $studentId. '
            'Save it first.',
            error: true,
          );
          return;
        }
        await ref.update(<String, Object>{
          'name': name,
          'course': course,
        });
        _show('Updated $studentId • $name • $course');
      });

  /// DELETE — `delete`: removes the selected document after confirmation.
  Future<void> _delete() => _run(() async {
        final String studentId = _idController.text.trim();
        if (studentId.isEmpty) {
          _show('Enter a Student ID first, then press Delete.', error: true);
          return;
        }
        final bool? confirmed = await showDialog<bool>(
          context: context,
          builder: (BuildContext context) => AlertDialog(
            title: Text('Delete $studentId?'),
            content: const Text(
              'This removes the document from the students collection. '
              'This cannot be undone.',
            ),
            actions: <Widget>[
              TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: () => Navigator.of(context).pop(true),
                child: const Text('Delete'),
              ),
            ],
          ),
        );
        if (confirmed != true) {
          _show('Delete cancelled. $studentId is unchanged.');
          return;
        }
        final DocumentReference<Map<String, dynamic>> ref =
            _students.doc(studentId);
        final DocumentSnapshot<Map<String, dynamic>> existing =
            await ref.get();
        if (!existing.exists) {
          _show('No record found for $studentId.', error: true);
          return;
        }
        await ref.delete();
        setState(() {
          _nameController.clear();
          _courseController.clear();
        });
        _show('Deleted $studentId.');
      });

  /// Clears the three fields (plus icon in the app bar).
  void _clearForm() {
    setState(() {
      _idController.clear();
      _nameController.clear();
      _courseController.clear();
    });
  }

  /// First letter of a student name, used for the list avatar.
  String _initial(String value) {
    final String trimmed = value.trim();
    return trimmed.isEmpty ? '?' : trimmed.substring(0, 1).toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Student Records'),
        actions: <Widget>[
          IconButton(
            tooltip: 'Clear form',
            onPressed: _clearForm,
            icon: const Icon(Icons.add),
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: <Widget>[
              // LOCAL EMULATOR label and the project label.
              Card(
                color: scheme.secondaryContainer,
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    children: <Widget>[
                      Chip(
                        avatar: Icon(Icons.storage,
                            size: 18, color: scheme.onSecondaryContainer),
                        label: const Text('LOCAL EMULATOR'),
                        backgroundColor: scheme.tertiaryContainer,
                        side: BorderSide.none,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Project: ${widget.projectId}',
                          style: Theme.of(context).textTheme.bodyMedium,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _idController,
                autocorrect: false,
                decoration: const InputDecoration(
                  labelText: 'Student ID',
                  hintText: '2026-001',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _nameController,
                decoration: const InputDecoration(
                  labelText: 'Student Name',
                  hintText: 'Ana Reyes',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _courseController,
                autocorrect: false,
                decoration: const InputDecoration(
                  labelText: 'Course',
                  hintText: 'BSCS or BSIT',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: <Widget>[
                  FilledButton.icon(
                    onPressed: _busy ? null : _save,
                    icon: const Icon(Icons.save),
                    label: const Text('Save'),
                  ),
                  FilledButton.tonalIcon(
                    onPressed: _busy ? null : _search,
                    icon: const Icon(Icons.search),
                    label: const Text('Search'),
                  ),
                  OutlinedButton.icon(
                    onPressed: _busy ? null : _edit,
                    icon: const Icon(Icons.edit),
                    label: const Text('Edit'),
                  ),
                  OutlinedButton.icon(
                    onPressed: _busy ? null : _delete,
                    icon: const Icon(Icons.delete),
                    label: const Text('Delete'),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              Text(
                'Student list (live from the emulator)',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                stream: _students.orderBy(FieldPath.documentId).snapshots(),
                builder: (
                  BuildContext context,
                  AsyncSnapshot<QuerySnapshot<Map<String, dynamic>>> snapshot,
                ) {
                  if (snapshot.hasError) {
                    return Padding(
                      padding: const EdgeInsets.all(8),
                      child: Text(
                        'Live list error: ${snapshot.error}',
                        style: TextStyle(color: scheme.error),
                      ),
                    );
                  }
                  if (!snapshot.hasData) {
                    return const Padding(
                      padding: EdgeInsets.all(8),
                      child: Center(child: CircularProgressIndicator()),
                    );
                  }
                  final List<QueryDocumentSnapshot<Map<String, dynamic>>>
                      docs = snapshot.data!.docs;
                  if (docs.isEmpty) {
                    return const Padding(
                      padding: EdgeInsets.all(8),
                      child: Text(
                        'No student documents yet. Press Save to create the '
                        'first record.',
                      ),
                    );
                  }
                  return Column(
                    children: docs.map(
                      (QueryDocumentSnapshot<Map<String, dynamic>> doc) {
                        final Map<String, dynamic> data = doc.data();
                        return Card(
                          margin: const EdgeInsets.only(bottom: 8),
                          child: ListTile(
                            leading: CircleAvatar(
                              child: Text(
                                _initial(data['name'] as String? ?? ''),
                              ),
                            ),
                            title: Text(
                              '${data['studentId']} — ${data['name']}',
                            ),
                            subtitle: Text('Course: ${data['course']}'),
                            trailing: Text(
                              'students/${doc.id}',
                              style: Theme.of(context).textTheme.labelSmall,
                            ),
                          ),
                        );
                      },
                    ).toList(),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Thrown by the Save transaction when the Student ID already exists.
class _DuplicateStudentId implements Exception {
  const _DuplicateStudentId(this.studentId);

  final String studentId;

  @override
  String toString() => 'Duplicate Student ID: $studentId';
}
