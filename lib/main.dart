import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const KingAsadApp());
}

class KingAsadApp extends StatelessWidget {
  const KingAsadApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'KING ASAD',
      home: WebsitePage(),
    );
  }
}

class WebsitePage extends StatefulWidget {
  const WebsitePage({super.key});

  @override
  State<WebsitePage> createState() => _WebsitePageState();
}

class _WebsitePageState extends State<WebsitePage> {
  late final WebViewController controller;
  bool isLoading = true;
  bool hasError = false;

  static const String targetUrl =
      'https://king-asad2017.github.io/king-asad-deutsch-lernen/';

  // دامنه مجاز برای باز شدن داخل خود WebView
  static const String allowedHost = 'king-asad2017.github.io';

  @override
  void initState() {
    super.initState();

    controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(
        NavigationDelegate(
          onNavigationRequest: (NavigationRequest request) async {
            final uri = Uri.tryParse(request.url);
            if (uri == null) return NavigationDecision.prevent;

            final isWebScheme = uri.scheme == 'http' || uri.scheme == 'https';
            final isSameDomain =
                isWebScheme && uri.host.toLowerCase() == allowedHost;

            // اگر لینک در همین دامنه سایت باشد، داخل WebView باز می‌شود
            if (isSameDomain) {
              return NavigationDecision.navigate;
            }

            // سایر لینک‌ها (واتساپ، تماس، ایمیل، شبکه اجتماعی یا سایت‌های خارجی) بیرون از WebView باز می‌شوند
            await _openExternalUrl(uri);
            return NavigationDecision.prevent;
          },
          onPageStarted: (url) {
            if (!mounted) return;
            setState(() {
              isLoading = true;
              hasError = false;
            });
          },
          onPageFinished: (url) {
            if (!mounted) return;
            setState(() {
              isLoading = false;
            });
          },
          onWebResourceError: (error) {
            if (error.isForMainFrame ?? true) {
              if (!mounted) return;
              setState(() {
                isLoading = false;
                hasError = true;
              });
            }
          },
        ),
      )
      ..loadRequest(Uri.parse(targetUrl));
  }

  Future<void> _openExternalUrl(Uri uri) async {
    try {
      final launched = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
      if (!launched && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('امکان باز کردن این لینک وجود ندارد.'),
          ),
        );
      }
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('خطا هنگام باز کردن لینک بیرونی.'),
        ),
      );
    }
  }

  Future<void> _refreshPage() async {
    setState(() {
      hasError = false;
    });
    await controller.reload();
  }

  Future<void> _handleBackNavigation() async {
    if (await controller.canGoBack()) {
      await controller.goBack();
    } else if (mounted) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        await _handleBackNavigation();
      },
      child: Scaffold(
        body: SafeArea(
          child: Stack(
            children: [
              RefreshIndicator(
                onRefresh: _refreshPage,
                child: WebViewWidget(controller: controller),
              ),
              if (isLoading)
                const Center(
                  child: CircularProgressIndicator(),
                ),
              if (hasError && !isLoading)
                Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text(
                          'صفحه بارگذاری نشد. اتصال اینترنت خود را بررسی کنید.',
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 16),
                        ElevatedButton(
                          onPressed: () {
                            controller.loadRequest(Uri.parse(targetUrl));
                          },
                          child: const Text('تلاش مجدد'),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
