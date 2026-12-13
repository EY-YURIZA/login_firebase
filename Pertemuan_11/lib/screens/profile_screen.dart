import 'package:flutter/material.dart';
import 'package:Pertemuan_11/api/api_service.dart';
import 'package:Pertemuan_11/models/user_profile.dart';

/// Halaman ubah profil mahasiswa (PUT /api/me).
class ProfileScreen extends StatefulWidget {
  final UserProfile profile;
  const ProfileScreen({super.key, required this.profile});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameCtrl;
  late final TextEditingController _nimCtrl;
  late final TextEditingController _prodiCtrl;
  late final TextEditingController _angkatanCtrl;
  late final TextEditingController _phoneCtrl;

  bool _saving = false;
  Map<String, String> _fieldErrors = {};

  @override
  void initState() {
    super.initState();
    final p = widget.profile;
    _nameCtrl = TextEditingController(text: p.name ?? '');
    _nimCtrl = TextEditingController(text: p.nim ?? '');
    _prodiCtrl = TextEditingController(text: p.prodi ?? '');
    _angkatanCtrl = TextEditingController(text: p.angkatan?.toString() ?? '');
    _phoneCtrl = TextEditingController(text: p.phone ?? '');
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _nimCtrl.dispose();
    _prodiCtrl.dispose();
    _angkatanCtrl.dispose();
    _phoneCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _fieldErrors = {});
    if (!_formKey.currentState!.validate()) return;

    setState(() => _saving = true);
    try {
      final angkatanText = _angkatanCtrl.text.trim();
      final phoneText = _phoneCtrl.text.trim();

      final updated = await ApiService.updateProfile(
        name: _nameCtrl.text.trim(),
        nim: _nimCtrl.text.trim(),
        prodi: _prodiCtrl.text.trim(),
        angkatan: angkatanText.isEmpty ? null : int.tryParse(angkatanText),
        phone: phoneText.isEmpty ? null : phoneText,
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Profil berhasil diperbarui')),
      );
      Navigator.pop(context, updated);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _fieldErrors = e.fieldErrors);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message), backgroundColor: Colors.red),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Ubah Profil')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            TextFormField(
              controller: _nameCtrl,
              decoration: InputDecoration(
                labelText: 'Nama Lengkap',
                errorText: _fieldErrors['name'],
                border: const OutlineInputBorder(),
              ),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Nama wajib diisi' : null,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _nimCtrl,
              decoration: InputDecoration(
                labelText: 'NIM',
                errorText: _fieldErrors['nim'],
                border: const OutlineInputBorder(),
              ),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'NIM wajib diisi' : null,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _prodiCtrl,
              decoration: InputDecoration(
                labelText: 'Program Studi',
                errorText: _fieldErrors['prodi'],
                border: const OutlineInputBorder(),
              ),
              validator: (v) => (v == null || v.trim().isEmpty)
                  ? 'Program Studi wajib diisi'
                  : null,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _angkatanCtrl,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: 'Angkatan (contoh: 2024)',
                errorText: _fieldErrors['angkatan'],
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _phoneCtrl,
              keyboardType: TextInputType.phone,
              decoration: InputDecoration(
                labelText: 'No. HP',
                errorText: _fieldErrors['phone'],
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: _saving ? null : _save,
              icon: _saving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.save),
              label: Text(_saving ? 'Menyimpan...' : 'Simpan Profil'),
            ),
          ],
        ),
      ),
    );
  }
}