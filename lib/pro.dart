import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:purchases_flutter/purchases_flutter.dart';

/// Access comes from store-verified entitlement, not a local date or flag.
class ProGate extends StatefulWidget {
  final Widget child;
  final String lang;
  final ValueChanged<String> onLangChanged;
  const ProGate({super.key, required this.child, required this.lang, required this.onLangChanged});
  @override
  State<ProGate> createState() => _ProGateState();
}

class _ProGateState extends State<ProGate> with WidgetsBindingObserver {
  static const androidKey = String.fromEnvironment('RC_ANDROID_KEY');
  static const iosKey = String.fromEnvironment('RC_IOS_KEY');
  static const preview = kDebugMode && bool.fromEnvironment('AVOOZA_PREVIEW');
  bool configured = false, active = false, busy = true;
  String? error;
  Package? annual;
  Timer? refreshTimer;
  String msg(String en, String ar, String fr, String nl) =>
      {'ar': ar, 'fr': fr, 'nl': nl}[widget.lang] ?? en;

  @override
  void initState() {
    super.initState();
    if (preview) return;
    WidgetsBinding.instance.addObserver(this);
    setup();
    refreshTimer = Timer.periodic(const Duration(minutes: 5), (_) { if (configured && !busy) refresh(); });
  }
  Future<void> setup() async {
    if (busy && configured) return;
    if (mounted) setState(() { busy = true; error = null; });
    try {
      final key = !kIsWeb && defaultTargetPlatform == TargetPlatform.android
          ? androidKey
          : !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS
              ? iosKey : '';
      if (key.isEmpty) throw StateError('Billing not configured');
      if (!configured) {
        await Purchases.configure(PurchasesConfiguration(key));
        if (!mounted) return;
        configured = true;
        Purchases.addCustomerInfoUpdateListener(onCustomer);
      }
      onCustomer(await Purchases.getCustomerInfo());
      final offerings = await Purchases.getOfferings();
      if (mounted) setState(() => annual = offerings.current?.annual);
    } catch (_) {
      if (mounted) setState(() => error = 'unavailable');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }
  void onCustomer(CustomerInfo info) {
    if (mounted) setState(() => active = info.entitlements.active.containsKey('pro'));
  }
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && configured && !busy) refresh();
  }
  Future<void> refresh() async {
    try { onCustomer(await Purchases.getCustomerInfo()); } catch (_) {}
  }
  Future<void> transact({required bool restore}) async {
    if (!configured || busy || (!restore && annual == null)) return;
    setState(() { busy = true; error = null; });
    try {
      if (restore) {
        onCustomer(await Purchases.restorePurchases());
      } else {
        final result = await Purchases.purchase(PurchaseParams.package(annual!));
        onCustomer(result.customerInfo);
      }
      if (mounted && !active) setState(() => error = 'inactive');
    } on PlatformException catch (e) {
      if (mounted && PurchasesErrorHelper.getErrorCode(e) !=
          PurchasesErrorCode.purchaseCancelledError) {
        setState(() => error = 'unavailable');
      }
    } catch (_) {
      if (mounted) setState(() => error = 'unavailable');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }
  @override
  void dispose() {
    refreshTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    if (configured) Purchases.removeCustomerInfoUpdateListener(onCustomer);
    super.dispose();
  }
  @override
  Widget build(BuildContext context) {
    if (preview || active) return widget.child;
    final price = annual?.storeProduct.priceString;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(28),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Wrap(alignment: WrapAlignment.center, children: [
                    for (final entry in const {'en':'English','ar':'العربية','fr':'Français','nl':'Nederlands'}.entries)
                      TextButton(onPressed: () => widget.onLangChanged(entry.key), child: Text(entry.value)),
                  ]),
                  const Icon(Icons.workspace_premium_rounded, size: 72,
                      color: Color(0xFFFFCF78)),
                  const SizedBox(height: 16),
                  const Text('AVOOZA PRO', textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 32, fontWeight: FontWeight.w900)),
                  const SizedBox(height: 12),
                  Text(msg('7-day free trial for eligible new subscribers',
                    'تجربة مجانية 7 أيام للمشتركين الجدد المؤهلين',
                    '7 jours offerts aux nouveaux abonnés éligibles',
                    '7 dagen gratis voor in aanmerking komende nieuwe abonnees'),
                    textAlign: TextAlign.center),
                  const SizedBox(height: 16),
                  Text(price == null ? msg('Target: €12 / year', 'السعر المستهدف: 12€ / سنة',
                      'Prix prévu : 12 € / an', 'Beoogde prijs: €12 / jaar')
                    : price + ' / ' + msg('year','سنة','an','jaar'),
                    textAlign: TextAlign.center, style: const TextStyle(fontSize: 24)),
                  const SizedBox(height: 24),
                  Text(msg('Live TV • Movies • Series • Radio',
                    'قنوات مباشرة • أفلام • مسلسلات • راديو',
                    'TV en direct • Films • Séries • Radio',
                    'Live-tv • Films • Series • Radio'), textAlign: TextAlign.center),
                  const SizedBox(height: 16),
                  Text(msg(
                    'Use your own authorized playlists. Renews annually unless cancelled. The store confirms actual price, free-trial eligibility and renewal terms before payment.',
                    'استعمل قوائمك المرخصة. يتجدد الاشتراك سنوياً ما لم تلغه. يؤكد المتجر السعر الفعلي وأهلية التجربة وشروط التجديد قبل الدفع.',
                    'Utilisez vos propres listes autorisées. Renouvellement annuel sauf annulation. Le magasin confirme le prix et votre éligibilité avant paiement.',
                    'Gebruik eigen toegestane afspeellijsten. Jaarlijkse verlenging tenzij geannuleerd. De winkel bevestigt prijs en proefperiode vóór betaling.')),
                  const SizedBox(height: 24),
                  if (busy) const Center(child: CircularProgressIndicator()),
                  if (!busy && error != null)
                    Text(error == 'inactive'
                      ? msg('No active subscription found.', 'لا يوجد اشتراك نشط.', 'Aucun abonnement actif.', 'Geen actief abonnement.')
                      : msg('Store unavailable. Check configuration and connection.',
                        'المتجر غير متاح. تحقق من الإعدادات والاتصال.',
                        'Magasin indisponible. Vérifiez la configuration et la connexion.',
                        'Winkel niet beschikbaar. Controleer configuratie en verbinding.')),
                  FilledButton(
                    onPressed: busy || annual == null ? null : () => transact(restore: false),
                    child: Text(msg('View offer & subscribe','عرض العرض والاشتراك','Voir l’offre et s’abonner','Bekijk aanbod en abonneer'))),
                  TextButton(
                    onPressed: configured && !busy ? () => transact(restore: true) : null,
                    child: Text(msg('Restore purchases','استعادة الاشتراك','Restaurer les achats','Aankopen herstellen'))),
                  TextButton(onPressed: busy ? null : setup,
                    child: Text(msg('Refresh','تحديث','Actualiser','Vernieuwen'))),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
