import 'package:material_ui/material_ui.dart';

import '../l10n.dart';
import '../widgets/common.dart';

class _Lesson {
  const _Lesson(
    this.icon,
    this.titleAr,
    this.bodyAr,
    this.titleEn,
    this.bodyEn,
  );
  final IconData icon;
  final String titleAr;
  final String bodyAr;
  final String titleEn;
  final String bodyEn;
  String get title => tr(titleAr, titleEn);
  String get body => tr(bodyAr, bodyEn);
}

const _lessons = <_Lesson>[
  _Lesson(
    Icons.diamond,
    'ما هو العيار؟',
    'العيار يقيس نسبة الذهب في القطعة من 24 جزءاً. عيار 24 يعني ذهب صافٍ تقريباً، '
        'وعيار 21 يعني 21 جزءاً ذهب و3 أجزاء معادن أخرى تجعله أقوى. كلما زاد العيار زاد السعر وزادت الطراوة.',
    'What is a karat?',
    'Karat measures how much of a piece is gold, out of 24 parts. 24k is almost pure gold; 21k means 21 parts gold and 3 parts other metals that make it stronger. The higher the karat, the higher the price and the softer the gold.',
  ),
  _Lesson(
    Icons.handyman,
    'ما هي المصنعية؟',
    'هي أجرة صناعة القطعة، وتُحسب غالباً لكل غرام. القطع المنقوشة والمشغولة يدوياً مصنعيتها أعلى. '
        'المصنعية تدفعها عند الشراء ولا تسترجعها عند البيع.',
    'What is the making charge?',
    'It is the cost of making the piece, usually charged per gram. Engraved and handmade pieces cost more to make. You pay the making charge when buying and do not get it back when selling.',
  ),
  _Lesson(
    Icons.currency_exchange,
    'لماذا يتغيّر السعر كل يوم؟',
    'سعر الذهب في ليبيا = السعر العالمي للذهب بالدولار × سعر الدولار في السوق الموازي. '
        'إذا ارتفع أيٌّ منهما ارتفع سعر الذهب في المحلات.',
    'Why does the price change every day?',
    'Gold price in Libya = world gold price in dollars × the black-market dollar rate. If either goes up, gold prices in the shops go up.',
  ),
  _Lesson(
    Icons.savings,
    'ذهب للزينة أم للادخار؟',
    'للادخار: اختر السبائك أو الليرات أو القطع الثقيلة البسيطة لأن مصنعيتها قليلة. '
        'للزينة: اختر ما يعجبك، لكن اعلم أن جزءاً من سعرها (المصنعية) لن يعود عند البيع.',
    'Gold for wearing or for saving?',
    'For saving: choose bars, gold liras or heavy plain pieces, because their making charge is low. For wearing: choose what you like, but know that part of the price (the making charge) will not come back when you sell.',
  ),
  _Lesson(
    Icons.monetization_on,
    'الليرة الذهبية',
    'الليرة الإنجليزية وزنها حوالي 8 غرامات عيار 22. سهلة البيع والشراء وسعرها قريب من سعر الذهب نفسه، '
        'لذلك يفضّلها كثيرون للادخار.',
    'The gold lira',
    'The English gold sovereign (lira) weighs about 8 grams of 22k gold. It is easy to buy and sell and its price is close to the value of the gold itself, so many people prefer it for saving.',
  ),
  _Lesson(
    Icons.balance,
    'كيف أبيع ذهبي بسعر عادل؟',
    'اعرف الوزن والعيار، وافتح «التقدير» لترى قيمة الذهب اليوم. اسأل أكثر من محل، ولا تقبل سعراً أقل بكثير من قيمة الذهب.',
    'How do I sell my gold at a fair price?',
    'Know the weight and karat, and open "Value" to see what the gold is worth today. Ask more than one shop, and don\'t accept a price far below the value of the gold.',
  ),
];

class LearnScreen extends StatelessWidget {
  const LearnScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: libyanAppBar(tr('تعلّم الذهب', 'Learn about gold')),
      body: ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        itemCount: _lessons.length,
        separatorBuilder: (_, _) => const SizedBox(height: 10),
        itemBuilder: (_, i) {
          final l = _lessons[i];
          return AppCard(
            padding: EdgeInsets.zero,
            child: Theme(
              data: Theme.of(context)
                  .copyWith(dividerColor: Colors.transparent),
              child: ExpansionTile(
                leading: GoldIcon(l.icon, size: 40),
                iconColor: AppColors.accent,
                collapsedIconColor: AppColors.muted,
                title: Text(
                  l.title,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                childrenPadding: const EdgeInsets.fromLTRB(18, 0, 18, 18),
                children: [
                  Text(
                    l.body,
                    style: const TextStyle(
                      height: 1.7,
                      fontSize: 15,
                      color: AppColors.text,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
