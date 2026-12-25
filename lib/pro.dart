import 'dart:async';
import 'dart:math' show min;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:purchases_flutter/purchases_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import 'startup.dart' show BrandBackground, BrandMark, setupText;
import 'pairing.dart' show PairingApi;
import 'trial.dart';

/// Internal debug/profile previews never grant or claim a production trial.
const avoozaPreview=(kDebugMode||kProfileMode)&&bool.fromEnvironment('AVOOZA_PREVIEW');

/// Days shown are derived from the verified server remainder, not local
/// installs or a fresh client-side clock.
int trialDaysRemaining(int seconds)=>seconds<=0?0:((seconds+86399)~/86400).clamp(0,15).toInt();

class ProAccessScope extends InheritedWidget {
  final bool preview,paid,trialActive;
  final int daysLeft;
  final Widget Function(bool details) buildPlans;
  const ProAccessScope({super.key,required super.child,required this.preview,
    required this.paid,required this.trialActive,required this.daysLeft,required this.buildPlans});
  static ProAccessScope? maybeOf(BuildContext context)=>context.dependOnInheritedWidgetOfExactType<ProAccessScope>();
  @override bool updateShouldNotify(covariant ProAccessScope oldWidget)=>true;
}

class ProDetailsPage extends StatelessWidget {
  final String lang;
  const ProDetailsPage({super.key,required this.lang});
  @override Widget build(BuildContext context)=>ProAccessScope.maybeOf(context)?.buildPlans(true)
    ??PlanPage(lang:lang,demo:avoozaPreview,details:true);
}

/// Compact, accessible subscription status directly above the cinematic home.
class ProStatusCard extends StatelessWidget {
  final String lang;
  const ProStatusCard({super.key,required this.lang});
  String msg(String en,String ar,String fr,String nl)=>setupText(lang,en,ar,fr,nl);
  @override Widget build(BuildContext context){
    final access=ProAccessScope.maybeOf(context);
    if(access==null)return const SizedBox.shrink();
    final title=access.paid?msg('PRO active','PRO مفعّل','PRO actif','PRO actief'):
      msg('15-day free trial','تجربة مجانية لمدة 15 يوماً','Essai gratuit de 15 jours','15 dagen gratis proberen');
    final days=access.daysLeft;
    final subtitle=access.preview?
      msg('Preview • no purchases','نسخة تجريبية • لا دفع','Aperçu • aucun achat','Testversie • geen aankopen'):
      access.paid?msg('Manage your plan','إدارة اشتراكك','Gérer votre formule','Beheer je abonnement'):
      access.trialActive?msg('$days of 15 days remaining','باقي $days من 15 يوماً','$days jours restants sur 15','Nog $days van 15 dagen'):
        msg('View PRO plans','تعرف على عروض PRO','Voir les offres PRO','Bekijk PRO-opties');
    return Padding(padding:const EdgeInsets.only(bottom:12), child:Material(
      color:const Color(0xFF171C3A),borderRadius:BorderRadius.circular(16),clipBehavior:Clip.antiAlias,
      child:Ink(decoration:BoxDecoration(
        borderRadius:BorderRadius.circular(16),border:Border.all(color:const Color(0xFF9580DA)),
        gradient:const LinearGradient(colors:[Color(0xFF28204E),Color(0xFF13233E)])),
        child:InkWell(onTap:()=>Navigator.push(context,MaterialPageRoute(builder:(_)=>ProDetailsPage(lang:lang))),
          child:Padding(padding:const EdgeInsets.symmetric(horizontal:12,vertical:10),child:Row(children:[
            Container(padding:const EdgeInsets.symmetric(horizontal:8,vertical:6),
              decoration:BoxDecoration(color:const Color(0xFFFFCF78),borderRadius:BorderRadius.circular(9)),
              child:const Text('PRO',style:TextStyle(color:Color(0xFF211637),fontWeight:FontWeight.w900,fontSize:13))),
            const SizedBox(width:11),
            Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
              Text(title,maxLines:2,overflow:TextOverflow.ellipsis,style:const TextStyle(fontWeight:FontWeight.w800,fontSize:14)),
              const SizedBox(height:2),
              Text(subtitle,maxLines:2,overflow:TextOverflow.ellipsis,
                style:const TextStyle(fontSize:12,color:Colors.white70)),
            ])),
            const Icon(Icons.chevron_right_rounded,color:Color(0xFFFFCF78)),
          ]))))));
  }
}

/// Access comes from the store or a short server-issued trial lease, never a local date.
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
  static const preview=avoozaPreview;
  bool configured = false, active = false, busy = true;
  String? error;
  Package? annual, lifetime;
  SubscriptionOption? annualBase;
  TrialApi? trialApi;
  bool trialActive = false, trialBusy = false, trialExpired = false, trialError = false;
  Timer? leaseTimer;
  Stopwatch? leaseClock;
  int leaseSeconds = 0, serverTrialSeconds=0;
  int get daysLeft=>trialDaysRemaining(serverTrialSeconds-(leaseClock?.elapsed.inSeconds??0));
  bool get android => !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
  Timer? refreshTimer;

  @override
  void initState() {
    super.initState();
    if (preview) return;
    WidgetsBinding.instance.addObserver(this);
    final origin = PairingApi.origin;
    if (android && origin != null) {
      trialApi = TrialApi(origin);
      loadTrial();
    }
    setup();
    refreshTimer = Timer.periodic(const Duration(minutes: 2), (_) {
      if (configured && !busy) refresh();
      if (!active && !trialBusy) loadTrial();
    });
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
      if (mounted) setState(() {
        annual = offerings.current?.annual;
        lifetime = offerings.current?.lifetime;
        annualBase = null;
        if (android) {
          for (final option in annual?.storeProduct.subscriptionOptions ?? <SubscriptionOption>[]) {
            if (option.isBasePlan && !option.isPrepaid && option.billingPeriod?.iso8601 == 'P1Y') {
              annualBase = option;
            }
          }
        }
      });
    } catch (_) {
      if (mounted) setState(() { error = 'unavailable'; annual = null; lifetime = null; annualBase = null; });
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }
  Future<void> loadTrial({bool start = false}) async {
    final api = trialApi;
    if (api == null || trialBusy || active) return;
    setState(() {trialBusy = true; trialError = false;});
    try {
      final status = await api.check(start:start);
      if (!mounted) return;
      leaseTimer?.cancel();
      serverTrialSeconds=status.remainingSeconds;
      leaseSeconds = min(status.remainingSeconds,300);
      leaseClock = Stopwatch()..start();
      setState(() {
        trialActive = status.active;
        trialExpired = status.status == 'expired';
      });
      if (status.active) {
        leaseTimer = Timer(Duration(seconds:leaseSeconds), () {
          if (!mounted) return;
          setState(() {
            trialActive = false;
            if (status.remainingSeconds <= leaseSeconds) trialExpired = true;
          });
          loadTrial();
        });
      }
    } catch (_) {
      if (mounted) setState(() => trialError = true);
    } finally {
      if (mounted) setState(() => trialBusy = false);
    }
  }

  void onCustomer(CustomerInfo info) {
    if (mounted) setState(() => active = info.entitlements.active.containsKey('pro'));
  }
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      if (trialActive && (leaseClock?.elapsed.inSeconds ?? leaseSeconds) >= leaseSeconds) {
        setState(() => trialActive = false);
      }
      if (configured && !busy) refresh();
      if (!active && !trialBusy) loadTrial();
    }
  }
  Future<void> refresh() async {
    try { onCustomer(await Purchases.getCustomerInfo()); } catch (_) {}
  }
  Future<void> transact({bool restore = false, Package? package, SubscriptionOption? option}) async {
    if (!configured || busy || (!restore && package == null && option == null)) return;
    setState(() { busy = true; error = null; });
    try {
      if (restore) {
        onCustomer(await Purchases.restorePurchases());
      } else {
        final result = await Purchases.purchase(option != null
          ? PurchaseParams.subscriptionOption(option)
          : PurchaseParams.package(package!));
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
    leaseTimer?.cancel();
    trialApi?.close();
    WidgetsBinding.instance.removeObserver(this);
    if (configured) Purchases.removeCustomerInfoUpdateListener(onCustomer);
    super.dispose();
  }
  Widget plans(bool details) => PlanPage(
      lang:widget.lang,onLangChanged:details?null:widget.onLangChanged,
      annualPrice:annual?.storeProduct.priceString,lifetimePrice:lifetime?.storeProduct.priceString,
      trialAvailable:trialApi!=null&&!trialExpired&&!trialActive&&!active,
      trialExpired:trialExpired,trialError:trialError,trialRunning:trialActive&&!active,
      daysLeft:daysLeft,paid:active,details:details,demo:preview,
      busy:preview?false:busy||trialBusy,error:preview?null:error,
      onTrial:preview||trialApi==null||trialExpired||trialActive||active?null:()=>loadTrial(start:true),
      onAnnual:preview||active||annual==null||(android&&annualBase==null)?null:
        ()=>android?transact(option:annualBase):transact(package:annual),
      onLifetime:preview||active||lifetime==null?null:()=>transact(package:lifetime),
      onRestore:preview||!configured?null:()=>transact(restore:true),
      onRefresh:preview?null:(){setup();loadTrial();},
    );

  @override
  Widget build(BuildContext context) {
    if(preview||active||trialActive)return ProAccessScope(preview:preview,paid:active,
      trialActive:trialActive,daysLeft:daysLeft,buildPlans:plans,child:widget.child);
    return plans(false);
  }
}

/// Shared storefront and explicitly non-purchasable preview.
class PlanPage extends StatelessWidget {
  final String lang;
  final String? annualPrice, lifetimePrice, error;
  final bool trialAvailable, busy, demo, trialExpired, trialError,details,trialRunning,paid;
  final int daysLeft;
  final VoidCallback? onTrial, onAnnual, onLifetime, onRestore, onRefresh;
  final ValueChanged<String>? onLangChanged;
  const PlanPage({super.key, required this.lang, this.annualPrice, this.lifetimePrice,
    this.error, this.trialAvailable = false, this.busy = false, this.demo = false,
    this.trialExpired = false, this.trialError = false,this.details=false,this.trialRunning=false,this.paid=false,this.daysLeft=0,
    this.onTrial, this.onAnnual, this.onLifetime, this.onRestore, this.onRefresh,
    this.onLangChanged});

  String msg(String en, String ar, String fr, String nl) => setupText(lang,en,ar,fr,nl);

  Widget plan({required IconData icon, required String title, required String price,
      required String description, required Color color, required String action,
      required VoidCallback? callback}) => Card(
    color: const Color(0xFF15192F),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20),
      side: BorderSide(color: color.withValues(alpha:.45))),
    child: Padding(padding: const EdgeInsets.all(17), child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Icon(icon,color:color,size:30),
          const SizedBox(width:12),
          Expanded(child: Text(title,style:const TextStyle(fontWeight:FontWeight.w800,fontSize:18))),
        ]),
        const SizedBox(height:12),
        Text(price,style:TextStyle(color:color,fontSize:26,fontWeight:FontWeight.w900)),
        const SizedBox(height:7),
        Text(description,style:const TextStyle(color:Colors.white70)),
        const SizedBox(height:14),
        FilledButton(onPressed: busy || demo ? null : callback,child:Text(action)),
      ],
    )),
  );

  @override
  Widget build(BuildContext context) {
    final year = msg('year','سنة','an','jaar');
    final annual = annualPrice == null
      ? msg('Target: €5 / year','السعر المستهدف: 5€ / سنة','Prix prévu : 5 € / an','Beoogd: €5 / jaar')
      : '$annualPrice / $year';
    final life = lifetimePrice ?? msg('Target: €10','السعر المستهدف: 10€','Prix prévu : 10 €','Beoogd: €10');
    return Scaffold(
      appBar: demo||details ? AppBar(title:const Text('AVOOZA PRO')) : null,
      body: BrandBackground(child: SafeArea(child: Center(child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth:510),
        child: ListView(shrinkWrap:true,padding:const EdgeInsets.all(20),children:[
          if(onLangChanged != null) Wrap(alignment:WrapAlignment.center,children:[
            for(final e in const {'en':'English','ar':'العربية','fr':'Français','nl':'Nederlands'}.entries)
              TextButton(onPressed:()=>onLangChanged!(e.key),child:Text(e.value)),
          ]),
          const Center(child:BrandMark(size:84)),
          const SizedBox(height:10),
          const Text('AVOOZA PRO',textAlign:TextAlign.center,
            style:TextStyle(fontSize:29,fontWeight:FontWeight.w900,letterSpacing:1)),
          const SizedBox(height:8),
          Text(msg('Live TV • Movies • Series • Radio','قنوات مباشرة • أفلام • مسلسلات • راديو',
            'TV en direct • Films • Séries • Radio','Live-tv • Films • Series • Radio'),textAlign:TextAlign.center),
          if(demo) Padding(padding:const EdgeInsets.symmetric(vertical:12),child:Text(
            msg('Preview only — purchases disabled','معاينة فقط — الدفع غير متاح',
              'Aperçu uniquement — achats désactivés','Alleen voorbeeld — aankopen uitgeschakeld'),
            textAlign:TextAlign.center,style:const TextStyle(color:Color(0xFF22E4D6)))),
          const SizedBox(height:12),
          if(trialRunning) Card(color:const Color(0xFF153C44),child:Padding(padding:const EdgeInsets.all(16),child:Column(
            children:[
              Text(msg('Your 15-day free trial is active','تجربتك المجانية لمدة 15 يوماً مفعّلة',
                'Votre essai gratuit de 15 jours est actif','Je gratis proefperiode van 15 dagen is actief'),
                style:const TextStyle(fontSize:18,fontWeight:FontWeight.w800),textAlign:TextAlign.center),
              const SizedBox(height:8),
              Text(msg('$daysLeft days remaining','باقي $daysLeft يوماً','$daysLeft jours restants','Nog $daysLeft dagen'),
                style:const TextStyle(fontSize:23,color:Color(0xFF25E2D6),fontWeight:FontWeight.w900)),
              const SizedBox(height:8),
              LinearProgressIndicator(value:daysLeft.clamp(0,15)/15,color:const Color(0xFF25E2D6)),
              const SizedBox(height:8),
              Text(msg('No automatic payment when the trial ends.','لا دفع تلقائي بعد انتهاء التجربة.',
                'Aucun paiement automatique à la fin de l’essai.','Geen automatische betaling na de proefperiode.'),
                textAlign:TextAlign.center),
            ]))),
          if(paid) Card(color:const Color(0xFF282047),child:Padding(padding:const EdgeInsets.all(16),child:Column(children:[
              Text(msg('AVOOZA PRO is active','AVOOZA PRO مفعّل','AVOOZA PRO est actif','AVOOZA PRO is actief'),
                style:const TextStyle(fontSize:19,fontWeight:FontWeight.w800)),
              const SizedBox(height:10),
              FilledButton(onPressed:demo?null:()async{
                final uri=Uri.parse(defaultTargetPlatform==TargetPlatform.iOS?
                  'https://apps.apple.com/account/subscriptions':'https://play.google.com/store/account/subscriptions');
                try{if(!await launchUrl(uri,mode:LaunchMode.externalApplication))throw StateError('unavailable');}
                catch(_){if(context.mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(
                  msg('Store unavailable','المتجر غير متاح','Magasin indisponible','Winkel niet beschikbaar'))));}
              },child:Text(msg('Manage subscription','إدارة الاشتراك','Gérer l’abonnement','Abonnement beheren'))),
            ]))),
          if(trialAvailable || demo) plan(icon:Icons.timer_outlined,
            title:msg('Free trial','التجربة المجانية','Essai gratuit','Gratis proberen'),
            price:msg('15 days free','15 يوماً مجاناً','15 jours gratuits','15 dagen gratis'),
            description:msg('No card or subscription required. After 15 days, choose whether to buy. Your app-specific device ID is hashed and checked by AVOOZA to prevent repeated trials.',
              'لا بطاقة ولا اشتراك مسبق. بعد 15 يوماً اختر الشراء إن أردت. يتحقق AVOOZA من معرّف جهاز خاص بالتطبيق ومشفّر بالتجزئة لمنع تكرار التجربة.',
              'Sans carte ni abonnement. Après 15 jours, choisissez d’acheter ou non. AVOOZA vérifie un identifiant d’appareil haché propre à l’application.',
              'Geen kaart of abonnement vereist. Kies na 15 dagen of je wilt kopen. AVOOZA controleert een app-specifieke gehashte apparaat-ID.'),
            color:const Color(0xFF25E2D6),action:msg('Start trial','ابدأ التجربة','Commencer l’essai','Start proefperiode'),callback:onTrial),
          if(trialExpired&&!paid) Padding(padding:const EdgeInsets.all(12),child:Text(
            msg('Your 15-day trial has ended. Choose a plan to continue.',
              'انتهت تجربتك لمدة 15 يوماً. اختر اشتراكاً للمتابعة.',
              'Votre essai de 15 jours est terminé. Choisissez une formule.',
              'Je proefperiode van 15 dagen is voorbij. Kies een abonnement.'),
            textAlign:TextAlign.center)),
          if(trialError&&!paid) Padding(padding:const EdgeInsets.all(12),child:Text(
            msg('Trial service unavailable. Check your connection and try again.',
              'خدمة التجربة غير متاحة. تحقق من اتصالك وحاول مجدداً.',
              'Service d’essai indisponible. Vérifiez la connexion et réessayez.',
              'Proefservice niet beschikbaar. Controleer je verbinding en probeer opnieuw.'),
            textAlign:TextAlign.center)),
          if(!paid)plan(icon:Icons.calendar_month_rounded,
            title:msg('Annual','الاشتراك السنوي','Annuel','Jaarlijks'),price:annual,
            description:msg('Renews yearly unless cancelled.','يتجدد سنوياً ما لم يتم إلغاؤه.',
              'Se renouvelle chaque année sauf annulation.','Jaarlijkse verlenging tenzij geannuleerd.'),
            color:const Color(0xFFB7A2FF),action:msg('Subscribe','اشترك','S’abonner','Abonneren'),callback:onAnnual),
          if(!paid)plan(icon:Icons.all_inclusive_rounded,
            title:msg('Lifetime','مدى الحياة','À vie','Levenslang'),price:life,
            description:msg('One purchase. No recurring payment.','دفعة واحدة، دون تجديد.',
              'Un seul achat, sans renouvellement.','Eenmalige aankoop, geen verlenging.'),
            color:const Color(0xFFFFCF78),action:msg('Buy lifetime','شراء مدى الحياة','Acheter à vie','Levenslang kopen'),callback:onLifetime),
          const SizedBox(height:12),
          Text(msg('The store confirms the final price and offers before payment. Only your own authorized playlists are supported; no channels are included.',
            'يؤكد المتجر السعر النهائي والعروض قبل الدفع. استخدم قوائمك المرخصة فقط؛ لا يتضمن الاشتراك أي قنوات.',
            'Le magasin confirme le prix final et les offres avant paiement. Utilisez vos listes autorisées ; aucune chaîne incluse.',
            'De winkel bevestigt prijs en aanbiedingen vóór betaling. Gebruik eigen toegestane lijsten; geen zenders inbegrepen.'),
            style:const TextStyle(color:Colors.white70)),
          if(busy) const Center(child:Padding(padding:EdgeInsets.all(16),child:CircularProgressIndicator())),
          if(!busy && error != null) Text(error=='inactive'
            ? msg('No active purchase found.','لا توجد عملية شراء نشطة.','Aucun achat actif.','Geen actieve aankoop gevonden.')
            : msg('Store unavailable. Check configuration and connection.','المتجر غير متاح. تحقق من الإعدادات والاتصال.',
              'Magasin indisponible. Vérifiez la configuration et la connexion.','Winkel niet beschikbaar. Controleer configuratie en verbinding.')),
          if(!demo) ...[
            TextButton(onPressed:busy?null:onRestore,child:Text(msg('Restore purchases','استعادة المشتريات','Restaurer les achats','Aankopen herstellen'))),
            TextButton(onPressed:busy?null:onRefresh,child:Text(msg('Refresh','تحديث','Actualiser','Vernieuwen'))),
          ],
        ]),
      )))),
    );
  }
}

