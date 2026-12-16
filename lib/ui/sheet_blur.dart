import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// Comparison build: `--dart-define=MYCASH_SHEET_BLUR=live`.
const kSheetLiveBlur = String.fromEnvironment('MYCASH_SHEET_BLUR') == 'live';
const kSheetBarrier = .42;
const kSheetDepthScale = .95;
const kSheetMotion = Duration(milliseconds: 340);
final sheetDepth = ValueNotifier<int>(0);

/// Wraps painted app content (including any already-open routes).
final sheetCaptureKey = GlobalKey();

/// One transient capture. The source is released as soon as blur is finished;
/// the blurred image stays alive through the route's reverse transition.
class SheetSnapshot extends ChangeNotifier {
  ui.Image? _image;
  ui.Image? get image => _image;
  Size? logicalSize;
  bool _started = false;
  bool _closed = false;

  Future<void> grab(double sigma) async {
    if (_started || _closed) return;
    _started = true;
    final context = sheetCaptureKey.currentContext;
    final render = context?.findRenderObject();
    if (context == null ||
        render is! RenderRepaintBoundary ||
        !render.attached ||
        !render.hasSize ||
        render.size.isEmpty) {
      return;
    }
    var painted = true;
    // debugNeedsPaint is not safe to call in profile or release mode.
    assert(() {
      painted = !render.debugNeedsPaint;
      return true;
    }());
    if (!painted) return;
    logicalSize = render.size;
    // MediaQuery includes Display Zoom, so the smaller logical capture
    // still lands at the real physical resolution after painting.
    final dpr = MediaQuery.maybeDevicePixelRatioOf(context) ??
        View.of(context).devicePixelRatio;
    ui.Image? source;
    ui.Picture? picture;
    try {
      source = await render.toImage(pixelRatio: dpr);
      if (_closed) return;
      final recorder = ui.PictureRecorder();
      final rect = Rect.fromLTWH(
          0, 0, source.width.toDouble(), source.height.toDouble());
      final canvas = Canvas(recorder, rect)..clipRect(rect);
      canvas.drawImage(
        source,
        Offset.zero,
        Paint()
          ..imageFilter = ui.ImageFilter.blur(
            sigmaX: sigma * dpr,
            sigmaY: sigma * dpr,
            tileMode: ui.TileMode.clamp,
          ),
      );
      picture = recorder.endRecording();
      final blurred = await picture.toImage(source.width, source.height);
      if (_closed) {
        blurred.dispose();
        return;
      }
      _image = blurred;
      notifyListeners();
    } catch (_) {
      // A surface recreation/capture failure must not block the sheet.
      // The normal route barrier still dims the live page.
    } finally {
      picture?.dispose();
      source?.dispose();
    }
  }

  @override
  void dispose() {
    if (_closed) return;
    _closed = true;
    _image?.dispose();
    _image = null;
    super.dispose();
  }
}

/// Snapshot and live comparison use the same logical sigma and status-bar
/// cutoff. Only the live comparison installs a BackdropFilter in the tree.
class SheetBlurLayer extends StatelessWidget {
  const SheetBlurLayer({
    super.key,
    required this.animation,
    required this.sigma,
    required this.snapshot,
    required this.nested,
  });

  final Animation<double> animation;
  final double sigma;
  final SheetSnapshot? snapshot;
  final bool nested;

  @override
  Widget build(BuildContext context) {
    final snap = snapshot;
    final pad = MediaQuery.viewPaddingOf(context).top;
    if (snap == null) {
      return Positioned.fill(
        top: pad,
        child: IgnorePointer(
          child: ClipRect(
            child: BackdropFilter(
              enabled: animation.value > 0,
              filter: ui.ImageFilter.blur(sigmaX: sigma, sigmaY: sigma),
              child: const SizedBox.expand(),
            ),
          ),
        ),
      );
    }
    final height = MediaQuery.sizeOf(context).height;
    final progress = animation.value;
    final reversing = animation.status == AnimationStatus.reverse;
    final zoom = reversing
        ? 1 - Curves.easeOut.transform(1 - progress)
        : Curves.easeOut.transform(progress);
    final scale = nested ? kSheetDepthScale : 1 - (1 - kSheetDepthScale) * zoom;
    final fade = Curves.ease.transform(progress);
    return Positioned.fill(
      top: pad,
      child: IgnorePointer(
        child: ClipRect(
          child: Stack(clipBehavior: Clip.none, children: [
            Positioned(
              top: -pad,
              left: 0,
              right: 0,
              height: height,
              child: ListenableBuilder(
                listenable: snap,
                builder: (context, _) {
                  final image = snap.image;
                  if (image == null ||
                      snap.logicalSize != MediaQuery.sizeOf(context)) {
                    return const SizedBox.expand();
                  }
                  return Transform.scale(
                    scale: scale,
                    child: RawImage(
                      image: image,
                      fit: BoxFit.fill,
                      filterQuality: FilterQuality.low,
                      color: const Color(0xFF000000)
                          .withValues(alpha: kSheetBarrier * fade),
                      colorBlendMode: BlendMode.srcATop,
                      opacity: AlwaysStoppedAnimation(fade),
                    ),
                  );
                },
              ),
            ),
          ]),
        ),
      ),
    );
  }
}
