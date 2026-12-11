import '../../core/widgets/responsive_layout.dart';
import 'dart:convert';
import 'package:csv/csv.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import 'customer_api.dart';
import 'customer_form_screen.dart';

class CustomerListScreen extends StatefulWidget {
  const CustomerListScreen({super.key});
  @override
  State<CustomerListScreen> createState() => _CustomerListScreenState();
}

class _CustomerListScreenState extends State<CustomerListScreen> {
  final _api = CustomerApi();
  final _search = TextEditingController();
  List<Map<String, dynamic>> _customers = [];
  bool _loading = true, _uploading = false;
  String? _error;

  @override
  void initState() { super.initState(); _load(); }
  @override
  void dispose() { _search.dispose(); super.dispose(); }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try { _customers = await _api.fetchCustomers(search: _search.text.trim()); }
    catch (e) { _error = e.toString(); }
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _add() async {
    final saved = await Navigator.push<bool>(context, MaterialPageRoute(builder: (_) => const CustomerFormScreen()));
    if (saved == true) _load();
  }

  Future<void> _bulkUpload() async {
    try {
      final result = await FilePicker.platform.pickFiles(type: FileType.custom, allowedExtensions: ['csv'], withData: true);
      if (result == null) return;
      final bytes = result.files.single.bytes;
      if (bytes == null) throw Exception('Could not read the selected CSV file');
      final rows = const CsvToListConverter(eol: '\n').convert(utf8.decode(bytes));
      if (rows.length < 2) throw Exception('CSV has no customer rows');
      final headers = rows.first.map((e) => e.toString().trim().toLowerCase()).toList();
      final nameIndex = headers.indexOf('name'), phoneIndex = headers.indexOf('phone');
      if (nameIndex < 0 || phoneIndex < 0) throw Exception('CSV must contain name and phone columns');
      String cell(List<dynamic> row, String key) {
        final i = headers.indexOf(key);
        return i < 0 || i >= row.length ? '' : row[i].toString().trim();
      }
      final customers = <Map<String, dynamic>>[];
      for (final row in rows.skip(1)) {
        if (row.every((v) => v.toString().trim().isEmpty)) continue;
        customers.add({
          'name': cell(row, 'name'), 'phone': cell(row, 'phone'),
          'dob': cell(row, 'dob').isEmpty ? null : cell(row, 'dob'),
          'email': cell(row, 'email').isEmpty ? null : cell(row, 'email'),
          'whatsappNumber': cell(row, 'whatsappnumber').isNotEmpty
              ? cell(row, 'whatsappnumber')
              : (cell(row, 'whatsapp_number').isEmpty ? null : cell(row, 'whatsapp_number')),
        });
      }
      if (customers.isEmpty) throw Exception('No customer rows found');
      setState(() => _uploading = true);
      final response = await _api.bulkUpload(customers);
      await _load();
      if (!mounted) return;
      final rejected = response['rejected'] ?? 0;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('Imported ${response['saved']} customers. Rejected: $rejected'),
        duration: const Duration(seconds: 5)));
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    } finally { if (mounted) setState(() => _uploading = false); }
  }

  @override
  Widget build(BuildContext context) => ResponsiveLayout(child: Scaffold(
    appBar: AppBar(title: const Text('Customers'), actions: [
      IconButton(tooltip: 'Refresh', onPressed: _load, icon: const Icon(Icons.refresh)),
      IconButton(tooltip: 'Bulk upload CSV', onPressed: _uploading ? null : _bulkUpload, icon: const Icon(Icons.upload_file)),
    ]),
    floatingActionButton: FloatingActionButton.extended(onPressed: _add, icon: const Icon(Icons.person_add), label: const Text('Add Customer')),
    body: Column(children: [
      Padding(padding: const EdgeInsets.fromLTRB(16, 16, 16, 8), child: TextField(
        controller: _search, onSubmitted: (_) => _load(),
        decoration: InputDecoration(hintText: 'Search name, phone or email', prefixIcon: const Icon(Icons.search),
          suffixIcon: IconButton(icon: const Icon(Icons.search), onPressed: _load)),
      )),
      Padding(padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4), child: Row(children: [
        Text('${_customers.length} customers', style: const TextStyle(fontWeight: FontWeight.w600, color: AppColors.burgundy)),
        const Spacer(),
        // TextButton.icon(onPressed: _uploading ? null : _bulkUpload,
        //   icon: _uploading ? const SizedBox(width:15,height:15,child:CircularProgressIndicator(strokeWidth:2)) : const Icon(Icons.file_upload_outlined),
        //   label: Text(_uploading ? 'Uploading...' : 'Bulk upload CSV')),
      ])),
      Expanded(child: _loading ? const Center(child: CircularProgressIndicator())
        : _error != null ? Center(child: Text(_error!))
        : _customers.isEmpty ? const Center(child: Text('No customers yet. Add your first customer.'))
        : RefreshIndicator(onRefresh: _load, child: ListView.separated(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 90), itemCount: _customers.length,
          separatorBuilder: (_, __) => const SizedBox(height: 8),
          itemBuilder: (_, i) {
            final c = _customers[i];
            return Card(child: ListTile(
              leading: CircleAvatar(backgroundColor: AppColors.cream, child: Text((c['name'] ?? '?').toString().substring(0,1).toUpperCase(), style: const TextStyle(color: AppColors.burgundy, fontWeight: FontWeight.bold))),
              title: Text(c['name'] ?? ''),
              subtitle: Text([
                c['phone'] ?? '',
                if ((c['email'] ?? '').toString().isNotEmpty) c['email'],
                if ((c['whatsappNumber'] ?? '').toString().isNotEmpty) 'WhatsApp: ${c['whatsappNumber']}',
                if ((c['dob'] ?? '').toString().isNotEmpty) 'DOB: ${c['dob']}',
              ].join('\n')),
              isThreeLine: true,
            ));
          },
        )),
      ),
    ]),
  ));
}
