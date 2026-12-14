import 'package:material_ui/material_ui.dart';

import '../core/pricing.dart';
import '../l10n.dart';
import '../widgets/common.dart';

class HallmarkScreen extends StatelessWidget {
  const HallmarkScreen({super.key});

  @override
  Widget build(BuildContext context) {
    Widget tip(IconData icon, String title, String body) => Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: AppCard(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            GoldIcon(icon, size: 40),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 16.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    body,
                    style: const TextStyle(
                      color: AppColors.muted,
                      height: 1.6,
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );

    return Scaffold(
      appBar: libyanAppBar(tr('التحقق من الدمغة', 'Check the hallmark')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        children: [
          InfoNote(
            tr(
              'الدمغة رقم صغير محفور على القطعة (غالباً عند القفل أو داخل الخاتم) يدل على العيار. '
                  'استعمل عدسة مكبرة أو كاميرا الهاتف لقراءته.',
              'The hallmark is a small number stamped on the piece (often by the clasp or inside a ring) that shows the karat. '
                  'Use a magnifying glass or your phone camera to read it.',
            ),
          ),
          SectionTitle(tr('ماذا يعني الرقم؟', 'What does the number mean?')),
          AppCard(
            padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 16),
            child: Column(
              children: [
                for (final k in goldKarats)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 9),
                    child: Row(
                      children: [
                        SizedBox(
                          width: 64,
                          child: Text(
                            k.stamp,
                            style: const TextStyle(
                              color: AppColors.accent,
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        Expanded(
                          child: Text(
                            tr(
                              'عيار ${k.karat}  ·  ${(k.purity * 100).toStringAsFixed(1)}% ذهب',
                              '${k.karat}k  ·  ${(k.purity * 100).toStringAsFixed(1)}% gold',
                            ),
                            style: const TextStyle(fontSize: 16),
                          ),
                        ),
                      ],
                    ),
                  ),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 9),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 64,
                        child: Text(
                          '925',
                          style: TextStyle(
                            color: AppColors.muted,
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      Expanded(
                        child: Text(
                          tr(
                            'هذه فضة وليست ذهباً!',
                            'This is silver, not gold!',
                          ),
                          style: TextStyle(fontSize: 16),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          SectionTitle(
            tr(
              'علامات الذهب المطلي أو المزيّف',
              'Signs of plated or fake gold',
            ),
          ),
          tip(
            Icons.warning_amber,
            tr('حروف GP أو GF أو HGE أو RGP', 'Letters GP, GF, HGE or RGP'),
            tr(
              'تعني مطلي بالذهب أو مغلّف به (Gold Plated / Gold Filled). القطعة ليست ذهباً حقيقياً.',
              'They mean gold plated or gold filled. The piece is not real gold.',
            ),
          ),
          tip(
            Icons.search_off,
            tr('لا توجد دمغة أبداً', 'No hallmark at all'),
            tr(
              'ليس دليلاً قاطعاً على التزييف، لكنه سبب للحذر وطلب فاتورة.',
              'Not proof that it is fake, but a reason to be careful and ask for a receipt.',
            ),
          ),
          tip(
            Icons.color_lens,
            tr('تغيّر اللون عند الأطراف', 'Colour change at the edges'),
            tr(
              'إذا ظهر لون نحاسي أو فضي تحت الذهب عند الاحتكاك فهي غالباً مطلية.',
              'If a copper or silver colour shows under the gold where it rubs, it is probably plated.',
            ),
          ),
          tip(
            Icons.attractions,
            tr('المغناطيس', 'The magnet test'),
            tr(
              'الذهب لا ينجذب للمغناطيس. إن انجذبت القطعة بقوة فهي ليست ذهباً، '
                  'لكن عدم الانجذاب لا يثبت أنها ذهب.',
              'Gold is not attracted to a magnet. If the piece sticks strongly it is not gold, '
                  'but not sticking does not prove it is gold.',
            ),
          ),
          SectionTitle(tr('نصائح عند الشراء', 'Tips when buying')),
          tip(
            Icons.receipt_long,
            tr('اطلب فاتورة مفصّلة', 'Ask for a detailed receipt'),
            tr(
              'يُكتب فيها الوزن والعيار وسعر الغرام والمصنعية.',
              'It should show the weight, karat, gram price and making charge.',
            ),
          ),
          tip(
            Icons.storefront,
            tr('اشترِ من محل معروف', 'Buy from a known shop'),
            tr(
              'وقارن سعر الغرام بالسعر في التطبيق قبل الدفع.',
              'And compare the gram price with the price in the app before paying.',
            ),
          ),
          const SizedBox(height: 6),
          InfoNote(
            tr(
              'هذه النصائح للتوعية فقط. الفحص الأكيد يكون عند صائغ موثوق أو بجهاز فحص الذهب.',
              'These tips are for awareness only. A sure test is done by a trusted goldsmith or a gold testing machine.',
            ),
            icon: Icons.shield_outlined,
          ),
        ],
      ),
    );
  }
}
