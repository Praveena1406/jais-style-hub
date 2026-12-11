import '../../core/widgets/responsive_layout.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../core/theme/app_colors.dart';
import 'customer_api.dart';

class CustomerFormScreen extends StatefulWidget {
  const CustomerFormScreen({super.key});
  @override
  State<CustomerFormScreen> createState() => _CustomerFormScreenState();
}

class _CustomerFormScreenState extends State<CustomerFormScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _email = TextEditingController();
  final _whatsapp = TextEditingController();
  final _dob = TextEditingController();
  bool _saving = false;
  final _api = CustomerApi();

  @override
  void dispose() {
    _name.dispose(); _phone.dispose(); _email.dispose(); _whatsapp.dispose(); _dob.dispose();
    super.dispose();
  }

  Future<void> _pickDob() async {
    final picked = await showDatePicker(
      context: context, firstDate: DateTime(1900), lastDate: DateTime.now(),
      initialDate: DateTime(2000), helpText: 'Select date of birth',
    );
    if (picked != null) _dob.text = DateFormat('yyyy-MM-dd').format(picked);
    if (mounted) setState(() {});
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      await _api.saveCustomer({
        'name': _name.text.trim(), 'phone': _phone.text.trim(),
        'dob': _dob.text.trim().isEmpty ? null : _dob.text.trim(),
        'email': _email.text.trim().isEmpty ? null : _email.text.trim(),
        'whatsappNumber': _whatsapp.text.trim().isEmpty ? null : _whatsapp.text.trim(),
      });
      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => ResponsiveLayout(child: Scaffold(
    appBar: AppBar(title: const Text('Add Customer')),
    body: SafeArea(child: Center(child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 620),
      child: Form(key: _form, child: ListView(padding: const EdgeInsets.all(20), children: [
        const Text('Customer information', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: AppColors.burgundy)),
        const SizedBox(height: 18),
        TextFormField(controller: _name, textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(labelText: 'Customer name *', prefixIcon: Icon(Icons.person_outline)),
          validator: (v) => (v == null || v.trim().isEmpty) ? 'Enter customer name' : null),
        const SizedBox(height: 14),
        TextFormField(controller: _phone, keyboardType: TextInputType.phone,
          decoration: const InputDecoration(labelText: 'Phone number *', prefixIcon: Icon(Icons.phone)),
          validator: (v) => (v == null || !RegExp(r'^[0-9+\-\s()]{7,20}$').hasMatch(v.trim())) ? 'Enter a valid phone number' : null),
        const SizedBox(height: 14),
        TextFormField(controller: _dob, readOnly: true, onTap: _pickDob,
          decoration: const InputDecoration(labelText: 'Date of birth (optional)', prefixIcon: Icon(Icons.calendar_month), suffixIcon: Icon(Icons.arrow_drop_down))),
        const SizedBox(height: 14),
        TextFormField(controller: _email, keyboardType: TextInputType.emailAddress,
          decoration: const InputDecoration(labelText: 'Gmail / Email (optional)', prefixIcon: Icon(Icons.email_outlined)),
          validator: (v) => v != null && v.trim().isNotEmpty && !RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(v.trim()) ? 'Enter a valid email' : null),
        const SizedBox(height: 14),
        TextFormField(controller: _whatsapp, keyboardType: TextInputType.phone,
          decoration: const InputDecoration(labelText: 'WhatsApp number (optional)', prefixIcon: Icon(Icons.chat_outlined))),
        const SizedBox(height: 24),
        SizedBox(height: 50, child: ElevatedButton.icon(
          onPressed: _saving ? null : _save,
          icon: _saving ? const SizedBox(width:18,height:18,child:CircularProgressIndicator(strokeWidth:2)) : const Icon(Icons.save),
          label: Text(_saving ? 'Saving...' : 'Save Customer'))),
      ])),
    ))),
  ));
}
