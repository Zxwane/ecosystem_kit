import 'package:flutter/material.dart';
import '../data/sync.dart';
import '../icons.dart';
import '../theme/eco_theme.dart';
import '../theme/palette.dart';
import 'basics.dart';
import 'overlays.dart';
import 'parts.dart';
import 'pickers.dart';

/// The shared Settings page, the same in every app, top to bottom:
/// the title, Look, the app's own groups, Account and sync, the Danger
/// zone and the version line.
class EcoSettingsPage extends StatelessWidget {
  const EcoSettingsPage({
    super.key,
    required this.look,
    this.groups = const [],
    this.account,
    this.danger = const [],
    this.version,
    this.controller,
    this.leading,
    this.padding = const EdgeInsets.fromLTRB(16, 20, 16, 24),
  });

  /// The Look box, shown first under the title.
  final EcoLookBox look;

  /// The app's own groups, usually [EcoGroup2]s.
  final List<Widget> groups;

  /// Usually an [EcoAccountGroup]. Left out when the app has no account.
  final Widget? account;

  /// The red rows, usually [EcoDangerRow]s. Nothing goes below them but
  /// the version line.
  final List<Widget> danger;

  /// The whole version line, like "Memento 0.0.14".
  final String? version;

  final ScrollController? controller;

  /// Shown left of the title, like a back button.
  final Widget? leading;

  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final t = EcoTokens.of(context);
    return ListView(controller: controller, padding: padding, children: [
      Row(children: [
        if (leading != null) ...[leading!, const SizedBox(width: 6)],
        const Expanded(child: Text('Settings', style: TextStyle(fontSize: 34, fontWeight: FontWeight.w800, height: 1.05))),
      ]),
      EcoGroup2(title: 'Look', children: [look]),
      ...groups,
      ?account,
      if (danger.isNotEmpty) EcoGroup2(title: 'Danger zone', children: danger),
      if (version != null)
        Padding(
          padding: const EdgeInsets.only(top: 24),
          child: Center(child: Text(version!, style: TextStyle(color: t.mute, fontSize: 13))),
        ),
    ]);
  }
}

/// One row of colour dots in [EcoLookBox]. [value] is null for Default,
/// otherwise a '#rrggbb' code.
class EcoColourPick {
  const EcoColourPick({required this.label, required this.value, required this.onChanged, this.defaultColor});
  final String label;
  final String? value;
  final ValueChanged<String?> onChanged;

  /// The colour Default stands for. Null means the page's ink colour,
  /// white on dark and black on light.
  final Color? defaultColor;
}

/// The shared colours offered after Default, in this order.
const List<EcoColor> ecoAccents = EcoPalette.all;

/// App colour and Background. Most apps pass one [EcoColourPick]; Hangry
/// passes two.
class EcoLookBox extends StatelessWidget {
  const EcoLookBox({super.key, required this.colours, required this.background, required this.onBackground});
  final List<EcoColourPick> colours;

  /// 'system', 'light' or 'dark'.
  final String background;
  final ValueChanged<String> onBackground;

  @override
  Widget build(BuildContext context) {
    final t = EcoTokens.of(context);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Container(
        margin: const EdgeInsets.only(top: 8),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: t.panel, borderRadius: BorderRadius.circular(18)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          for (var i = 0; i < colours.length; i++) ...[
            if (i > 0) const SizedBox(height: 16),
            _ColourRow(pick: colours[i]),
          ],
        ]),
      ),
      // Spelled like the group headings above it.
      Padding(
        padding: const EdgeInsets.only(top: 16, bottom: 8),
        child: Text('BACKGROUND', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, letterSpacing: 0.9, color: t.mute)),
      ),
      EcoSeg<String>(options: const [('system', 'System'), ('light', 'Light'), ('dark', 'Dark')], value: background, onChanged: onBackground),
    ]);
  }
}

class _ColourRow extends StatelessWidget {
  const _ColourRow({required this.pick});
  final EcoColourPick pick;

  static const _rainbow = SweepGradient(colors: [Color(0xFFFF5A5A), Color(0xFFFFC21A), Color(0xFF3AAA55), Color(0xFF14B0A2), Color(0xFF3A8BFF), Color(0xFF8D63F2), Color(0xFFEC5A92), Color(0xFFFF5A5A)]);

  @override
  Widget build(BuildContext context) {
    final t = EcoTokens.of(context);
    final def = pick.defaultColor;
    final cur = pick.value?.toLowerCase();
    // A shared colour equal to Default would show twice, so it steps aside.
    final shown = [for (final c in ecoAccents) if (def == null || c.color.toARGB32() != def.toARGB32()) c];
    final named = cur == null ? null : shown.where((c) => EcoColorMath.toHex(c.color).toLowerCase() == cur).firstOrNull;
    final isDef = cur == null || (def != null && EcoColorMath.parseHex(cur)?.toARGB32() == def.toARGB32());
    final cus = !isDef && named == null;
    final cusColor = EcoColorMath.parseHex(cur) ?? t.ink;

    Widget dot({required String label, required bool selected, required VoidCallback onTap, required Widget fill, bool inset = false}) => Semantics(
          button: true,
          selected: selected,
          label: label,
          child: GestureDetector(
            onTap: onTap,
            child: Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: selected ? t.ink : Colors.transparent, width: 3)),
              child: Padding(padding: EdgeInsets.all(inset && selected ? 4 : 0), child: fill),
            ),
          ),
        );

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Row(crossAxisAlignment: CrossAxisAlignment.baseline, textBaseline: TextBaseline.alphabetic, children: [
          Expanded(child: Text(pick.label, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700))),
          Text(isDef ? 'Default' : named?.name ?? 'Your own', style: TextStyle(fontSize: 14, color: t.mute)),
        ]),
      ),
      Wrap(spacing: 8, runSpacing: 8, children: [
        dot(
          label: 'Default',
          selected: isDef,
          // Default in the ink colour sits inside a gap so the ring reads.
          inset: def == null,
          onTap: () => pick.onChanged(null),
          fill: Container(decoration: BoxDecoration(shape: BoxShape.circle, color: def ?? t.ink)),
        ),
        for (final c in shown)
          dot(
            label: c.name,
            selected: !isDef && named == c,
            onTap: () => pick.onChanged(EcoColorMath.toHex(c.color).toLowerCase()),
            fill: Container(decoration: BoxDecoration(shape: BoxShape.circle, color: c.color)),
          ),
        dot(
          label: 'Pick your own colour',
          selected: cus,
          onTap: () async {
            final v = await ecoPickColour(context, initial: cus ? cur : EcoColorMath.toHex(EcoPalette.sun.color));
            if (v != null) pick.onChanged(v.toLowerCase());
          },
          fill: Container(
            decoration: BoxDecoration(shape: BoxShape.circle, color: cus ? cusColor : null, gradient: cus ? null : _rainbow),
            alignment: Alignment.center,
            child: EcoIcon('pen', size: 18, color: cus ? EcoColorMath.inkOn(cusColor) : Colors.white, stroke: 2.4),
          ),
        ),
      ]),
    ]);
  }
}

/// Account and sync, the same in every app that has an Ecosystem account:
/// one panel with the name and the sync status under it, which opens the
/// account page, then Sign out. Sync runs by itself after changes, on
/// reopening and on a timer.
class EcoAccountGroup extends StatelessWidget {
  const EcoAccountGroup({super.key, required this.sync, required this.name, required this.onSignIn, required this.onSignOut, this.onEditAccount});

  final SyncEngine sync;

  /// The signed-in name, or null when signed out.
  final String? name;
  final VoidCallback onSignIn;

  /// Signs out after the app's own confirm.
  final VoidCallback onSignOut;

  /// Opens the account page. Without it the panel syncs on tap instead.
  final VoidCallback? onEditAccount;

  @override
  Widget build(BuildContext context) {
    if (name == null) {
      return EcoGroup2(title: 'Account and sync', children: [
        EcoRow2(icon: 'people', title: 'Sign in to Ecosystem', subtitle: sync.pending > 0 ? '${sync.pending} changes waiting to sync' : null, onTap: onSignIn),
      ]);
    }
    final when = sync.lastSynced;
    final status = switch (sync.state) {
      SyncState.syncing => 'Syncing\u2026',
      SyncState.offline => 'Offline',
      SyncState.error => 'Sync stopped: ${sync.lastError ?? 'unknown error'}',
      _ => when == null ? 'Up to date' : 'Synced at ${TimeOfDay.fromDateTime(when.toLocal()).format(context)}',
    };
    return EcoGroup2(title: 'Account and sync', children: [
      EcoRow2(icon: 'people', title: name!, subtitle: status, chevron: onEditAccount != null, onTap: onEditAccount ?? () => sync.syncNow()),
      Padding(
        padding: const EdgeInsets.only(top: 8),
        child: EcoButton(label: 'Sign out', kind: EcoButtonKind.plain, expand: true, onTap: onSignOut),
      ),
    ]);
  }
}

/// A red row for the Danger zone. It asks with [confirmTitle] and
/// [confirmMessage] before it runs [onConfirmed].
class EcoDangerRow extends StatelessWidget {
  const EcoDangerRow({
    super.key,
    required this.title,
    required this.confirmTitle,
    required this.confirmMessage,
    required this.confirmLabel,
    required this.onConfirmed,
    this.icon = 'trash',
  });
  final String title;
  final String icon;
  final String confirmTitle;
  final String confirmMessage;
  final String confirmLabel;
  final Future<void> Function(BuildContext context) onConfirmed;

  @override
  Widget build(BuildContext context) {
    return EcoRow2(
      icon: icon,
      title: title,
      danger: true,
      onTap: () async {
        if (!await ecoConfirm(context, title: confirmTitle, message: confirmMessage, confirm: confirmLabel, danger: true)) return;
        if (context.mounted) await onConfirmed(context);
      },
    );
  }
}
