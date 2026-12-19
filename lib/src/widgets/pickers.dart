
import 'package:flutter/material.dart';
import '../motion.dart';
import '../theme/eco_theme.dart';
import '../theme/palette.dart';
import 'basics.dart';
import 'overlays.dart';
import 'parts.dart';

const _wd = ['Sunday', 'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday'];
const _mo = ['January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December'];
String _p2(int n) => n.toString().padLeft(2, '0');
String _ymd(DateTime d) => '${d.year}-${_p2(d.month)}-${_p2(d.day)}';
DateTime _pd(String s) {
  final p = s.split('-').map(int.parse).toList();
  return DateTime(p[0], p[1], p[2]);
}

String _fmt(int m) {
  final v = ((m % 1440) + 1440) % 1440;
  var h = v ~/ 60;
  final ap = h < 12 ? 'AM' : 'PM';
  h = h % 12 == 0 ? 12 : h % 12;
  return '$h:${_p2(v % 60)} $ap';
}

/// The app's own month picker. Returns 'YYYY-MM-DD', or null on Cancel.
Future<String?> ecoPickDate(BuildContext context, {required String initial, String title = 'Pick a day', String okLabel = 'Go', bool showToday = true, int weekStart = 1}) {
  return showEcoSheet<String>(context, builder: (_) => _DatePicker(initial: initial, title: title, okLabel: okLabel, showToday: showToday, ws: weekStart));
}

class _DatePicker extends StatefulWidget {
  const _DatePicker({required this.initial, required this.title, required this.okLabel, required this.showToday, required this.ws});
  final String initial;
  final String title;
  final String okLabel;
  final bool showToday;
  final int ws;
  @override
  State<_DatePicker> createState() => _DatePickerState();
}

class _DatePickerState extends State<_DatePicker> {
  late String pick = widget.initial;
  late DateTime month = DateTime(_pd(widget.initial).year, _pd(widget.initial).month);
  double _dx = 0;

  void _move(int n) => setState(() => month = DateTime(month.year, month.month + n));

  @override
  Widget build(BuildContext context) {
    final t = EcoTokens.of(context);
    final p = _pd(pick);
    final now = DateTime.now();
    final today = _ymd(now);
    final selText = '${_wd[p.weekday % 7].substring(0, 3)}, ${p.day} ${_mo[p.month - 1].substring(0, 3)}${p.year == now.year ? '' : ' ${p.year}'}';
    final first = DateTime(month.year, month.month, 1);
    final start = first.subtract(Duration(days: (first.weekday % 7 - widget.ws + 7) % 7));
    final order = [for (var i = 0; i < 7; i++) (widget.ws + i) % 7];
    return Padding(
      padding: EdgeInsets.fromLTRB(16, 18, 16, 18 + MediaQuery.paddingOf(context).bottom),
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        EcoSheetHeader(title: widget.title),
        Padding(padding: const EdgeInsets.only(bottom: 12), child: Text(selText, style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800, height: 1.1))),
        Padding(
          padding: const EdgeInsets.only(bottom: 4),
          child: Row(children: [
            Expanded(child: Text('${_mo[month.month - 1]} ${month.year}', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700))),
            EcoIconButton(icon: 'left', tooltip: 'Previous month', onTap: () => _move(-1)),
            const SizedBox(width: 8),
            EcoIconButton(icon: 'right', tooltip: 'Next month', onTap: () => _move(1)),
          ]),
        ),
        GestureDetector(
          onHorizontalDragStart: (_) => _dx = 0,
          onHorizontalDragUpdate: (d) => _dx += d.delta.dx,
          onHorizontalDragEnd: (_) {
            if (_dx.abs() > 45) _move(_dx < 0 ? 1 : -1);
          },
          child: Column(children: [
            Row(children: [
              for (final i in order)
                Expanded(child: Padding(padding: const EdgeInsets.symmetric(vertical: 6), child: Text(_wd[i][0], textAlign: TextAlign.center, style: TextStyle(fontSize: 13, color: t.mute, fontWeight: FontWeight.w700)))),
            ]),
            for (var w = 0; w < 6; w++)
              Row(children: [
                for (var i = 0; i < 7; i++)
                  Expanded(
                    child: Builder(builder: (_) {
                      final d = DateTime(start.year, start.month, start.day + w * 7 + i);
                      final ds = _ymd(d), out = d.month != month.month, on = ds == pick, tod = ds == today;
                      return GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => setState(() {
                          pick = ds;
                          if (out) month = DateTime(d.year, d.month);
                        }),
                        onDoubleTap: () => Navigator.pop(context, ds),
                        child: SizedBox(
                          height: 48,
                          child: Center(
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 150),
                              width: 42,
                              height: 42,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: on ? t.sun : Colors.transparent,
                                border: tod && !on ? Border.all(color: t.acc, width: 2) : null,
                              ),
                              alignment: Alignment.center,
                              child: Opacity(
                                opacity: out && !on && !tod ? 0.6 : 1,
                                child: Text('${d.day}',
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontFeatures: const [FontFeature.tabularFigures()],
                                      fontWeight: tod && !on ? FontWeight.w800 : out ? FontWeight.w500 : FontWeight.w600,
                                      color: on ? t.sunInk : tod ? t.acc : out ? t.mute : t.ink,
                                    )),
                              ),
                            ),
                          ),
                        ),
                      );
                    }),
                  ),
              ]),
          ]),
        ),
        const SizedBox(height: 14),
        Row(children: [
          if (widget.showToday) EcoButton(label: 'Today', kind: EcoButtonKind.plain, height: 46, onTap: () => Navigator.pop(context, today)),
          const Spacer(),
          EcoButton(label: 'Cancel', kind: EcoButtonKind.plain, height: 46, onTap: () => Navigator.pop(context)),
          const SizedBox(width: 8),
          EcoButton(label: widget.okLabel, height: 46, onTap: () => Navigator.pop(context, pick)),
        ]),
      ]),
    );
  }
}

/// The app's own time picker: hour, minute (5 minute steps) and AM or PM
/// wheels, a big readout and quick picks. Returns minutes after midnight.
Future<int?> ecoPickTime(BuildContext context, {required int initial, String title = 'Set a time', List<(String, int)> quick = const []}) {
  return showEcoSheet<int>(context, builder: (_) => _TimePicker(initial: initial, title: title, quick: quick));
}

class _TimePicker extends StatefulWidget {
  const _TimePicker({required this.initial, required this.title, required this.quick});
  final int initial;
  final String title;
  final List<(String, int)> quick;
  @override
  State<_TimePicker> createState() => _TimePickerState();
}

const _hrs = [12, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11];

class _TimePickerState extends State<_TimePicker> {
  late int h, m, ap;
  late final FixedExtentScrollController ch, cm, ca;

  @override
  void initState() {
    super.initState();
    final v = ((widget.initial / 5).round() * 5) % 1440;
    h = (v ~/ 60) % 12 == 0 ? 12 : (v ~/ 60) % 12;
    m = v % 60;
    ap = v >= 720 ? 1 : 0;
    ch = FixedExtentScrollController(initialItem: _hrs.indexOf(h));
    cm = FixedExtentScrollController(initialItem: m ~/ 5);
    ca = FixedExtentScrollController(initialItem: ap);
  }

  @override
  void dispose() {
    ch.dispose();
    cm.dispose();
    ca.dispose();
    super.dispose();
  }

  int get value => (ap * 12 + h % 12) * 60 + m;

  void _set(int v) {
    setState(() {
      h = (v ~/ 60) % 12 == 0 ? 12 : (v ~/ 60) % 12;
      m = v % 60;
      ap = v >= 720 ? 1 : 0;
    });
    ch.animateToItem(_hrs.indexOf(h), duration: EcoMotion.base, curve: EcoMotion.ease);
    cm.animateToItem(m ~/ 5, duration: EcoMotion.base, curve: EcoMotion.ease);
    ca.animateToItem(ap, duration: EcoMotion.base, curve: EcoMotion.ease);
  }

  Widget _wheel(FixedExtentScrollController c, List<String> labels, int sel, ValueChanged<int> onSel, EcoTokens t) {
    return ShaderMask(
      shaderCallback: (r) => const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Colors.transparent, Colors.black, Colors.black, Colors.transparent], stops: [0, 0.3, 0.7, 1]).createShader(r),
      blendMode: BlendMode.dstIn,
      child: ListWheelScrollView.useDelegate(
        controller: c,
        itemExtent: 44,
        physics: const FixedExtentScrollPhysics(),
        perspective: 0.0001,
        diameterRatio: 100,
        onSelectedItemChanged: onSel,
        childDelegate: ListWheelChildBuilderDelegate(
          childCount: labels.length,
          builder: (ctx, i) => GestureDetector(
            onTap: () => c.animateToItem(i, duration: EcoMotion.base, curve: EcoMotion.ease),
            child: Center(
              child: Text(labels[i],
                  style: TextStyle(fontSize: 22, fontFeatures: const [FontFeature.tabularFigures()], fontWeight: i == sel ? FontWeight.w800 : FontWeight.w600, color: i == sel ? t.ink : t.mute)),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = EcoTokens.of(context);
    Widget q((String, int) x, {bool wide = false}) {
      final on = x.$2 == value;
      return GestureDetector(
        onTap: () => _set(x.$2),
        child: AnimatedContainer(
          duration: EcoMotion.fast,
          height: 44,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(color: on ? t.sun : t.panel, borderRadius: BorderRadius.circular(14)),
          child: Row(children: [
            Expanded(child: Text(x.$1, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontWeight: FontWeight.w600, color: on ? t.sunInk : t.ink))),
            Text(_fmt(x.$2), style: TextStyle(fontWeight: FontWeight.w500, fontFeatures: const [FontFeature.tabularFigures()], color: on ? t.sunInk.withValues(alpha: 0.8) : t.mute)),
          ]),
        ),
      );
    }

    final now = widget.quick.where((x) => x.$1 == 'Now').toList();
    final rest = widget.quick.where((x) => x.$1 != 'Now').toList();
    return Padding(
      padding: EdgeInsets.fromLTRB(16, 18, 16, 18 + MediaQuery.paddingOf(context).bottom),
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        EcoSheetHeader(title: widget.title),
        Padding(
          padding: const EdgeInsets.only(top: 2, bottom: 12),
          child: Text(_fmt(value), textAlign: TextAlign.center, style: const TextStyle(fontSize: 34, fontWeight: FontWeight.w800, fontFeatures: [FontFeature.tabularFigures()])),
        ),
        SizedBox(
          height: 220,
          child: Stack(children: [
            Positioned(left: 0, right: 0, top: 88, height: 44, child: DecoratedBox(decoration: BoxDecoration(color: t.panel, borderRadius: BorderRadius.circular(14)))),
            Row(children: [
              Expanded(child: _wheel(ch, [for (final x in _hrs) '$x'], _hrs.indexOf(h), (i) => setState(() => h = _hrs[i]), t)),
              const SizedBox(width: 6),
              Expanded(child: _wheel(cm, [for (var i = 0; i < 12; i++) _p2(i * 5)], m ~/ 5, (i) => setState(() => m = i * 5), t)),
              const SizedBox(width: 6),
              Expanded(child: _wheel(ca, const ['AM', 'PM'], ap, (i) => setState(() => ap = i), t)),
            ]),
          ]),
        ),
        const SizedBox(height: 12),
        if (now.isNotEmpty) Padding(padding: const EdgeInsets.only(bottom: 8), child: q(now.first, wide: true)),
        if (rest.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Wrap(spacing: 8, runSpacing: 8, children: [
              for (final x in rest) SizedBox(width: (MediaQuery.sizeOf(context).width - 40) / 2, child: q(x)),
            ]),
          ),
        Row(mainAxisAlignment: MainAxisAlignment.end, children: [
          EcoButton(label: 'Cancel', kind: EcoButtonKind.plain, height: 46, onTap: () => Navigator.pop(context)),
          const SizedBox(width: 8),
          EcoButton(label: 'Done', height: 46, onTap: () => Navigator.pop(context, value)),
        ]),
      ]),
    );
  }
}

/// The app's own colour picker: shade square, hue bar, code box and
/// starting points. Calls [onPreview] as the colour changes and returns the
/// picked '#rrggbb', or null on Cancel.
Future<String?> ecoPickColour(BuildContext context, {required String initial, ValueChanged<String>? onPreview}) {
  return showEcoSheet<String>(context, builder: (_) => _ColourPicker(initial: initial, onPreview: onPreview));
}

class _ColourPicker extends StatefulWidget {
  const _ColourPicker({required this.initial, this.onPreview});
  final String initial;
  final ValueChanged<String>? onPreview;
  @override
  State<_ColourPicker> createState() => _ColourPickerState();
}

class _ColourPickerState extends State<_ColourPicker> {
  late HSVColor hsv = HSVColor.fromColor(EcoColorMath.parseHex(widget.initial) ?? EcoPalette.sun.color);
  late final TextEditingController hex = TextEditingController(text: widget.initial.toUpperCase());
  static const starts = ['#ff5a3c', '#ff8a00', '#e6b800', '#7ac143', '#00a884', '#00a3e0', '#2f6bff', '#5b4bd6', '#b44be1', '#e83e8c', '#a0522d', '#3d4451'];

  String get cur => EcoColorMath.toHex(hsv.toColor());

  void _changed() {
    hex.text = cur.toUpperCase();
    widget.onPreview?.call(cur);
  }

  @override
  void dispose() {
    hex.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = EcoTokens.of(context);
    final c = hsv.toColor();
    return Padding(
      padding: EdgeInsets.fromLTRB(16, 18, 16, 18 + MediaQuery.paddingOf(context).bottom),
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const EcoSheetHeader(title: 'Your colour'),
        Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: Row(children: [
            Container(width: 52, height: 52, decoration: BoxDecoration(shape: BoxShape.circle, color: c, border: Border.all(color: const Color(0x14000000)))),
            const SizedBox(width: 12),
            Expanded(
              child: TextField(
                controller: hex,
                maxLength: 7,
                textCapitalization: TextCapitalization.characters,
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, letterSpacing: 0.5, fontFeatures: [FontFeature.tabularFigures()]),
                decoration: ecoField(context),
                onSubmitted: (v) {
                  final p = EcoColorMath.parseHex(v);
                  if (p != null) {
                    setState(() => hsv = HSVColor.fromColor(p));
                    _changed();
                  } else {
                    hex.text = cur.toUpperCase();
                  }
                },
              ),
            ),
          ]),
        ),
        LayoutBuilder(builder: (ctx, box) {
          final w = box.maxWidth;
          void at(Offset p) {
            setState(() => hsv = hsv.withSaturation((p.dx / w).clamp(0, 1)).withValue(1 - (p.dy / 210).clamp(0, 1)));
            _changed();
          }

          return GestureDetector(
            onPanDown: (d) => at(d.localPosition),
            onPanUpdate: (d) => at(d.localPosition),
            child: SizedBox(
              height: 210,
              child: Stack(clipBehavior: Clip.none, children: [
                Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(borderRadius: BorderRadius.circular(18), gradient: LinearGradient(colors: [Colors.white, HSVColor.fromAHSV(1, hsv.hue, 1, 1).toColor()])),
                    child: DecoratedBox(decoration: BoxDecoration(borderRadius: BorderRadius.circular(18), gradient: const LinearGradient(begin: Alignment.bottomCenter, end: Alignment.topCenter, colors: [Colors.black, Colors.transparent]))),
                  ),
                ),
                Positioned(left: hsv.saturation * w - 14, top: (1 - hsv.value) * 210 - 14, child: _Knob(c)),
              ]),
            ),
          );
        }),
        const SizedBox(height: 16),
        LayoutBuilder(builder: (ctx, box) {
          final w = box.maxWidth;
          void at(double x) {
            setState(() => hsv = hsv.withHue((x / w * 360).clamp(0, 359.9)));
            _changed();
          }

          return GestureDetector(
            onPanDown: (d) => at(d.localPosition.dx),
            onPanUpdate: (d) => at(d.localPosition.dx),
            child: SizedBox(
              height: 30,
              child: Stack(clipBehavior: Clip.none, children: [
                Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(999),
                      gradient: const LinearGradient(colors: [Color(0xFFFF0000), Color(0xFFFFFF00), Color(0xFF00FF00), Color(0xFF00FFFF), Color(0xFF0000FF), Color(0xFFFF00FF), Color(0xFFFF0000)]),
                    ),
                  ),
                ),
                Positioned(left: hsv.hue / 360 * w - 14, top: 1, child: _Knob(HSVColor.fromAHSV(1, hsv.hue, 1, 1).toColor())),
              ]),
            ),
          );
        }),
        Padding(padding: const EdgeInsets.only(top: 18), child: Text('Starting points', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: t.mute))),
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Wrap(spacing: 8, runSpacing: 8, children: [
            for (final s in starts)
              GestureDetector(
                onTap: () {
                  setState(() => hsv = HSVColor.fromColor(EcoColorMath.parseHex(s)!));
                  _changed();
                },
                child: Container(width: 36, height: 36, decoration: BoxDecoration(shape: BoxShape.circle, color: EcoColorMath.parseHex(s))),
              ),
          ]),
        ),
        const SizedBox(height: 18),
        Row(mainAxisAlignment: MainAxisAlignment.end, children: [
          EcoButton(label: 'Cancel', kind: EcoButtonKind.plain, height: 46, onTap: () => Navigator.pop(context)),
          const SizedBox(width: 8),
          EcoButton(label: 'Use this colour', height: 46, onTap: () => Navigator.pop(context, cur)),
        ]),
      ]),
    );
  }
}

class _Knob extends StatelessWidget {
  const _Knob(this.c);
  final Color c;
  @override
  Widget build(BuildContext context) => Container(
        width: 28,
        height: 28,
        decoration: BoxDecoration(shape: BoxShape.circle, color: c, border: Border.all(color: Colors.white, width: 3), boxShadow: const [BoxShadow(color: Color(0x73000000), blurRadius: 6, offset: Offset(0, 1))]),
      );
}

