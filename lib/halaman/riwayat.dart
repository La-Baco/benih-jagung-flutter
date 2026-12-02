import 'dart:async';

import 'package:flutter/material.dart';

import '../layanan/api.dart';
import '../tema.dart';
import '../widget/kartu_hasil.dart';

// Halaman Riwayat Klasifikasi (Gambar 3.16a): hanya riwayat milik petani yang masuk.
class HalamanRiwayat extends StatefulWidget {
  const HalamanRiwayat({super.key, required this.api, required this.onSesiBerakhir});

  final Api api;
  final VoidCallback onSesiBerakhir;

  @override
  State<HalamanRiwayat> createState() => _HalamanRiwayatState();
}

class _HalamanRiwayatState extends State<HalamanRiwayat> {
  final List<Riwayat> _isi = [];
  final _kolomCari = TextEditingController();
  Timer? _jedaCari;
  String _cari = '';
  int _halaman = 0;
  int _halamanTerakhir = 1;
  bool _memuat = false;
  String? _galat;
  // Nomor permintaan terakhir. Jawaban permintaan lama (misalnya kata kunci sebelum diketik ulang) diabaikan.
  int _permintaan = 0;

  @override
  void initState() {
    super.initState();
    _muat();
  }

  @override
  void dispose() {
    _jedaCari?.cancel();
    _kolomCari.dispose();
    super.dispose();
  }

  // Pencarian dikirim ke server setelah pengguna berhenti mengetik sebentar.
  void _ketikCari(String isi) {
    _jedaCari?.cancel();
    _jedaCari = Timer(const Duration(milliseconds: 450), () => _terapkanCari(isi));
  }

  void _terapkanCari(String isi) {
    _jedaCari?.cancel();
    if (isi.trim() == _cari) return;
    _cari = isi.trim();
    _muat(ulang: true);
  }

  void _hapusCari() {
    _kolomCari.clear();
    _terapkanCari('');
    setState(() {});
  }

  Future<void> _muat({bool ulang = false}) async {
    if (_memuat && !ulang) return;
    final nomor = ++_permintaan;
    setState(() {
      _memuat = true;
      _galat = null;
    });
    try {
      final hasil = await widget.api.riwayat(halaman: ulang ? 1 : _halaman + 1, cari: _cari);
      if (!mounted || nomor != _permintaan) return;
      setState(() {
        if (ulang) _isi.clear();
        _isi.addAll(hasil.isi);
        _halaman = hasil.halaman;
        _halamanTerakhir = hasil.halamanTerakhir;
      });
    } on GagalApi catch (e) {
      if (nomor != _permintaan) return;
      if (e.sesiBerakhir) {
        widget.onSesiBerakhir();
        return;
      }
      if (mounted) setState(() => _galat = e.pesan);
    } finally {
      if (mounted && nomor == _permintaan) setState(() => _memuat = false);
    }
  }

  Widget _kotakCari() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextField(
        controller: _kolomCari,
        textInputAction: TextInputAction.search,
        decoration: InputDecoration(
          hintText: 'Cari: layak, tidak layak, ID, atau 27/11/2026',
          prefixIcon: const Icon(Icons.search),
          suffixIcon: _kolomCari.text.isEmpty
              ? null
              : IconButton(tooltip: 'Hapus pencarian', icon: const Icon(Icons.close), onPressed: _hapusCari),
        ),
        onChanged: (isi) {
          setState(() {});
          _ketikCari(isi);
        },
        onSubmitted: _terapkanCari,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Riwayat Klasifikasi')),
      body: _isi.isEmpty && _memuat && _cari.isEmpty
          ? const Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [CircularProgressIndicator(), SizedBox(height: 12), Text('Memuat riwayat...')],
              ),
            )
          : RefreshIndicator(
              onRefresh: () => _muat(ulang: true),
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  _kotakCari(),
                  if (_isi.isEmpty && _memuat)
                    const Padding(
                      padding: EdgeInsets.all(16),
                      child: Center(child: CircularProgressIndicator()),
                    )
                  else if (_isi.isEmpty && _galat == null)
                    Kotak(
                      child: Text(
                          _cari.isEmpty
                              ? 'Belum ada riwayat. Hasil setiap klasifikasi benih akan tersimpan di sini.'
                              : 'Tidak ada riwayat yang cocok dengan "$_cari".',
                          style: const TextStyle(color: Warna.tintaLembut)),
                    ),
                  for (final r in _isi) BarisRiwayat(riwayat: r, header: widget.api.headerToken),
                  if (_galat != null) ...[
                    PesanGalat(_galat!),
                    const SizedBox(height: 8),
                    OutlinedButton(onPressed: () => _muat(ulang: _isi.isEmpty), child: const Text('Coba lagi')),
                  ] else if (_halaman < _halamanTerakhir) ...[
                    const SizedBox(height: 8),
                    OutlinedButton(
                      onPressed: _memuat ? null : _muat,
                      child: Text(_memuat ? 'Memuat...' : 'Tampilkan riwayat sebelumnya'),
                    ),
                  ],
                ],
              ),
            ),
    );
  }
}

// Satu baris riwayat: citra, kelas hasil, skor kepercayaan, dan waktu (Gambar 3.15a dan 3.16a).
class BarisRiwayat extends StatelessWidget {
  const BarisRiwayat({super.key, required this.riwayat, required this.header});

  final Riwayat riwayat;
  final Map<String, String> header;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => Navigator.of(context).push(MaterialPageRoute(
        builder: (_) => HalamanDetailRiwayat(riwayat: riwayat, header: header),
      )),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: Warna.garis))),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: SizedBox(width: 56, height: 56, child: _gambar(riwayat, header)),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  LencanaHasil(riwayat.hasil),
                  const SizedBox(height: 4),
                  Text.rich(TextSpan(children: [
                    const TextSpan(text: 'Skor kepercayaan: '),
                    TextSpan(text: formatSkor(riwayat.skor), style: const TextStyle(fontWeight: FontWeight.w700)),
                  ])),
                  Text(formatTanggal(riwayat.waktu), style: const TextStyle(fontSize: 12, color: Warna.tintaLembut)),
                ],
              ),
            ),
            const Icon(Icons.chevron_right, color: Warna.tintaLembut),
          ],
        ),
      ),
    );
  }
}

// Foto riwayat hanya bisa diambil dengan token pemiliknya.
Widget _gambar(Riwayat riwayat, Map<String, String> header) {
  return ColoredBox(
    color: const Color(0xFF222222),
    child: Image.network(
      riwayat.urlGambar,
      headers: header,
      fit: BoxFit.cover,
      cacheWidth: 168,
      semanticLabel: 'Foto benih',
      errorBuilder: (_, _, _) => const Center(
        child: Icon(Icons.broken_image_outlined, color: Colors.white70, semanticLabel: 'Foto tidak dapat dimuat'),
      ),
    ),
  );
}

class HalamanDetailRiwayat extends StatelessWidget {
  const HalamanDetailRiwayat({super.key, required this.riwayat, required this.header});

  final Riwayat riwayat;
  final Map<String, String> header;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Hasil Klasifikasi')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [TampilanHasil(riwayat: riwayat, gambar: NetworkImage(riwayat.urlGambar, headers: header))],
      ),
    );
  }
}
