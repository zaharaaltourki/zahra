import 'package:material_ui/material_ui.dart';

import '../core/pricing.dart';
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
      appBar: libyanAppBar('التحقق من الدمغة'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        children: [
          const InfoNote(
            'الدمغة رقم صغير محفور على القطعة (غالباً عند القفل أو داخل الخاتم) يدل على العيار. '
            'استعمل عدسة مكبرة أو كاميرا الهاتف لقراءته.',
          ),
          const SectionTitle('ماذا يعني الرقم؟'),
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
                            'عيار ${k.karat}  ·  ${(k.purity * 100).toStringAsFixed(1)}% ذهب',
                            style: const TextStyle(fontSize: 16),
                          ),
                        ),
                      ],
                    ),
                  ),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 9),
                  child: Row(
                    children: const [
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
                          'هذه فضة وليست ذهباً!',
                          style: TextStyle(fontSize: 16),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SectionTitle('علامات الذهب المطلي أو المزيّف'),
          tip(
            Icons.warning_amber,
            'حروف GP أو GF أو HGE أو RGP',
            'تعني مطلي بالذهب أو مغلّف به (Gold Plated / Gold Filled). القطعة ليست ذهباً حقيقياً.',
          ),
          tip(
            Icons.search_off,
            'لا توجد دمغة أبداً',
            'ليس دليلاً قاطعاً على التزييف، لكنه سبب للحذر وطلب فاتورة.',
          ),
          tip(
            Icons.color_lens,
            'تغيّر اللون عند الأطراف',
            'إذا ظهر لون نحاسي أو فضي تحت الذهب عند الاحتكاك فهي غالباً مطلية.',
          ),
          tip(
            Icons.attractions,
            'المغناطيس',
            'الذهب لا ينجذب للمغناطيس. إن انجذبت القطعة بقوة فهي ليست ذهباً، '
                'لكن عدم الانجذاب لا يثبت أنها ذهب.',
          ),
          const SectionTitle('نصائح عند الشراء'),
          tip(
            Icons.receipt_long,
            'اطلب فاتورة مفصّلة',
            'يُكتب فيها الوزن والعيار وسعر الغرام والمصنعية.',
          ),
          tip(
            Icons.storefront,
            'اشترِ من محل معروف',
            'وقارن سعر الغرام بالسعر في التطبيق قبل الدفع.',
          ),
          const SizedBox(height: 6),
          const InfoNote(
            'هذه النصائح للتوعية فقط. الفحص الأكيد يكون عند صائغ موثوق أو بجهاز فحص الذهب.',
            icon: Icons.shield_outlined,
          ),
        ],
      ),
    );
  }
}
