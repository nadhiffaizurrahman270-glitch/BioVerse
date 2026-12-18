import 'package:flutter/material.dart';

import '../../services/reminder_service.dart';

/// Pengaturan pengingat belajar harian.
class ReminderSettingsPage extends StatefulWidget {
  const ReminderSettingsPage({super.key});

  @override
  State<ReminderSettingsPage> createState() => _ReminderSettingsPageState();
}

class _ReminderSettingsPageState extends State<ReminderSettingsPage> {
  static const Color _green = Color(0xFF166534);
  static const Color _dark = Color(0xFF12372A);

  final ReminderService _service = ReminderService.instance;

  bool _loading = true;
  bool _enabled = false;
  int _hour = ReminderService.defaultHour;
  int _minute = ReminderService.defaultMinute;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final settings = await _service.load();
    if (!mounted) return;
    setState(() {
      _enabled = settings.enabled;
      _hour = settings.hour;
      _minute = settings.minute;
      _loading = false;
    });
  }

  String get _timeLabel =>
      '${_hour.toString().padLeft(2, '0')}.${_minute.toString().padLeft(2, '0')}';

  Future<void> _toggle(bool value) async {
    if (value) {
      final ok = await _service.enable(hour: _hour, minute: _minute);
      if (!mounted) return;
      if (!ok) {
        _snack('Izin notifikasi ditolak. Aktifkan di Pengaturan HP > Aplikasi > BioVerse > Notifikasi.');
        return;
      }
    } else {
      await _service.disable();
    }
    if (mounted) setState(() => _enabled = value);
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: _hour, minute: _minute),
      helpText: 'Jam pengingat belajar',
    );
    if (picked == null || !mounted) return;
    setState(() {
      _hour = picked.hour;
      _minute = picked.minute;
    });
    if (_enabled) await _service.setTime(_hour, _minute);
  }

  void _snack(String message) {
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF1F5F2),
      appBar: AppBar(
        title: const Text(
          'Pengingat Belajar',
          style: TextStyle(color: _dark, fontWeight: FontWeight.w800),
        ),
        backgroundColor: Colors.white,
        foregroundColor: _dark,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: _loading
              ? const Center(child: CircularProgressIndicator(color: _green))
              : ListView(
                  padding: const EdgeInsets.all(16),
                  children: ReminderService.isSupported ? _supported() : _unsupported(),
                ),
        ),
      ),
    );
  }

  List<Widget> _unsupported() => [
        _card(
          child: const Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.info_outline_rounded, color: Color(0xFFB7791F)),
              SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Pengingat belajar hanya tersedia di aplikasi Android dan iOS. '
                  'Browser tidak mendukung notifikasi terjadwal.',
                  style: TextStyle(height: 1.5),
                ),
              ),
            ],
          ),
        ),
      ];

  List<Widget> _supported() => [
        _card(
          child: Column(
            children: [
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                activeThumbColor: _green,
                title: const Text(
                  'Pengingat belajar harian',
                  style: TextStyle(fontWeight: FontWeight.w800),
                ),
                subtitle: const Text('Diingatkan untuk menjaga streak belajarmu'),
                value: _enabled,
                onChanged: _toggle,
              ),
              const Divider(height: 1),
              ListTile(
                contentPadding: EdgeInsets.zero,
                enabled: true,
                leading: const Icon(Icons.schedule_rounded, color: _green),
                title: const Text('Jam pengingat', style: TextStyle(fontWeight: FontWeight.w700)),
                trailing: Text(
                  _timeLabel,
                  style: const TextStyle(
                    color: _green,
                    fontWeight: FontWeight.w900,
                    fontSize: 18,
                  ),
                ),
                onTap: _pickTime,
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _card(
          child: const Text(
            'Jika hari itu kamu sudah belajar, pengingatnya dilewati. Waktu tampil '
            'bisa bergeser beberapa menit karena penghematan baterai Android. '
            'Pengingat berhenti sendiri jika aplikasi tidak dibuka beberapa hari.',
            style: TextStyle(color: Color(0xFF4B6355), fontSize: 13, height: 1.55),
          ),
        ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: () async {
            if (!await _service.requestPermission()) {
              _snack('Izin notifikasi ditolak. Aktifkan di Pengaturan HP.');
              return;
            }
            await _service.showTest();
          },
          icon: const Icon(Icons.notifications_active_outlined),
          label: const Text('Kirim notifikasi uji'),
          style: OutlinedButton.styleFrom(
            foregroundColor: _green,
            side: const BorderSide(color: _green),
            padding: const EdgeInsets.symmetric(vertical: 14),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          ),
        ),
        const SizedBox(height: 10),
        const Text(
          'Tidak muncul di HP Xiaomi/Oppo/Vivo/Samsung? Izinkan aplikasi berjalan di latar '
          'belakang dan matikan "penghemat baterai" untuk BioVerse.',
          style: TextStyle(color: Colors.black45, fontSize: 12, height: 1.5),
        ),
      ];

  Widget _card({required Widget child}) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE3ECE5)),
      ),
      child: child,
    );
  }
}
