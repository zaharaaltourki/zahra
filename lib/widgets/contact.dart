import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../l10n.dart';
import 'common.dart';

/// Ways to reach Wazna. Shown on the More page and in Settings.
class ContactLink {
  const ContactLink(this.icon, this.label, this.handle, this.url);
  final IconData icon;
  final String label;
  final String handle;
  final String url;
}

const contactEmail = 'info@wazna.ly';

List<ContactLink> contactLinks() => [
  ContactLink(
    Icons.mail_outline,
    tr('البريد', 'Email'),
    contactEmail,
    'mailto:$contactEmail',
  ),
  ContactLink(
    Icons.music_note_outlined,
    'TikTok',
    '@wazna.ly',
    'https://www.tiktok.com/@wazna.ly',
  ),
  ContactLink(
    Icons.camera_alt_outlined,
    'Instagram',
    '@wazna.ly',
    'https://www.instagram.com/wazna.ly',
  ),
];

class ContactSection extends StatelessWidget {
  const ContactSection({super.key});

  @override
  Widget build(BuildContext context) {
    final links = contactLinks();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionTitle(tr('تواصل معنا', 'Contact us')),
        AppCard(
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              for (var i = 0; i < links.length; i++) ...[
                if (i > 0) Divider(height: 1, color: AppColors.cardBorder),
                _ContactRow(links[i]),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _ContactRow extends StatelessWidget {
  const _ContactRow(this.link);
  final ContactLink link;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () =>
          launchUrl(Uri.parse(link.url), mode: LaunchMode.externalApplication),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            GoldIcon(link.icon, size: 38),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                link.label,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            // Handles and addresses read left to right in both languages.
            Text(
              link.handle,
              textDirection: TextDirection.ltr,
              style: TextStyle(color: AppColors.muted, fontSize: 14),
            ),
            const SizedBox(width: 4),
            Icon(Icons.open_in_new, size: 16, color: AppColors.muted),
          ],
        ),
      ),
    );
  }
}
