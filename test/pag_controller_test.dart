import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pag_flutter_plus/pag_flutter_plus.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('play and setProgress are forwarded to the platform channel', () async {
    final PagController controller = PagController();
    final String channelName = 'pag_flutter_plus/controller_${controller.id}';
    final List<MethodCall> calls = <MethodCall>[];

    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      MethodChannel(channelName),
      (MethodCall call) async {
        calls.add(call);
        return null;
      },
    );

    controller.attach();
    await controller.play();
    await controller.setProgress(0.5);

    expect(calls, hasLength(2));
    expect(calls[0].method, 'play');
    expect(calls[1].method, 'setProgress');
    expect(calls[1].arguments, <String, dynamic>{'progress': 0.5});

    controller.detach();
    controller.dispose();
  });

  test('calls before the view is attached throw a clear error', () async {
    final PagController controller = PagController();
    expect(controller.play(), throwsA(isA<StateError>()));
    controller.dispose();
  });
}
