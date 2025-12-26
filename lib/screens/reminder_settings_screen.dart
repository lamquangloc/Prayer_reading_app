import 'package:flutter/material.dart';
import '../models/reminder_settings.dart';
import '../services/reminder_service.dart';
import '../services/notification_service.dart';

class ReminderSettingsScreen extends StatefulWidget {
  const ReminderSettingsScreen({super.key});

  @override
  State<ReminderSettingsScreen> createState() => _ReminderSettingsScreenState();
}

class _ReminderSettingsScreenState extends State<ReminderSettingsScreen> {
  ReminderSettings _s = ReminderSettings();
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    await NotificationService().init();
    _s = await ReminderService.load();
    setState(() { _loading = false; });
  }

  void _toggle(String id, bool v, void Function(bool) set) {
    setState(() { set(v); });
    // Save & apply in background without blocking UI
    ReminderService.save(_s).then((_) => ReminderService.apply(_s));
  }

  Future<void> _pick(String key, String time) async {
    final parts = time.split(':');
    final t = await showTimePicker(context: context, initialTime: TimeOfDay(hour: int.parse(parts[0]), minute: int.parse(parts[1])));
    if (t != null) {
      final hm = '${t.hour.toString().padLeft(2,'0')}:${t.minute.toString().padLeft(2,'0')}';
      switch (key) {
        case 's': _s.timeSang = hm; break;
        case 'b': _s.timeTruaGioBa = hm; break;
        case '6': _s.timeTruaGioSau = hm; break;
        case '9': _s.timeTruaGioChin = hm; break;
        case 'c': _s.timeChieu = hm; break;
        case 't': _s.timeToi = hm; break;
        case 'k': _s.timeSach = hm; break;
      }
      await ReminderService.save(_s);
      await ReminderService.apply(_s);
      setState(() {});
    }
  }

  Widget _item(String title, bool value, void Function(bool) setter, String time, String key) {
    return Card(
      child: Column(
        children: [
          ListTile(
            title: Text(title),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.access_time, size: 16),
                    const SizedBox(width: 6),
                    Text('Giờ: ' + time, style: const TextStyle(fontWeight: FontWeight.w500)),
                  ],
                ),
                Text('Lặp: ' + _repeatText(key)),
              ],
            ),
            trailing: Switch(value: value, onChanged: (v)=>_toggle(key, v, setter)),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
            child: _WeekdaySelector(
              initial: _daysFor(key),
              onChanged: (days) async {
                _setDaysFor(key, days);
                await ReminderService.save(_s);
                await ReminderService.apply(_s);
                setState(() {});
              },
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Nhắc đọc kinh'),
        actions: [
          IconButton(
            tooltip: 'Test ngay',
            icon: const Icon(Icons.notification_important_outlined),
            onPressed: () async {
              await NotificationService().showNow(id: 900, title: 'Test', body: 'Thông báo tức thì');
              await NotificationService().debugPrintPending();
            },
          ),
          IconButton(
            tooltip: 'Test sau 10s',
            icon: const Icon(Icons.timer_outlined),
            onPressed: () async {
              await NotificationService().scheduleOneShotIn(id: 901, delay: const Duration(seconds: 10), title: 'Test sau 10s', body: 'Xin chào');
              await NotificationService().debugPrintPending();
            },
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                _item('Kinh Sáng', _s.enableSang, (v){_s.enableSang=v;}, _s.timeSang, 's'),
                _item('Kinh Trưa - Giờ Ba', _s.enableTruaGioBa, (v){_s.enableTruaGioBa=v;}, _s.timeTruaGioBa, 'b'),
                _item('Kinh Trưa - Giờ Sáu', _s.enableTruaGioSau, (v){_s.enableTruaGioSau=v;}, _s.timeTruaGioSau, '6'),
                _item('Kinh Trưa - Giờ Chín', _s.enableTruaGioChin, (v){_s.enableTruaGioChin=v;}, _s.timeTruaGioChin, '9'),
                _item('Kinh Chiều', _s.enableChieu, (v){_s.enableChieu=v;}, _s.timeChieu, 'c'),
                _item('Kinh Tối', _s.enableToi, (v){_s.enableToi=v;}, _s.timeToi, 't'),
                _item('Kinh Sách', _s.enableSach, (v){_s.enableSach=v;}, _s.timeSach, 'k'),
              ],
            ),
    );
  }

  List<int> _daysFor(String key) {
    switch (key) {
      case 's': return _s.daysSang; 
      case 'b': return _s.daysTruaBa; 
      case '6': return _s.daysTruaSau; 
      case '9': return _s.daysTruaChin; 
      case 'c': return _s.daysChieu; 
      case 't': return _s.daysToi; 
      case 'k': return _s.daysSach; 
    }
    return const [];
  }
  void _setDaysFor(String key, List<int> v) {
    switch (key) {
      case 's': _s.daysSang = v; return;
      case 'b': _s.daysTruaBa = v; return;
      case '6': _s.daysTruaSau = v; return;
      case '9': _s.daysTruaChin = v; return;
      case 'c': _s.daysChieu = v; return;
      case 't': _s.daysToi = v; return;
      case 'k': _s.daysSach = v; return;
    }
  }
  String _repeatText(String key) {
    final d = _daysFor(key);
    if (d.isEmpty) return 'Hằng ngày';
    const map = {1:'T2',2:'T3',3:'T4',4:'T5',5:'T6',6:'T7',7:'CN'};
    return d.map((e)=>map[e]).join(', ');
  }
}

class _WeekdaySelector extends StatefulWidget {
  final List<int> initial; // 1=Mon..7=Sun
  final ValueChanged<List<int>> onChanged;
  const _WeekdaySelector({required this.initial, required this.onChanged});

  @override
  State<_WeekdaySelector> createState() => _WeekdaySelectorState();
}

class _WeekdaySelectorState extends State<_WeekdaySelector> {
  late List<int> _selected;

  @override
  void initState() {
    super.initState();
    _selected = [...widget.initial];
  }

  @override
  void didUpdateWidget(covariant _WeekdaySelector oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initial != widget.initial) {
      _selected = [...widget.initial];
    }
  }

  @override
  Widget build(BuildContext context) {
    final days = ['T2','T3','T4','T5','T6','T7','CN'];
    return Wrap(
      spacing: 6,
      children: List.generate(7, (i) {
        final d = i+1;
        final selected = _selected.contains(d);
        return FilterChip(
          label: Text(days[i]),
          selected: selected,
          onSelected: (v){
            setState(() {
              if (v) {
                if (!_selected.contains(d)) _selected.add(d);
              } else {
                _selected.remove(d);
              }
              _selected.sort();
            });
            widget.onChanged([..._selected]);
          },
        );
      }),
    );
  }
}


