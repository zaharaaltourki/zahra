import 'package:material_ui/material_ui.dart';

import '../widgets/common.dart';

class _Lesson {
  const _Lesson(this.icon, this.title, this.body);
  final IconData icon;
  final String title;
  final String body;
}

const _lessons = [
  _Lesson(
    Icons.diamond,
    'ما هو العيار؟',
    'العيار يقيس نسبة الذهب في القطعة من 24 جزءاً. عيار 24 يعني ذهب صافٍ تقريباً، '
        'وعيار 21 يعني 21 جزءاً ذهب و3 أجزاء معادن أخرى تجعله أقوى. كلما زاد العيار زاد السعر وزادت الطراوة.',
  ),
  _Lesson(
    Icons.handyman,
    'ما هي المصنعية؟',
    'هي أجرة صناعة القطعة، وتُحسب غالباً لكل غرام. القطع المنقوشة والمشغولة يدوياً مصنعيتها أعلى. '
        'المصنعية تدفعها عند الشراء ولا تسترجعها عند البيع.',
  ),
  _Lesson(
    Icons.currency_exchange,
    'لماذا يتغيّر السعر كل يوم؟',
    'سعر الذهب في ليبيا = السعر العالمي للذهب بالدولار × سعر الدولار في السوق الموازي. '
        'إذا ارتفع أيٌّ منهما ارتفع سعر الذهب في المحلات.',
  ),
  _Lesson(
    Icons.savings,
    'ذهب للزينة أم للادخار؟',
    'للادخار: اختر السبائك أو الليرات أو القطع الثقيلة البسيطة لأن مصنعيتها قليلة. '
        'للزينة: اختر ما يعجبك، لكن اعلم أن جزءاً من سعرها (المصنعية) لن يعود عند البيع.',
  ),
  _Lesson(
    Icons.monetization_on,
    'الليرة الذهبية',
    'الليرة الإنجليزية وزنها حوالي 8 غرامات عيار 22. سهلة البيع والشراء وسعرها قريب من سعر الذهب نفسه، '
        'لذلك يفضّلها كثيرون للادخار.',
  ),
  _Lesson(
    Icons.balance,
    'كيف أبيع ذهبي بسعر عادل؟',
    'اعرف الوزن والعيار، وافتح «التقدير» لترى قيمة الذهب اليوم. اسأل أكثر من محل، ولا تقبل سعراً أقل بكثير من قيمة الذهب.',
  ),
];

class LearnScreen extends StatelessWidget {
  const LearnScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: libyanAppBar('تعلّم الذهب'),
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
