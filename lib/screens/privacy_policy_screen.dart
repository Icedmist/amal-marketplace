import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../config/brand.dart';
import '../theme/app_theme.dart';

class PrivacyPolicyScreen extends StatelessWidget {
  const PrivacyPolicyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Privacy Policy')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 36),
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              gradient: const LinearGradient(
                colors: [AmalColors.navyDeep, AmalColors.navy],
              ),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.privacy_tip_outlined,
                  color: AmalColors.goldSoft,
                  size: 30,
                ),
                SizedBox(height: 10),
                Text(
                  'AMAL Market Link Privacy Policy',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                    fontSize: 18,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  'Effective December 13, 2026 · Ahmad Market Link (AMAL)',
                  style: TextStyle(color: AmalColors.goldSoft, fontSize: 12),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          const _PolicyCard(
            title: '1. Information we collect',
            body:
                'When you create an account or place an order, we collect your name, email address, phone number, and delivery address so we can process and deliver your purchases.\n\n'
                'Your shopping cart, wishlist, preferred language, and recent searches are stored locally on your device to personalize your shopping experience.\n\n'
                'If you use camera search or upload a product photo as a seller/admin, AMAL accesses only the photo you choose.',
          ),
          const _PolicyCard(
            title: '2. Payment security',
            body:
                'Online card, bank transfer, and USSD payments are handled securely by Paystack. AMAL never sees or stores your full card number, CVV, or banking PIN.',
          ),
          const _PolicyCard(
            title: '3. How we use your information',
            body:
                'We use your information strictly to manage your account, calculate location-based delivery fees, fulfill and track orders, send order alerts you opt into, and provide customer support. We never sell your personal data.',
          ),
          const _PolicyCard(
            title: '4. Data sharing & protection',
            body:
                'All data sent by the AMAL app is encrypted in transit over HTTPS. We share only the minimum details needed with delivery staff, verified sellers fulfilling your order, and Paystack for payment verification.',
          ),
          const _PolicyCard(
            title: '5. Account & data deletion',
            body:
                'You can request permanent deletion of your AMAL account and personal data at any time from Account → Profile → Delete account, or by emailing ${AmalBrand.supportEmail} from your registered email address. Verified requests are completed within 7 business days.',
          ),
          const _PolicyCard(
            title: '6. Contact us',
            body:
                'Ahmad Market Link (AMAL)\n'
                'Block F, Shop No. 250, Jimeta Ultra Modern Market, Adamawa State, Nigeria.\n'
                'Email: ${AmalBrand.supportEmail}\n'
                'WhatsApp: +234 810 015 0575',
          ),
          const SizedBox(height: 6),
          OutlinedButton.icon(
            onPressed: () => launchUrl(
              Uri(
                scheme: 'mailto',
                path: AmalBrand.supportEmail,
                query: 'subject=AMAL Privacy Inquiry',
              ),
            ),
            icon: const Icon(Icons.mail_outline),
            label: const Text('Contact Privacy Support'),
          ),
        ],
      ),
    );
  }
}

class _PolicyCard extends StatelessWidget {
  const _PolicyCard({required this.title, required this.body});

  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE8ECF3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontWeight: FontWeight.w800,
              color: AmalColors.navy,
              fontSize: 14.5,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            body,
            style: const TextStyle(
              color: AmalColors.ink,
              height: 1.5,
              fontSize: 13.5,
            ),
          ),
        ],
      ),
    );
  }
}
