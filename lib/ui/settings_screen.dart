import 'package:flutter/material.dart';

import '../core/relay_config.dart';
import '../core/store.dart';
import '../core/theme.dart';
import '../core/util.dart';
import '../game/models.dart';
import 'widgets.dart';

const appVersion = '1.0.0';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late final TextEditingController _name = TextEditingController(text: Store.i.name);
  late final TextEditingController _relay = TextEditingController(text: Store.i.relayUrl);
  String? _relayErr;
  bool _relaySaved = false;

  @override
  void dispose() {
    _name.dispose();
    _relay.dispose();
    super.dispose();
  }

  Future<void> _saveRelay() async {
    final raw = _relay.text.trim();
    if (raw.isEmpty) {
      await Store.i.setRelayUrl('');
      setState(() {
        _relayErr = null;
        _relaySaved = true;
      });
      return;
    }
    final u = normalizeRelayUrl(raw);
    if (u == null) {
      setState(() {
        _relayErr = 'آدرس باید با wss:// یا https:// شروع شود.';
        _relaySaved = false;
      });
      return;
    }
    _relay.text = u;
    await Store.i.setRelayUrl(u);
    setState(() {
      _relayErr = null;
      _relaySaved = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = Store.i;
    return AppPage(
      title: 'تنظیمات',
      child: ListenableBuilder(
        listenable: s,
        builder: (context, _) => ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 28), children: [
          Glass(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('خلبان', style: ts(16, w: FontWeight.w800)),
              const SizedBox(height: 12),
              TextField(
                controller: _name,
                maxLength: 16,
                decoration: const InputDecoration(labelText: 'نام نمایشی', counterText: ''),
                onChanged: (v) => s.setName(v),
              ),
              const Label('رنگ هواپیما'),
              Wrap(spacing: 10, runSpacing: 10, children: [
                for (var i = 0; i < skins.length; i++)
                  GestureDetector(
                    onTap: () => s.setSkin(i),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 150),
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(16),
                        color: const Color(0x22FFFFFF),
                        border: Border.all(color: s.skin == i ? C.cyan : const Color(0x33FFFFFF), width: s.skin == i ? 2 : 1),
                      ),
                      child: Column(children: [
                        PlaneIcon(i, size: 52),
                        Text(skins[i].name, style: ts(10, color: s.skin == i ? C.cyan : C.muted)),
                      ]),
                    ),
                  ),
              ]),
            ]),
          ),
          const SizedBox(height: 14),
          Glass(
            child: Column(children: [
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text('جلوه‌های صوتی', style: ts(14, w: FontWeight.w700)),
                value: s.sound,
                onChanged: s.setSound,
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text('لرزش', style: ts(14, w: FontWeight.w700)),
                value: s.haptics,
                onChanged: s.setHaptics,
              ),
            ]),
          ),
          const SizedBox(height: 14),
          Glass(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('سرور بازی آنلاین', style: ts(16, w: FontWeight.w800)),
              const SizedBox(height: 6),
              Text(
                kRelayUrl.isEmpty
                    ? 'آدرس سرور واسطه را اینجا وارد کنید (راهنما در پوشه relay).'
                    : 'یک سرور پیش‌فرض داخل برنامه تنظیم شده است. اگر چیزی ننویسید همان استفاده می‌شود.',
                style: ts(12, color: C.muted, h: 1.7),
              ),
              const SizedBox(height: 10),
              Directionality(
                textDirection: TextDirection.ltr,
                child: TextField(
                  controller: _relay,
                  keyboardType: TextInputType.url,
                  autocorrect: false,
                  onChanged: (_) => setState(() => _relaySaved = false),
                  onSubmitted: (_) => _saveRelay(),
                  decoration: InputDecoration(hintText: 'wss://typejet-relay.name.workers.dev', errorText: _relayErr),
                ),
              ),
              const SizedBox(height: 10),
              GBtn(_relaySaved ? 'ذخیره شد' : 'ذخیره', icon: _relaySaved ? Icons.check_rounded : Icons.save_outlined, kind: BtnKind.ghost, height: 46, onTap: _saveRelay),
            ]),
          ),
          const SizedBox(height: 14),
          Glass(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('آمار', style: ts(16, w: FontWeight.w800)),
              const SizedBox(height: 8),
              Text('مسابقه‌ها: ${fa(s.played)}  ·  برد: ${fa(s.wins)}', style: ts(13, color: C.muted)),
              Text('بهترین سرعت: ${fa(s.bestWpm)}  ·  بهترین زنجیره: ×${fa(s.bestCombo)}', style: ts(13, color: C.muted)),
              Text('مانع‌های منهدم‌شده: ${fa(s.totalKills)}', style: ts(13, color: C.muted)),
              const SizedBox(height: 12),
              GBtn('پاک‌کردن آمار', icon: Icons.delete_outline_rounded, kind: BtnKind.danger, height: 44, onTap: () async {
                final ok = await showDialog<bool>(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    backgroundColor: C.panel,
                    title: Text('آمار پاک شود؟', style: ts(17, w: FontWeight.w800)),
                    actions: [
                      TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text('نه', style: ts(14, color: C.cyan))),
                      TextButton(onPressed: () => Navigator.pop(ctx, true), child: Text('پاک شود', style: ts(14, color: C.red))),
                    ],
                  ),
                );
                if (ok == true) await s.wipe();
              }),
            ]),
          ),
          const SizedBox(height: 14),
          Center(child: Text('TypeJet $appVersion', style: ts(12, color: C.muted))),
        ]),
      ),
    );
  }
}
