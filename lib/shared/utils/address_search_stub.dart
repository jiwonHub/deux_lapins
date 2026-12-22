import 'dart:async';
import 'dart:convert';

import 'package:deux_lapins/shared/utils/address_search_result.dart';
import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

Future<AddressSearchResult?> searchKoreanAddress(BuildContext context) {
  return Navigator.of(context, rootNavigator: true).push<AddressSearchResult>(
    MaterialPageRoute<AddressSearchResult>(
      fullscreenDialog: true,
      builder: (_) => const _NativeAddressSearchPage(),
    ),
  );
}

class _NativeAddressSearchPage extends StatefulWidget {
  const _NativeAddressSearchPage();

  @override
  State<_NativeAddressSearchPage> createState() =>
      _NativeAddressSearchPageState();
}

class _NativeAddressSearchPageState extends State<_NativeAddressSearchPage> {
  WebViewController? _controller;
  Timer? _loadTimer;

  bool _loading = true;
  bool _completed = false;

  String? _error;

  int _requestId = 0;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    final requestId = ++_requestId;

    _loadTimer?.cancel();

    setState(() {
      _loading = true;
      _completed = false;
      _error = null;
      _controller = null;
    });

    try {
      final controller = WebViewController();

      await controller.setJavaScriptMode(JavaScriptMode.unrestricted);

      await controller.setBackgroundColor(Colors.white);

      await controller.addJavaScriptChannel(
        'AddressBridge',
        onMessageReceived: (message) {
          if (!mounted || requestId != _requestId) {
            return;
          }

          _onMessage(message);
        },
      );

      await controller.setNavigationDelegate(
        NavigationDelegate(
          onWebResourceError: (error) {
            if (!mounted ||
                requestId != _requestId ||
                error.isForMainFrame != true) {
              return;
            }

            debugPrint('[ADDRESS SEARCH] ${error.description}');

            _showError('주소 검색 서비스에 연결할 수 없습니다.');
          },
          onNavigationRequest: (request) {
            final uri = Uri.tryParse(request.url);

            if (request.url == 'about:blank') {
              return NavigationDecision.navigate;
            }

            if (!request.isMainFrame) {
              return uri?.scheme == 'https'
                  ? NavigationDecision.navigate
                  : NavigationDecision.prevent;
            }

            if (uri?.scheme == 'https' &&
                uri?.host == 'deux-lapins-shop.web.app') {
              return NavigationDecision.navigate;
            }

            return NavigationDecision.prevent;
          },
        ),
      );

      if (!mounted || requestId != _requestId) {
        return;
      }

      setState(() {
        _controller = controller;
      });

      _loadTimer = Timer(const Duration(seconds: 20), () {
        if (!mounted || requestId != _requestId || !_loading) {
          return;
        }

        _showError('주소 검색 연결 시간이 초과되었습니다.');
      });

      await controller.loadHtmlString(
        _html,
        baseUrl: 'https://deux-lapins-shop.web.app/',
      );
    } catch (error) {
      if (!mounted || requestId != _requestId) {
        return;
      }

      debugPrint('[ADDRESS SEARCH] $error');

      _showError('주소 검색을 초기화하지 못했습니다.');
    }
  }

  void _showError(String message) {
    if (!mounted || _completed) return;

    _loadTimer?.cancel();

    setState(() {
      _loading = false;
      _error = message;
    });
  }

  void _onMessage(JavaScriptMessage message) {
    if (!mounted || _completed) return;

    try {
      final decoded = jsonDecode(message.message);

      if (decoded is! Map<String, dynamic>) {
        return;
      }

      final type = decoded['type'];

      if (type == 'ready') {
        _loadTimer?.cancel();

        setState(() {
          _loading = false;
          _error = null;
        });

        return;
      }

      if (type == 'error') {
        _showError(decoded['message']?.toString() ?? '주소 검색에 실패했습니다.');

        return;
      }

      if (type != 'selected') return;

      final postcode = decoded['postcode']?.toString().trim() ?? '';

      final address = decoded['address']?.toString().trim() ?? '';

      if (!RegExp(r'^\d{5}$').hasMatch(postcode) || address.isEmpty) {
        _showError('선택한 주소 정보가 올바르지 않습니다.');
        return;
      }

      if (ModalRoute.of(context)?.isCurrent != true) {
        return;
      }

      _completed = true;
      _loadTimer?.cancel();

      Navigator.of(
        context,
      ).pop(AddressSearchResult(postcode: postcode, address: address));
    } catch (error) {
      debugPrint('[ADDRESS SEARCH RESULT] $error');

      _showError('주소 검색 결과를 처리하지 못했습니다.');
    }
  }

  @override
  void dispose() {
    _requestId++;
    _loadTimer?.cancel();

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;

    return Scaffold(
      appBar: AppBar(title: const Text('주소 찾기')),
      body: SafeArea(
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (controller != null)
              WebViewWidget(key: ObjectKey(controller), controller: controller),

            if (_loading)
              const ColoredBox(
                color: Colors.white,
                child: Center(
                  child: CircularProgressIndicator(strokeWidth: 1.5),
                ),
              ),

            if (_error != null)
              ColoredBox(
                color: Theme.of(context).scaffoldBackgroundColor,
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.error_outline, size: 32),
                        const SizedBox(height: 16),
                        Text(_error!, textAlign: TextAlign.center),
                        const SizedBox(height: 20),
                        OutlinedButton(
                          onPressed: _load,
                          child: const Text('다시 시도'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  static const String _html = '''
<!DOCTYPE html>
<html lang="ko">
<head>
  <meta charset="UTF-8">
  <meta name="viewport"
        content="width=device-width, initial-scale=1.0">

  <style>
    html, body, #postcode {
      margin: 0;
      padding: 0;
      width: 100%;
      height: 100%;
    }
  </style>
</head>

<body>
  <div id="postcode"></div>

  <script>
    function sendMessage(data) {
      AddressBridge.postMessage(
        JSON.stringify(data)
      );
    }

    function reportError(message) {
      sendMessage({
        type: 'error',
        message: message
      });
    }

    function startPostcode() {
      try {
        new kakao.Postcode({
          width: '100%',
          height: '100%',

          oncomplete: function(data) {
            sendMessage({
              type: 'selected',
              postcode: data.zonecode,
              address: data.roadAddress ||
                       data.jibunAddress
            });
          }

        }).embed(
          document.getElementById('postcode'),
          { autoClose: false }
        );

        sendMessage({
          type: 'ready'
        });

      } catch (error) {
        reportError(
          '주소 검색 초기화에 실패했습니다.'
        );
      }
    }
  </script>

  <script
    src="https://t1.kakaocdn.net/mapjsapi/bundle/postcode/prod/postcode.v2.js"
    onload="startPostcode()"
    onerror="reportError('주소 검색 서비스를 불러오지 못했습니다.')">
  </script>
</body>
</html>
''';
}
