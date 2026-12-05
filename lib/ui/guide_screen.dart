import 'package:flutter/material.dart';

import '../core/theme.dart';
import 'widgets.dart';

class GuideScreen extends StatelessWidget {
  const GuideScreen({super.key});

  static const _steps = [
    (Icons.flight_rounded, C.cyan, 'هدف', 'هواپیمایت را تا خط پایان برسان. هر مانع یک کلمه دارد؛ آن کلمه را درست تایپ کنی، هواپیما به همان مسیر می‌رود و مانع را با موشک منفجر می‌کند.'),
    (Icons.keyboard_alt_outlined, C.green, 'تایپ کردن', 'با کیبورد داخل بازی تایپ کن. اولین حرف، نزدیک‌ترین مانعی را که با آن حرف شروع می‌شود هدف می‌گیرد؛ بقیه حرف‌ها را پشت سرهم بزن. اگر اشتباه روی هدف رفتی، دکمه «لغو هدف» را بزن.'),
    (Icons.favorite_rounded, C.red, 'جان‌ها', 'اگر مانعی به هواپیما برسد یک جان از دست می‌دهی و کمی کند می‌شوی. با سه برخورد هواپیما سقوط می‌کند.'),
    (Icons.bolt_rounded, C.amber, 'زنجیره', 'هر کلمه درست پشت سر هم، زنجیره را بزرگ‌تر و هواپیما را سریع‌تر می‌کند. اما مانع‌ها هم زودتر می‌رسند! یک اشتباه زنجیره را می‌شکند.'),
    (Icons.emoji_events_rounded, C.violet, 'مسابقه', 'همه یک مسیر و یک ترتیب کلمه دارند. اولین نفری که به خط پایان برسد برنده است؛ اگر کسی سقوط کند، بر اساس مسافت رتبه‌بندی می‌شود.'),
    (Icons.public_rounded, C.cyan, 'آنلاین', 'یک نفر اتاق می‌سازد و کدش را به دوستانش (تا ۶ نفر) می‌دهد. بقیه با کد وارد می‌شوند. میزبان زبان، سختی و طول مسیر را انتخاب می‌کند.'),
  ];

  @override
  Widget build(BuildContext context) => AppPage(
        title: 'راهنما',
        child: ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 28), children: [
          for (final s in _steps)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Glass(
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(color: s.$2.withAlpha(40), borderRadius: BorderRadius.circular(14), border: Border.all(color: s.$2.withAlpha(140))),
                    child: Icon(s.$1, color: s.$2),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(s.$3, style: ts(16, w: FontWeight.w800)),
                      const SizedBox(height: 4),
                      Text(s.$4, style: ts(13, color: C.muted, h: 1.8)),
                    ]),
                  ),
                ]),
              ),
            ),
        ]),
      );
}
