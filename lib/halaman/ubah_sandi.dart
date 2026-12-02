import 'package:flutter/material.dart';

import '../layanan/api.dart';
import '../tema.dart';

// Ubah kata sandi dari halaman Akun: kata sandi lama, kata sandi baru, dan konfirmasi kata sandi baru.
class HalamanUbahSandi extends StatefulWidget {
  const HalamanUbahSandi({super.key, required this.api, required this.onSesiBerakhir});

  final Api api;
  final VoidCallback onSesiBerakhir;

  @override
  State<HalamanUbahSandi> createState() => _HalamanUbahSandiState();
}

class _HalamanUbahSandiState extends State<HalamanUbahSandi> {
  final _form = GlobalKey<FormState>();
  final _lama = TextEditingController();
  final _baru = TextEditingController();
  final _konfirmasi = TextEditingController();
  // Kolom yang sedang ditampilkan isinya (ikon mata), per kolom.
  final Set<TextEditingController> _terlihat = {};
  bool _memproses = false;
  String? _galat;

  @override
  void dispose() {
    _lama.dispose();
    _baru.dispose();
    _konfirmasi.dispose();
    super.dispose();
  }

  Future<void> _simpan() async {
    setState(() => _galat = null);
    if (!_form.currentState!.validate()) return;
    setState(() => _memproses = true);
    try {
      final pesan = await widget.api.ubahSandi(_lama.text, _baru.text, _konfirmasi.text);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(pesan)));
      Navigator.of(context).pop();
    } on GagalApi catch (e) {
      if (e.sesiBerakhir) {
        if (mounted) Navigator.of(context).pop();
        widget.onSesiBerakhir();
        return;
      }
      setState(() {
        _galat = e.pesan;
        _memproses = false;
      });
    }
  }

  Widget _kolom(TextEditingController kontrol, String label, Iterable<String> isiOtomatis,
      String? Function(String?) periksa) {
    final terlihat = _terlihat.contains(kontrol);
    return TextFormField(
      controller: kontrol,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: const Icon(Icons.lock_outline),
        suffixIcon: IconButton(
          tooltip: terlihat ? 'Sembunyikan kata sandi' : 'Tampilkan kata sandi',
          icon: Icon(terlihat ? Icons.visibility_off_outlined : Icons.visibility_outlined),
          onPressed: () => setState(() => terlihat ? _terlihat.remove(kontrol) : _terlihat.add(kontrol)),
        ),
      ),
      obscureText: !terlihat,
      autofillHints: isiOtomatis,
      validator: periksa,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Ubah kata sandi')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Kotak(
              padding: const EdgeInsets.all(20),
              child: Form(
                key: _form,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (_galat != null) ...[
                      PesanGalat(_galat!),
                      const SizedBox(height: 16),
                    ],
                    _kolom(_lama, 'Kata sandi lama', const [AutofillHints.password],
                        (isi) => (isi == null || isi.isEmpty) ? 'Kata sandi lama wajib diisi.' : null),
                    const SizedBox(height: 14),
                    _kolom(_baru, 'Kata sandi baru', const [AutofillHints.newPassword], (isi) {
                      if (isi == null || isi.isEmpty) return 'Kata sandi baru wajib diisi.';
                      if (isi.length < 8) return 'Kata sandi baru minimal 8 karakter.';
                      if (isi == _lama.text) return 'Kata sandi baru harus berbeda dari kata sandi lama.';
                      return null;
                    }),
                    const SizedBox(height: 14),
                    _kolom(_konfirmasi, 'Konfirmasi kata sandi baru', const [AutofillHints.newPassword],
                        (isi) => isi != _baru.text ? 'Konfirmasi kata sandi baru tidak sama.' : null),
                    const SizedBox(height: 10),
                    const Text('Setelah diganti, email pemberitahuan dikirim ke email akun Anda.',
                        style: TextStyle(fontSize: 12, color: Warna.tintaLembut)),
                    const SizedBox(height: 20),
                    FilledButton(
                      onPressed: _memproses ? null : _simpan,
                      child: Text(_memproses ? 'Menyimpan...' : 'Simpan kata sandi'),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
