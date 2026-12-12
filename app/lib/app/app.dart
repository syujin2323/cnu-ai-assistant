// 루트 위젯. docs/architecture.md '한눈에 보기'(앱), '디자인 토큰', '데모 모드', '화면 이동'.
//
// [RootApp]은 Firebase를 부르지 않는다. Firebase·폰 DB·설정 준비는 `bootstrap.dart`가 runApp
// 전에 끝내므로, 화면 테스트는 `ProviderScope(overrides: ...)` 안에 [RootApp]만 띄운다.
// 앱이 백그라운드에서 돌아올 때(resumed) 하는 일도 여기서 건다.

import 'dart:async';

import 'package:cnu_ai_assistant/app/notification_permission.dart';
import 'package:cnu_ai_assistant/app/providers.dart';
import 'package:cnu_ai_assistant/app/router.dart';
import 'package:cnu_ai_assistant/app/theme.dart';
import 'package:cnu_ai_assistant/design/motion.dart';
import 'package:cnu_ai_assistant/design/strings.dart';
import 'package:cnu_ai_assistant/design/tokens.dart';
import 'package:cnu_ai_assistant/design/widgets/app_toast.dart';
import 'package:flutter/services.dart' show SystemUiOverlayStyle;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// 앱의 루트 위젯. 한국어 전용, 밝은 테마 고정.
class RootApp extends ConsumerStatefulWidget {
  const RootApp({super.key});

  @override
  ConsumerState<RootApp> createState() => _RootAppState();
}

class _RootAppState extends ConsumerState<RootApp> {
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      // 돌아올 때의 확인이 그사이 누른 알림을 알 수 있게 사라질 때 표시를 지운다.
      onHide: () => ref.read(startRulesProvider).onHide(),
      onResume: _onResume,
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  /// 앱이 백그라운드에서 돌아왔을 때(resumed). 처음 실행은 시작 위치 규칙이 따로 맡는다.
  void _onResume() {
    // (R1) 백그라운드 작업이 폰 DB에 쓴 변경을 화면 스트림에 알리는 `markTablesUpdated`를 여기서
    // 먼저 부른다(docs/architecture.md '앱 코드 규약'의 백그라운드 작업).
    // 하루가 바뀌었고 그날 브리핑을 아직 보지 않았으면 시작 위치 규칙을 다시 돌린다.
    unawaited(ref.read(startRulesProvider).onResume());
    // 자리를 비운 사이 지난 제안과 놓친 블록을 바로 고친다.
    unawaited(ref.read(planControllerProvider.notifier).recalculate());
  }

  @override
  Widget build(BuildContext context) {
    // 앱을 켠 동안 재계산 계기를 늘 듣는다(결과가 바뀌어도 이 위젯은 다시 그리지 않음).
    ref.listen(planControllerProvider, (_, _) {});
    // 확정을 되돌리지 않았는지 늘 본다(02 홈이 알림 권한을 물을 때 읽음).
    ref.listen(notificationPermissionAskProvider, (_, _) {});
    return MaterialApp.router(
      title: AppStrings.appName,
      routerConfig: ref.watch(routerProvider),
      theme: buildAppTheme(),
      darkTheme: buildAppTheme(brightness: Brightness.dark),
      // R0는 라이트만 쓴다(다크는 R1).
      themeMode: ThemeMode.light,
      locale: const Locale('ko'),
      supportedLocales: const [Locale('ko')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      debugShowCheckedModeBanner: false,
      builder: (context, child) {
        // OS의 애니메이션 끄기 신호는 앱 바인딩이 무시하고(`app/app_binding.dart`), 위젯이 보는 MediaQuery의
        // 값도 같게 둔다(docs/decisions.md 2026-11-14 'OS의 애니메이션 끄기 신호는 앱 전체에서 무시한다').
        // 글자 배율 등 그 밖의 값은 그대로 둔다.
        final media = MediaQuery.of(context).copyWith(disableAnimations: false);
        // webview_flutter와 그 플랫폼 구현, flutter_riverpod가 아직 package:flutter/material.dart를
        // import하므로 그 위젯들이 옛 Theme·MaterialLocalizations를 찾을 수 있게 감싼다. material_ui
        // 1.8.0의 폐기 안내는 '의존성이 material_ui로 옮겨 가는 동안만 쓰는 임시 도구'라는 뜻이다.
        // 의존성이 모두 옮겨 가면 이 줄을 지운다.
        // 모션 프리셋 위젯은 등급을 MotionScope에서 읽는다(화면 테스트는 off로 덮어씀).
        return MotionScope(
          level: ref.watch(motionLevelProvider),
          child: MediaQuery(
            data: media,
            // ignore: deprecated_member_use
            child: MaterialUiCompatibilityBridge(
              // 상태 표시줄·내비게이션 바는 테마를 따른다. 화면이 따로 정하지 않으면 이 값이 쓰이므로, 어두운
              // 화면(주간 돌아보기)이 바꾼 밝은 아이콘과 검은 내비게이션 바가 그 화면을 닫은 뒤 밝은 화면 위에
              // 남지 않는다.
              child: AnnotatedRegion<SystemUiOverlayStyle>(
                value: _systemBarsStyle(
                  Theme.of(context).brightness,
                  AppColors.of(context).bg,
                ),
                child: _ToastFrame(child: child!),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// 테마 밝기([brightness])에 맞춘 상태 표시줄·내비게이션 바 모양. 밝은 테마면 두 바 모두 어두운 아이콘이다.
///
/// 비워 둔 값은 Android가 앞의 값을 그대로 두므로, 다른 화면이 바꿀 수 있는 값은 모두 정한다. 상태 표시줄은
/// 투명하게 두어 화면이 그 아래까지 그린다. 내비게이션 바 색은 아래 탭 바와 같은 바탕색([background])이고, 화면이
/// 내비게이션 바 아래까지 그리는 Android 15 이상(edge-to-edge)에서는 색을 쓰지 않고 아이콘 밝기만 쓴다.
SystemUiOverlayStyle _systemBarsStyle(Brightness brightness, Color background) {
  final icons = brightness == Brightness.light
      ? Brightness.dark
      : Brightness.light;
  return SystemUiOverlayStyle(
    statusBarColor: const Color(0x00000000),
    // Android는 아이콘의 밝기, iOS는 상태 표시줄 뒤 배경의 밝기로 정한다.
    statusBarIconBrightness: icons,
    statusBarBrightness: brightness,
    systemNavigationBarColor: background,
    systemNavigationBarIconBrightness: icons,
  );
}

/// 모든 화면 위에 앱의 토스트 하나를 그린다(`app/toast_controller.dart`). 시트·전체 화면 위에도 그리고,
/// 토스트가 생기고 없어져도 아래 화면(Navigator)의 상태는 그대로 둔다.
class _ToastFrame extends ConsumerWidget {
  const _ToastFrame({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final toast = ref.watch(toastControllerProvider);
    return AppToastLayer(
      visible: toast?.visible ?? false,
      toast: toast == null
          ? null
          : AppToast(
              text: toast.text,
              onUndo: toast.undoable
                  ? () => unawaited(
                      ref.read(toastControllerProvider.notifier).undo(),
                    )
                  : null,
            ),
      child: child,
    );
  }
}
