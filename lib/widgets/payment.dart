import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_cashfree_pg_sdk/api/cferrorresponse/cferrorresponse.dart';
import 'package:flutter_cashfree_pg_sdk/api/cfpayment/cfwebcheckoutpayment.dart';
import 'package:flutter_cashfree_pg_sdk/api/cfpaymentgateway/cfpaymentgatewayservice.dart';
import 'package:flutter_cashfree_pg_sdk/api/cfsession/cfsession.dart';
import 'package:flutter_cashfree_pg_sdk/utils/cfenums.dart';
import 'package:webview_flutter/webview_flutter.dart';
import '../app/config.dart';
import '../app/theme.dart';
import '../data/api.dart';
import 'ui.dart';

/// Payment, chosen by the back end for each stay (prebook['paymentOptions']):
///   cashfree      → Cashfree checkout (RateHawk, FX-Port, Hotelbeds, partner). Money comes to LMD, in INR.
///   pay_at_place  → "Pay at property": nothing charged now (partner stays only).
///   nuitee        → Nuitee card form in a WebView. Money goes to Nuitee, in the supplier currency.
///
/// onPaid is only a HINT ({prebookId, method}). The parent then calls POST /book, and the back end
/// itself checks that Cashfree/Nuitee really took the money. Never treat onPaid as proof of payment.
class PaymentPanel extends StatefulWidget {
  const PaymentPanel({super.key, required this.prebook, required this.onPaid, this.guest});
  final Map prebook;
  final Map? guest;
  final void Function(Map<String, String> p) onPaid;
  @override
  State<PaymentPanel> createState() => _PaymentPanelState();
}

class _PaymentPanelState extends State<PaymentPanel> {
  String? err;
  WebViewController? web;
  bool busy = false, webLoading = true;
  bool _hintSent = false; // one /book per payment attempt (SDK and WebView can both fire twice)

  // Read from the prebook response; never hard-code which supplier uses which method.
  late final List<String> options = ((widget.prebook['paymentOptions'] as List?) ?? [widget.prebook['paymentProvider'] ?? 'cashfree'])
      .map((e) => '$e')
      .where((e) => e.isNotEmpty)
      .toList();

  late String method = options.isNotEmpty ? options.first : 'cashfree';
  final cf = CFPaymentGatewayService();
  String get pid => '${widget.prebook['prebookId']}';
  static String get returnBase => '${Config.siteUrl}/nuitee-return';

  void _hint(String m) {
    if (_hintSent) return;
    _hintSent = true;
    widget.onPaid({'prebookId': pid, 'method': m});
  }

  @override
  void initState() {
    super.initState();
    if (Config.demo) return;

    cf.setCallback(
          (orderId) {
        if (!mounted) return;
        setState(() { busy = false; err = null; });
        _hint('cashfree'); // hint only; parent calls /book
      },
          (CFErrorResponse e, String orderId) {
        if (!mounted) return;
        setState(() { busy = false; err = e.getMessage() ?? 'Payment was not completed. Try again.'; });
      },
    );

    if (method == 'nuitee') _nuitee();
  }

  Future<void> _cashfree() async {
    setState(() { busy = true; err = null; });
    _hintSent = false;
    try {
      final r = await api.pay(pid) as Map;
      // Paid in an earlier session: skip the SDK and go straight to /book.
      if (r['alreadyPaid'] == true) {
        if (mounted) setState(() => busy = false);
        _hint('cashfree');
        return;
      }
      final c = r['cashfree'] as Map;
      final session = CFSessionBuilder()
      // Environment comes from the back end, not the app's env: a mismatch fails with "session invalid".
          .setEnvironment('${c['environment']}' == 'production' ? CFEnvironment.PRODUCTION : CFEnvironment.SANDBOX)
          .setOrderId('${c['orderId']}')
          .setPaymentSessionId('${c['paymentSessionId']}')
          .build();
      cf.doPayment(CFWebCheckoutPaymentBuilder().setSession(session).build());
    } catch (e) {
      if (mounted) setState(() { busy = false; err = '$e'.replaceFirst('Exception: ', ''); });
    }
  }

  void _nuitee() {
    final p = widget.prebook;
    // Every prebook has its own secretKey. It goes to the SDK only: never logged, never stored.
    final ret = '$returnBase?prebookId=$pid';
    final cfg = jsonEncode({
      'publicKey': p['publicKey'] ?? Config.paymentEnv,
      'secretKey': p['secretKey'],
      'returnUrl': ret,
      'targetElement': '#pay',
      'appearance': {'theme': 'flat'},
      'options': {'business': {'name': Config.brand}},
      'submitButton': {'text': 'Pay ${p['payableCurrency'] ?? ''} ${p['payableAmount'] ?? ''}'.trim()},
    });
    final html = '<!doctype html><html><head><meta name="viewport" content="width=device-width,initial-scale=1">'
        '<style>body{margin:0;padding:16px;font-family:-apple-system,Roboto,sans-serif}</style>'
        '<script src="https://payment-wrapper.liteapi.travel/dist/liteAPIPayment.js?v=a1"></script></head>'
        '<body><div id="pay"></div><script>'
        'window.addEventListener("load",function(){'
        'if(!window.LiteAPIPayment){Pay.postMessage("load_error");return;}'
        'new LiteAPIPayment($cfg).handlePayment();});'
        '</script></body></html>';
    web = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..addJavaScriptChannel('Pay', onMessageReceived: (m) {
        if (m.message == 'load_error' && mounted) {
          setState(() => err = 'Payment form could not be loaded. Check your connection and try again.');
        }
      })
      ..setNavigationDelegate(NavigationDelegate(
        onPageFinished: (_) { if (mounted) setState(() => webLoading = false); },
        onNavigationRequest: (req) {
          final uri = Uri.tryParse(req.url);
          final expected = Uri.tryParse(returnBase);
          final isReturn = uri != null && expected != null && uri.scheme == expected.scheme && uri.host == expected.host && uri.path == expected.path;
          if (isReturn) {
            _hint('nuitee'); // hint only; Nuitee refuses to book an unpaid transaction
            return NavigationDecision.prevent;
          }
          return NavigationDecision.navigate; // Stripe and 3DS pages stay inside the WebView
        },
      ))
    // baseUrl gives the page a real https origin, which the card form needs.
      ..loadHtmlString(html, baseUrl: '${Config.siteUrl}/');
  }

  static const _label = {
    'cashfree': ['Pay online', 'UPI, card or net banking'],
    'pay_at_place': ['Pay at property', 'Nothing charged now. Pay at check-in.'],
    'nuitee': ['Pay by card', 'Secure card payment'],
  };

  @override
  Widget build(BuildContext context) {
    if (Config.demo) {
      return CardBox(padding: const EdgeInsets.all(14), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text('Demo mode: no real payment is taken.', style: metaStyle(13)), const SizedBox(height: 10),
        Btn('Pay and confirm (demo)', icon: Icons.lock_outline, onTap: () => widget.onPaid({'prebookId': pid, 'method': 'demo'})),
      ]));
    }
    final p = widget.prebook;
    final e = err == null ? const SizedBox() : Padding(padding: const EdgeInsets.only(top: 8), child: Text(err!, style: const TextStyle(color: C.berryStrong, fontSize: 13)));
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (options.length > 1) ...options.map((m) => Padding(padding: const EdgeInsets.only(bottom: 8), child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () => setState(() { method = m; err = null; if (m == 'nuitee' && web == null) _nuitee(); }),
          child: CardBox(padding: const EdgeInsets.all(12), child: Row(children: [
            Icon(method == m ? Icons.radio_button_checked : Icons.radio_button_off, color: C.berry, size: 20), const SizedBox(width: 10),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(_label[m]?[0] ?? m, style: const TextStyle(fontWeight: FontWeight.w700)), Text(_label[m]?[1] ?? '', style: metaStyle()),
            ])),
          ]))))),
      if (method == 'cashfree') ...[
        Btn(busy ? 'Opening…' : 'Pay securely', icon: Icons.lock_outline, onTap: busy ? null : _cashfree),
        const SizedBox(height: 6),
        Text('UPI, card or net banking · Cashfree', style: metaStyle()),
      ],
      if (method == 'pay_at_place') ...[
        Text('Nothing is charged now. Payment is due at check-in. Check the cancellation terms above.', style: metaStyle(13)),
        const SizedBox(height: 8),
        Btn('Confirm, pay at property', icon: Icons.check, onTap: () => widget.onPaid({'prebookId': pid, 'method': 'pay_at_place'})),
      ],
      if (method == 'nuitee' && web != null) ...[
        // Nuitee charges in the supplier currency, which can differ from the INR price.
        if (p['payableAmount'] != null)
          Padding(padding: const EdgeInsets.only(bottom: 8), child: Text('You will be charged ${p['payableCurrency']} ${p['payableAmount']} by our payment partner.', style: metaStyle(13))),
        SizedBox(height: 460, child: ClipRRect(borderRadius: BorderRadius.circular(14), child: Stack(children: [
          WebViewWidget(controller: web!),
          if (webLoading) const Center(child: CircularProgressIndicator()),
        ]))),
      ],
      e,
    ]);
  }
}