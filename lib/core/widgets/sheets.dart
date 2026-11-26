import 'package:levi/core/l10n/app_strings.dart';
import 'package:flutter/material.dart';

import 'package:levi/core/theme/app_theme.dart';
import 'package:levi/core/widgets/glass.dart';

/// Glass bottom sheet. Pass [heightFactor] for sheets that manage their own scrolling.
Future<T?> showGlassSheet<T>(BuildContext context, WidgetBuilder builder, {double? heightFactor}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    elevation: 0,
    builder: (ctx) {
      final mq = MediaQuery.of(ctx);
      final Widget content = heightFactor != null
          ? SizedBox(height: mq.size.height * heightFactor, child: builder(ctx))
          : ConstrainedBox(
              constraints: BoxConstraints(maxHeight: mq.size.height * 0.85),
              child: SingleChildScrollView(child: builder(ctx)),
            );
      return Padding(
        padding: EdgeInsets.fromLTRB(10, 0, 10, 10 + mq.padding.bottom),
        child: GlassContainer(radius: 28, blur: 30, tint: AuroraColors.sheetTint, child: content),
      );
    },
  );
}

class SheetAction extends StatelessWidget {
  const SheetAction({super.key, required this.icon, required this.label, required this.onTap, this.subtitle, this.color, this.trailing});
  final IconData icon;
  final String label;
  final String? subtitle;
  final VoidCallback onTap;
  final Color? color;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => ListTile(
        leading: Icon(icon, color: color ?? Colors.white),
        title: Text(label, style: TextStyle(color: color ?? Colors.white, fontWeight: FontWeight.w500)),
        subtitle: subtitle == null ? null : Text(subtitle!, style: const TextStyle(color: AuroraColors.textSecondary)),
        trailing: trailing,
        onTap: onTap,
      );
}

class SheetTitle extends StatelessWidget {
  const SheetTitle(this.text, {super.key, this.trailing});
  final String text;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 18, 12, 8),
        child: Row(children: [
          Expanded(child: Text(text, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700))),
          if (trailing != null) trailing!,
        ]),
      );
}

Future<T?> showGlassDialog<T>(BuildContext context, Widget child) => showDialog<T>(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        elevation: 0,
        insetPadding: const EdgeInsets.symmetric(horizontal: 24),
        child: GlassContainer(
          radius: 28,
          blur: 30,
          tint: AuroraColors.sheetTint,
          padding: const EdgeInsets.all(20),
          child: child,
        ),
      ),
    );

Future<String?> promptText(BuildContext context,
    {required String title, String initial = '', String hint = '', String action = 'Save'}) {
  return showGlassDialog<String>(context, _PromptBody(title: title, initial: initial, hint: hint, action: action));
}

class _PromptBody extends StatefulWidget {
  const _PromptBody({required this.title, required this.initial, required this.hint, required this.action});
  final String title, initial, hint, action;

  @override
  State<_PromptBody> createState() => _PromptBodyState();
}

class _PromptBodyState extends State<_PromptBody> {
  late final TextEditingController _c = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  void _submit() {
    final t = _c.text.trim();
    if (t.isNotEmpty) Navigator.pop(context, t);
  }

  @override
  Widget build(BuildContext context) => Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(widget.title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
        const SizedBox(height: 14),
        TextField(
          controller: _c,
          autofocus: true,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => _submit(),
          decoration: InputDecoration(
            hintText: widget.hint,
            filled: true,
            fillColor: Colors.white.withValues(alpha: 0.06),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
          ),
        ),
        const SizedBox(height: 12),
        Row(mainAxisAlignment: MainAxisAlignment.end, children: [
          TextButton(onPressed: () => Navigator.pop(context), child: Text('Cancel'.tr)),
          FilledButton(onPressed: _submit, child: Text(widget.action)),
        ]),
      ]);
}

Future<bool> confirmDialog(BuildContext context,
    {required String title, required String message, String action = 'Confirm'}) async {
  final r = await showGlassDialog<bool>(
    context,
    Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
      const SizedBox(height: 10),
      Text(message, style: const TextStyle(color: AuroraColors.textSecondary)),
      const SizedBox(height: 12),
      Row(mainAxisAlignment: MainAxisAlignment.end, children: [
        Builder(builder: (ctx) => TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text('Cancel'.tr))),
        Builder(builder: (ctx) => FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(action))),
      ]),
    ]),
  );
  return r ?? false;
}
