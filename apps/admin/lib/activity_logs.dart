import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'audit_service.dart';

class ActivityLogsPage extends StatefulWidget {
  const ActivityLogsPage({super.key, this.loadEvents});
  final Stream<QuerySnapshot<Map<String, dynamic>>> Function(
    String search, String module, String role, String status,
    DocumentSnapshot<Map<String, dynamic>>? cursor,
  )? loadEvents;
  @override
  State<ActivityLogsPage> createState() => _ActivityLogsPageState();
}

class _ActivityLogsPageState extends State<ActivityLogsPage> {
  static const pageSize = 50;
  final _search = TextEditingController();
  final List<DocumentSnapshot<Map<String, dynamic>>?> _cursors = [null];
  Timer? _debounce;
  String _term = '', _module = '', _role = '', _status = '';
  late Stream<QuerySnapshot<Map<String, dynamic>>> _stream = _events();

  Stream<QuerySnapshot<Map<String, dynamic>>> _events() =>
      widget.loadEvents?.call(_term, _module, _role, _status, _cursors.last) ?? _query().snapshots();

  Query<Map<String, dynamic>> _query() {
    Query<Map<String, dynamic>> query = FirebaseFirestore.instance.collection('activity_logs');
    if (_module.isNotEmpty) query = query.where('module', isEqualTo: _module);
    if (_role.isNotEmpty) query = query.where('userRole', isEqualTo: _role);
    if (_status.isNotEmpty) query = query.where('status', isEqualTo: _status);
    if (_term.length >= 2) query = query.where('searchTokens', arrayContains: _term);
    query = query.orderBy('createdAt', descending: true);
    if (_cursors.last != null) query = query.startAfterDocument(_cursors.last!);
    return query.limit(pageSize);
  }

  void _reload({bool reset = false}) {
    if (reset) { _cursors..clear()..add(null); }
    setState(() => _stream = _events());
  }

  @override
  void dispose() { _debounce?.cancel(); _search.dispose(); super.dispose(); }

  Widget _filter(String label, String value, List<String> choices, ValueChanged<String> changed) =>
      SizedBox(width: 155, child: DropdownButtonFormField<String>(
        isExpanded: true,
        key: ValueKey('$label:$value'),
        initialValue: value,
        decoration: InputDecoration(labelText: label, border: const OutlineInputBorder()),
        items: [DropdownMenuItem(value: '', child: Text('All ${label.toLowerCase()}', overflow: TextOverflow.ellipsis)),
          ...choices.map((item) => DropdownMenuItem(value: item, child: Text(item, overflow: TextOverflow.ellipsis)))],
        onChanged: (next) { changed(next ?? ''); _reload(reset: true); },
      ));

  String _time(dynamic stamp) {
    if (stamp is! Timestamp) return 'Saving...';
    final d = stamp.toDate().toUtc().add(const Duration(hours: 8));
    String pad(int n) => n.toString().padLeft(2, '0');
    return '${d.year}-${pad(d.month)}-${pad(d.day)}\n${pad(d.hour)}:${pad(d.minute)}:${pad(d.second)}';
  }

  Widget _statusLabel(String status) => Text(status,
    style: TextStyle(fontWeight: FontWeight.w600,
      color: status == 'failure' ? const Color(0xFFB42318) :
      status == 'success' ? const Color(0xFF18704A) : const Color(0xFF2563EB)));

  void _details(QueryDocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data();
    showDialog(context: context, builder: (context) => AlertDialog(
      title: const Text('Activity details'),
      content: SizedBox(width: 500, child: SingleChildScrollView(child: SelectableText(
        'Event ID: ${doc.id}\n\nUser: ${d['userName']}\nEmail: ${d['userEmail']}\n'
        'User ID: ${d['userId']}\nRole: ${d['userRole']}\n\n'
        'Module: ${d['module']}\nAction: ${d['action']}\nDescription: ${d['description']}\n'
        'Record ID: ${d['recordId']}\nStatus: ${d['status']}\n'
        'Date/time (Manila): ${_time(d['createdAt'])}\nNotification ID: ${d['notificationId']}',
      ))),
      actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Close'))],
    ));
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, bounds) {
    final compact = bounds.maxWidth < 700;
    return Padding(padding: EdgeInsets.all(compact ? 16 : 28), child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Activity Logs', style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        const Text('Account activity and system actions. Records are read-only. Earlier actions are not backfilled.'),
        const SizedBox(height: 20),
        Wrap(spacing: 12, runSpacing: 14, children: [
          SizedBox(width: compact ? bounds.maxWidth - 32 : 285, child: TextField(
            controller: _search, maxLength: 48,
            decoration: const InputDecoration(labelText: 'Search name, action or record ID',
              helperText: 'Start with at least 2 characters', counterText: '',
              prefixIcon: Icon(Icons.search), border: OutlineInputBorder()),
            onChanged: (text) { _debounce?.cancel(); _debounce = Timer(const Duration(milliseconds: 400), () {
              _term = normalizeAuditSearch(text); _reload(reset: true);
            }); },
          )),
          _filter('Modules', _module, (auditActions.values.map((a) => a.module).toSet().toList()..sort()), (v) => _module = v),
          _filter('Roles', _role, const ['admin', 'user'], (v) => _role = v),
          _filter('Statuses', _status, const ['success', 'failure', 'info'], (v) => _status = v),
          TextButton.icon(onPressed: () {
            _debounce?.cancel(); _search.clear(); _term = ''; _module = ''; _role = ''; _status = ''; _reload(reset: true);
          }, icon: const Icon(Icons.filter_alt_off_outlined), label: const Text('Reset filters')),
        ]),
        const SizedBox(height: 16),
        Expanded(child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(stream: _stream, builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
              const Text('Could not load activity logs. Check your connection and administrator access.', textAlign: TextAlign.center),
              TextButton(onPressed: _reload, child: const Text('Retry')),
            ]));
          }
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
          final docs = snapshot.data!.docs;
          return Column(children: [
            Row(children: [
              Expanded(child: Text('${docs.length} records on page ${_cursors.length} | Live updates')),
              IconButton(tooltip: 'Previous page', onPressed: _cursors.length > 1 ? () {
                _cursors.removeLast(); _reload();
              } : null, icon: const Icon(Icons.chevron_left)),
              IconButton(tooltip: 'Next page', onPressed: docs.length == pageSize ? () {
                _cursors.add(docs.last); _reload();
              } : null, icon: const Icon(Icons.chevron_right)),
            ]),
            Expanded(child: docs.isEmpty ? const Center(child: Text('No matching activity logs.')) :
              compact ? ListView.separated(itemCount: docs.length,
                separatorBuilder: (_, _) => const SizedBox(height: 8),
                itemBuilder: (context, i) {
                  final d = docs[i].data();
                  return Card(child: ListTile(onTap: () => _details(docs[i]),
                    title: Text(d['description']?.toString() ?? ''),
                    subtitle: Text('${d['userName']} | ${d['userRole']}\n${d['module']} | ${_time(d['createdAt'])}'),
                    trailing: _statusLabel(d['status']?.toString() ?? '')));
                }) : SingleChildScrollView(child: SingleChildScrollView(scrollDirection: Axis.horizontal,
                  child: DataTable(showCheckboxColumn: false, columns: const [
                    DataColumn(label: Text('Date/time (Manila)')), DataColumn(label: Text('User / role')),
                    DataColumn(label: Text('Module')), DataColumn(label: Text('Action / details')),
                    DataColumn(label: Text('Status')),
                  ], rows: docs.map((doc) {
                    final d = doc.data();
                    return DataRow(onSelectChanged: (_) => _details(doc), cells: [
                      DataCell(Text(_time(d['createdAt']))),
                      DataCell(SizedBox(width: 175, child: Text('${d['userName']}\n${d['userRole']}', maxLines: 2, overflow: TextOverflow.ellipsis))),
                      DataCell(Text(d['module']?.toString() ?? '')),
                      DataCell(SizedBox(width: 240, child: Text(d['description']?.toString() ?? '', maxLines: 2, overflow: TextOverflow.ellipsis))),
                      DataCell(_statusLabel(d['status']?.toString() ?? '')),
                    ]);
                  }).toList()),
                )),
            ),
          ]);
        })),
      ],
    ));
  });
}
