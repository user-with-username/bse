import 'dart:async';
import 'dart:convert';
import 'dart:ffi';
import 'dart:io';
import 'dart:isolate';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:bse/core/constants/strings.dart';
import 'package:ffi/ffi.dart';

import 'sc_vector_shape.dart';
export 'sc_vector_shape.dart';

final class _ScHandle extends Opaque {}

typedef _ScOpenStartNative = Int32 Function(
  Pointer<Utf8>,
  Pointer<Pointer<Utf8>>,
);
typedef _ScOpenStartDart = int Function(Pointer<Utf8>, Pointer<Pointer<Utf8>>);
typedef _ScOpenStatusNative = Int32 Function(Int32);
typedef _ScOpenStatusDart = int Function(int);
typedef _ScOpenFinishNative = Pointer<_ScHandle> Function(
  Int32,
  Pointer<Pointer<Utf8>>,
);
typedef _ScOpenFinishDart = Pointer<_ScHandle> Function(
  int,
  Pointer<Pointer<Utf8>>,
);
typedef _ScCloseNative = Void Function(Pointer<_ScHandle>);
typedef _ScCloseDart = void Function(Pointer<_ScHandle>);
typedef _ScCountNative = Int32 Function(Pointer<_ScHandle>);
typedef _ScCountDart = int Function(Pointer<_ScHandle>);
typedef _ScNameNative = Pointer<Utf8> Function(Pointer<_ScHandle>, Int32);
typedef _ScNameDart = Pointer<Utf8> Function(Pointer<_ScHandle>, int);
typedef _ScSymbolsCopyNative = Int32 Function(
  Pointer<_ScHandle>,
  Int32,
  Pointer<Int32>,
  Pointer<Int32>,
  Pointer<Int32>,
  Pointer<Uint8>,
  Int32,
);
typedef _ScSymbolsCopyDart = int Function(
  Pointer<_ScHandle>,
  int,
  Pointer<Int32>,
  Pointer<Int32>,
  Pointer<Int32>,
  Pointer<Uint8>,
  int,
);
typedef _ScRenderTextFieldCountNative = Int32 Function(
  Pointer<_ScHandle>,
  Int32,
  Int32,
);
typedef _ScRenderTextFieldCountDart = int Function(
  Pointer<_ScHandle>,
  int,
  int,
);
typedef _ScRenderTextFieldsCopyNative = Int32 Function(
  Pointer<_ScHandle>,
  Int32,
  Int32,
  Int32,
  Pointer<Int32>,
  Pointer<Float>,
);
typedef _ScRenderTextFieldsCopyDart = int Function(
  Pointer<_ScHandle>,
  int,
  int,
  int,
  Pointer<Int32>,
  Pointer<Float>,
);
typedef _ScRenderMaskCountNative = Int32 Function(
  Pointer<_ScHandle>,
  Int32,
  Int32,
);
typedef _ScRenderMaskCountDart = int Function(Pointer<_ScHandle>, int, int);
typedef _ScRenderMaskTriangleCountNative = Int32 Function(
  Pointer<_ScHandle>,
  Int32,
  Int32,
);
typedef _ScRenderMaskTriangleCountDart = int Function(
  Pointer<_ScHandle>,
  int,
  int,
);
typedef _ScRenderMaskTrianglesCopyNative = Int32 Function(
  Pointer<_ScHandle>,
  Int32,
  Int32,
  Int32,
  Pointer<Float>,
);
typedef _ScRenderMaskTrianglesCopyDart = int Function(
  Pointer<_ScHandle>,
  int,
  int,
  int,
  Pointer<Float>,
);
typedef _ScTextFieldGetInfoNative = Int32 Function(
  Pointer<_ScHandle>,
  Int32,
  Pointer<Float>,
  Pointer<Int32>,
  Pointer<Uint32>,
  Pointer<Float>,
);
typedef _ScTextFieldGetInfoDart = int Function(
  Pointer<_ScHandle>,
  int,
  Pointer<Float>,
  Pointer<Int32>,
  Pointer<Uint32>,
  Pointer<Float>,
);
typedef _ScTextFieldGetStringNative = Int32 Function(
  Pointer<_ScHandle>,
  Int32,
  Int32,
  Pointer<Int8>,
  Int32,
);
typedef _ScTextFieldGetStringDart = int Function(
  Pointer<_ScHandle>,
  int,
  int,
  Pointer<Int8>,
  int,
);
typedef _ScTextFieldSetInfoNative = Int32 Function(
  Pointer<_ScHandle>,
  Int32,
  Pointer<Float>,
  Pointer<Int32>,
  Pointer<Uint32>,
  Float,
);
typedef _ScTextFieldSetInfoDart = int Function(
  Pointer<_ScHandle>,
  int,
  Pointer<Float>,
  Pointer<Int32>,
  Pointer<Uint32>,
  double,
);
typedef _ScTextFieldSetStringNative = Int32 Function(
  Pointer<_ScHandle>,
  Int32,
  Int32,
  Pointer<Utf8>,
);
typedef _ScTextFieldSetStringDart = int Function(
  Pointer<_ScHandle>,
  int,
  int,
  Pointer<Utf8>,
);
typedef _ScCreateTextFieldNative = Int32 Function(
  Pointer<_ScHandle>,
  Int32,
  Int32,
  Pointer<Utf8>,
);
typedef _ScCreateTextFieldDart = int Function(
  Pointer<_ScHandle>,
  int,
  int,
  Pointer<Utf8>,
);
typedef _ScCreateModifierNative = Int32 Function(
  Pointer<_ScHandle>,
  Int32,
  Int32,
  Int32,
  Pointer<Utf8>,
);
typedef _ScCreateModifierDart = int Function(
  Pointer<_ScHandle>,
  int,
  int,
  int,
  Pointer<Utf8>,
);
typedef _ScModifierSetTypeNative = Int32 Function(
  Pointer<_ScHandle>,
  Int32,
  Int32,
);
typedef _ScModifierSetTypeDart = int Function(Pointer<_ScHandle>, int, int);
typedef _ScMovieClipsCopyNative = Int32 Function(
  Pointer<_ScHandle>,
  Int32,
  Pointer<Int32>,
  Pointer<Int32>,
  Pointer<Int32>,
  Pointer<Int32>,
  Pointer<Uint8>,
  Int32,
);
typedef _ScMovieClipsCopyDart = int Function(
  Pointer<_ScHandle>,
  int,
  Pointer<Int32>,
  Pointer<Int32>,
  Pointer<Int32>,
  Pointer<Int32>,
  Pointer<Uint8>,
  int,
);
typedef _ScIndexNative = Int32 Function(Pointer<_ScHandle>, Int32);
typedef _ScIndexDart = int Function(Pointer<_ScHandle>, int);
typedef _ScMovieClipLayersCopyNative = Int32 Function(
  Pointer<_ScHandle>,
  Int32,
  Int32,
  Pointer<Int32>,
  Pointer<Uint8>,
  Int32,
);
typedef _ScMovieClipLayersCopyDart = int Function(
  Pointer<_ScHandle>,
  int,
  int,
  Pointer<Int32>,
  Pointer<Uint8>,
  int,
);
typedef _ScMovieClipLayersCopyRangeNative = Int32 Function(
  Pointer<_ScHandle>,
  Int32,
  Int32,
  Int32,
  Pointer<Int32>,
  Pointer<Uint8>,
  Int32,
);
typedef _ScMovieClipLayersCopyRangeDart = int Function(
  Pointer<_ScHandle>,
  int,
  int,
  int,
  Pointer<Int32>,
  Pointer<Uint8>,
  int,
);
typedef _ScFrameLabelNative = Int32 Function(
  Pointer<_ScHandle>,
  Int32,
  Int32,
  Pointer<Int8>,
  Int32,
);
typedef _ScFrameLabelDart = int Function(
  Pointer<_ScHandle>,
  int,
  int,
  Pointer<Int8>,
  int,
);
typedef _ScLayerVisibleNative = Int32 Function(
  Pointer<_ScHandle>,
  Int32,
  Int32,
  Int32,
);
typedef _ScLayerVisibleDart = int Function(Pointer<_ScHandle>, int, int, int);
typedef _ScLayerSetVisibleNative = Int32 Function(
  Pointer<_ScHandle>,
  Int32,
  Int32,
  Int32,
  Int32,
);
typedef _ScLayerSetVisibleDart = int Function(
  Pointer<_ScHandle>,
  int,
  int,
  int,
  int,
);
typedef _ScClipSetFpsNative = Int32 Function(Pointer<_ScHandle>, Int32, Int32);
typedef _ScClipSetFpsDart = int Function(Pointer<_ScHandle>, int, int);
typedef _ScFrameActionNative = Int32 Function(Pointer<_ScHandle>, Int32, Int32);
typedef _ScFrameActionDart = int Function(Pointer<_ScHandle>, int, int);
typedef _ScFrameSimpleNative = Int32 Function(Pointer<_ScHandle>, Int32);
typedef _ScFrameSimpleDart = int Function(Pointer<_ScHandle>, int);
typedef _ScLayerMoveNative = Int32 Function(
  Pointer<_ScHandle>,
  Int32,
  Int32,
  Int32,
);
typedef _ScLayerMoveDart = int Function(Pointer<_ScHandle>, int, int, int);
typedef _ScLayerAddNative = Int32 Function(
  Pointer<_ScHandle>,
  Int32,
  Int32,
  Int32,
  Pointer<Utf8>,
);
typedef _ScLayerAddDart = int Function(
  Pointer<_ScHandle>,
  int,
  int,
  int,
  Pointer<Utf8>,
);
typedef _ScLayerReplaceSymbolNative = Int32 Function(
  Pointer<_ScHandle>,
  Int32,
  Int32,
  Int32,
);
typedef _ScLayerReplaceSymbolDart = int Function(
  Pointer<_ScHandle>,
  int,
  int,
  int,
);
typedef _ScLayerSetNameNative = Int32 Function(
  Pointer<_ScHandle>,
  Int32,
  Int32,
  Pointer<Utf8>,
);
typedef _ScLayerSetNameDart = int Function(
  Pointer<_ScHandle>,
  int,
  int,
  Pointer<Utf8>,
);
typedef _ScMatrixGetNative = Int32 Function(
  Pointer<_ScHandle>,
  Int32,
  Int32,
  Int32,
  Pointer<Float>,
);
typedef _ScMatrixGetDart = int Function(
  Pointer<_ScHandle>,
  int,
  int,
  int,
  Pointer<Float>,
);
typedef _ScMatrixSetNative = Int32 Function(
  Pointer<_ScHandle>,
  Int32,
  Int32,
  Int32,
  Pointer<Float>,
);
typedef _ScMatrixSetDart = int Function(
  Pointer<_ScHandle>,
  int,
  int,
  int,
  Pointer<Float>,
);
typedef _ScStageViewportAspectNative = Int32 Function(
  Pointer<_ScHandle>,
  Float,
);
typedef _ScStageViewportAspectDart = int Function(Pointer<_ScHandle>, double);
typedef _ScAlphaGetNative = Int32 Function(
  Pointer<_ScHandle>,
  Int32,
  Int32,
  Int32,
  Pointer<Float>,
);
typedef _ScAlphaGetDart = int Function(
  Pointer<_ScHandle>,
  int,
  int,
  int,
  Pointer<Float>,
);
typedef _ScAlphaSetNative = Int32 Function(
  Pointer<_ScHandle>,
  Int32,
  Int32,
  Int32,
  Float,
);
typedef _ScAlphaSetDart = int Function(
  Pointer<_ScHandle>,
  int,
  int,
  int,
  double,
);
typedef _ScSaveNative = Int32 Function(
  Pointer<_ScHandle>,
  Pointer<Utf8>,
  Pointer<Pointer<Utf8>>,
);
typedef _ScSaveDart = int Function(
  Pointer<_ScHandle>,
  Pointer<Utf8>,
  Pointer<Pointer<Utf8>>,
);
typedef _ScSaveStartNative = Int32 Function(
  Pointer<_ScHandle>,
  Pointer<Utf8>,
  Pointer<Pointer<Utf8>>,
);
typedef _ScSaveStartDart = int Function(
  Pointer<_ScHandle>,
  Pointer<Utf8>,
  Pointer<Pointer<Utf8>>,
);
typedef _ScSaveStatusNative = Int32 Function(Pointer<_ScHandle>, Int32);
typedef _ScSaveStatusDart = int Function(Pointer<_ScHandle>, int);
typedef _ScSaveErrorNative = Pointer<Utf8> Function(Pointer<_ScHandle>, Int32);
typedef _ScSaveErrorDart = Pointer<Utf8> Function(Pointer<_ScHandle>, int);
typedef _ScSaveReleaseNative = Void Function(Pointer<_ScHandle>, Int32);
typedef _ScSaveReleaseDart = void Function(Pointer<_ScHandle>, int);
typedef _ScDocumentInfoNative = Int32 Function(Pointer<_ScHandle>);
typedef _ScDocumentInfoDart = int Function(Pointer<_ScHandle>);
typedef _ScDocumentSaveFlagsNative = Uint32 Function(Pointer<_ScHandle>);
typedef _ScDocumentSaveFlagsDart = int Function(Pointer<_ScHandle>);
typedef _ScSaveConfigureNative = Int32 Function(
  Pointer<_ScHandle>,
  Int32,
  Int32,
  Uint32,
);
typedef _ScSaveConfigureDart = int Function(Pointer<_ScHandle>, int, int, int);
typedef _ScRgbaNative = Pointer<Uint8> Function(
  Pointer<_ScHandle>,
  Int32,
  Pointer<Int32>,
  Pointer<Int32>,
);
typedef _ScRgbaDart = Pointer<Uint8> Function(
  Pointer<_ScHandle>,
  int,
  Pointer<Int32>,
  Pointer<Int32>,
);
typedef _ScRenderStartNative = Int32 Function(
  Pointer<_ScHandle>,
  Int32,
  Int32,
  Int32,
  Pointer<Pointer<Utf8>>,
);
typedef _ScRenderStartDart = int Function(
  Pointer<_ScHandle>,
  int,
  int,
  int,
  Pointer<Pointer<Utf8>>,
);
typedef _ScRenderStartExcludingLayerNative = Int32 Function(
  Pointer<_ScHandle>,
  Int32,
  Int32,
  Int32,
  Int32,
  Pointer<Pointer<Utf8>>,
);
typedef _ScRenderStartExcludingLayerDart = int Function(
  Pointer<_ScHandle>,
  int,
  int,
  int,
  int,
  Pointer<Pointer<Utf8>>,
);
typedef _ScRenderStartOnlyLayerNative = Int32 Function(
  Pointer<_ScHandle>,
  Int32,
  Int32,
  Int32,
  Int32,
  Pointer<Pointer<Utf8>>,
);
typedef _ScRenderStartOnlyLayerDart = int Function(
  Pointer<_ScHandle>,
  int,
  int,
  int,
  int,
  Pointer<Pointer<Utf8>>,
);
typedef _ScRenderStatusNative = Int32 Function(Pointer<_ScHandle>, Int32);
typedef _ScRenderStatusDart = int Function(Pointer<_ScHandle>, int);
typedef _ScRenderFinishNative = Int32 Function(
  Pointer<_ScHandle>,
  Int32,
  Pointer<Pointer<Uint8>>,
  Pointer<Int32>,
  Pointer<Int32>,
  Pointer<Float>,
  Pointer<Float>,
  Pointer<Float>,
  Pointer<Int32>,
  Pointer<Pointer<Utf8>>,
);
typedef _ScRenderFinishDart = int Function(
  Pointer<_ScHandle>,
  int,
  Pointer<Pointer<Uint8>>,
  Pointer<Int32>,
  Pointer<Int32>,
  Pointer<Float>,
  Pointer<Float>,
  Pointer<Float>,
  Pointer<Int32>,
  Pointer<Pointer<Utf8>>,
);
typedef _ScRenderReleaseNative = Void Function(Pointer<_ScHandle>, Int32);
typedef _ScRenderReleaseDart = void Function(Pointer<_ScHandle>, int);
typedef _ScRenderSceneCacheClearNative = Void Function(Pointer<_ScHandle>);
typedef _ScRenderSceneCacheClearDart = void Function(Pointer<_ScHandle>);
typedef _ScPickNative = Int32 Function(
  Pointer<_ScHandle>,
  Int32,
  Int32,
  Float,
  Float,
);
typedef _ScPickDart = int Function(
  Pointer<_ScHandle>,
  int,
  int,
  double,
  double,
);
typedef _ScLayerDeleteNative = Int32 Function(Pointer<_ScHandle>, Int32, Int32);
typedef _ScLayerDeleteDart = int Function(Pointer<_ScHandle>, int, int);
typedef _ScLayerBoundsNative = Int32 Function(
  Pointer<_ScHandle>,
  Int32,
  Int32,
  Int32,
  Pointer<Float>,
);
typedef _ScLayerBoundsDart = int Function(
  Pointer<_ScHandle>,
  int,
  int,
  int,
  Pointer<Float>,
);
typedef _ScStageBoundsNative = Int32 Function(
  Pointer<_ScHandle>,
  Int32,
  Pointer<Float>,
);
typedef _ScStageBoundsDart = int Function(
  Pointer<_ScHandle>,
  int,
  Pointer<Float>,
);
typedef _ScFreeNative = Void Function(Pointer<Void>);
typedef _ScFreeDart = void Function(Pointer<Void>);
typedef _ScImportBitmapNative = Int32 Function(
  Pointer<_ScHandle>,
  Int32,
  Int32,
  Pointer<Uint8>,
  Int32,
  Int32,
  Pointer<Utf8>,
  Int32,
);
typedef _ScImportBitmapDart = int Function(
  Pointer<_ScHandle>,
  int,
  int,
  Pointer<Uint8>,
  int,
  int,
  Pointer<Utf8>,
  int,
);
typedef _ScCreateClipNative = Int32 Function(Pointer<_ScHandle>, Pointer<Utf8>);
typedef _ScCreateClipDart = int Function(Pointer<_ScHandle>, Pointer<Utf8>);
typedef _ScCreateVectorNative = Int32 Function(
  Pointer<_ScHandle>,
  Int32,
  Int32,
  Pointer<Float>,
  Int32,
  Pointer<Uint8>,
  Pointer<Utf8>,
  Int32,
);
typedef _ScCreateVectorDart = int Function(
  Pointer<_ScHandle>,
  int,
  int,
  Pointer<Float>,
  int,
  Pointer<Uint8>,
  Pointer<Utf8>,
  int,
);
typedef _ScUpdateVectorNative = Int32 Function(
  Pointer<_ScHandle>,
  Int32,
  Pointer<Float>,
  Int32,
  Pointer<Uint8>,
);
typedef _ScUpdateVectorDart = int Function(
  Pointer<_ScHandle>,
  int,
  Pointer<Float>,
  int,
  Pointer<Uint8>,
);

class ScSpriteInfo {
  final int index;
  final String name;
  final int width;
  final int height;

  const ScSpriteInfo({
    required this.index,
    required this.name,
    required this.width,
    required this.height,
  });
}

class ScMovieClipInfo {
  final int index;
  final int id;
  final String name;
  final int frameRate;
  final int frameCount;
  final int layerCount;

  const ScMovieClipInfo({
    required this.index,
    required this.id,
    required this.name,
    required this.frameRate,
    required this.frameCount,
    required this.layerCount,
  });
}

class ScLayerInfo {
  final int index;
  final int symbolId;
  final String name;

  const ScLayerInfo({
    required this.index,
    required this.symbolId,
    required this.name,
  });
}

class ScSymbolInfo {
  final int id;
  final String name;

  final int kind;

  final int modifierType;

  const ScSymbolInfo({
    required this.id,
    required this.name,
    required this.kind,
    this.modifierType = 0,
  });
}

class ScTextFieldInfo {
  final int id;
  final String text;
  final String fontName;
  final String typographyFile;
  final ui.Rect bounds;
  final int fontSize;
  final int fontColor;
  final int outlineColor;
  final int styleFlags;
  final int horizontalAlign;
  final int verticalAlign;
  final int outlineAngle;
  final double bendAngle;

  const ScTextFieldInfo({
    required this.id,
    required this.text,
    required this.fontName,
    required this.typographyFile,
    required this.bounds,
    required this.fontSize,
    required this.fontColor,
    required this.outlineColor,
    required this.styleFlags,
    required this.horizontalAlign,
    required this.verticalAlign,
    required this.outlineAngle,
    required this.bendAngle,
  });

  bool get isBold => (styleFlags & (1 << 2)) != 0;
  bool get isItalic => (styleFlags & (1 << 3)) != 0;
  bool get isMultiline => (styleFlags & (1 << 4)) != 0;
  bool get useDeviceFont => (styleFlags & (1 << 1)) != 0;
  bool get autoKern => (styleFlags & (1 << 6)) != 0;

  ScTextFieldInfo copyWith({
    String? text,
    String? fontName,
    String? typographyFile,
    ui.Rect? bounds,
    int? fontSize,
    int? fontColor,
    int? outlineColor,
    int? styleFlags,
    int? horizontalAlign,
    int? verticalAlign,
    int? outlineAngle,
    double? bendAngle,
  }) => ScTextFieldInfo(
    id: id,
    text: text ?? this.text,
    fontName: fontName ?? this.fontName,
    typographyFile: typographyFile ?? this.typographyFile,
    bounds: bounds ?? this.bounds,
    fontSize: fontSize ?? this.fontSize,
    fontColor: fontColor ?? this.fontColor,
    outlineColor: outlineColor ?? this.outlineColor,
    styleFlags: styleFlags ?? this.styleFlags,
    horizontalAlign: horizontalAlign ?? this.horizontalAlign,
    verticalAlign: verticalAlign ?? this.verticalAlign,
    outlineAngle: outlineAngle ?? this.outlineAngle,
    bendAngle: bendAngle ?? this.bendAngle,
  );
}

class ScRenderedTextField {
  final ScTextFieldInfo field;
  final ScTransform transform;

  final int rootLayerIndex;
  final double multiplyRed;
  final double multiplyGreen;
  final double multiplyBlue;
  final double alpha;
  final double addRed;
  final double addGreen;
  final double addBlue;
  final int maskIndex;

  const ScRenderedTextField({
    required this.field,
    required this.transform,
    this.rootLayerIndex = -1,
    required this.multiplyRed,
    required this.multiplyGreen,
    required this.multiplyBlue,
    required this.alpha,
    required this.addRed,
    required this.addGreen,
    required this.addBlue,
    this.maskIndex = -1,
  });
}

class ScTransform {
  final double a;
  final double b;
  final double c;
  final double d;
  final double x;
  final double y;

  const ScTransform({
    required this.a,
    required this.b,
    required this.c,
    required this.d,
    required this.x,
    required this.y,
  });

  factory ScTransform.identity() =>
      const ScTransform(a: 1, b: 0, c: 0, d: 1, x: 0, y: 0);

  double get scaleX => math.sqrt(a * a + b * b);
  double get scaleY {
    final sx = scaleX;
    if (sx.abs() < 0.000001) return math.sqrt(c * c + d * d);
    return (a * d - b * c) / sx;
  }

  double get rotation => math.atan2(b, a) * 180 / math.pi;

  double get shear {
    final radians = rotation * math.pi / 180;
    return math.cos(radians) * c + math.sin(radians) * d;
  }

  ScTransform withPosition({double? x, double? y}) =>
      ScTransform(a: a, b: b, c: c, d: d, x: x ?? this.x, y: y ?? this.y);

  ScTransform withScaleRotation({
    double? scaleX,
    double? scaleY,
    double? rotationDegrees,
  }) => withAffineParts(
    scaleX: scaleX,
    scaleY: scaleY,
    rotationDegrees: rotationDegrees,
  );

  ScTransform withShear(double value) => withAffineParts(shear: value);

  ScTransform withAffineParts({
    double? scaleX,
    double? scaleY,
    double? rotationDegrees,
    double? shear,
  }) {
    final sx = scaleX ?? this.scaleX;
    final sy = scaleY ?? this.scaleY;
    final shearValue = shear ?? this.shear;
    final radians = (rotationDegrees ?? rotation) * math.pi / 180;
    final cosA = math.cos(radians);
    final sinA = math.sin(radians);
    return ScTransform(
      a: cosA * sx,
      b: sinA * sx,
      c: cosA * shearValue - sinA * sy,
      d: sinA * shearValue + cosA * sy,
      x: x,
      y: y,
    );
  }
}

class ScRenderDiagnostics {
  final int textFields;
  final int unknownObjects;
  final int missingTextures;
  final int emptyShapes;
  final int invalidGeometry;
  final int unsupportedBlendModes;
  final int renderErrors;
  final int fullyTransparent;

  const ScRenderDiagnostics({
    this.textFields = 0,
    this.unknownObjects = 0,
    this.missingTextures = 0,
    this.emptyShapes = 0,
    this.invalidGeometry = 0,
    this.unsupportedBlendModes = 0,
    this.renderErrors = 0,
    this.fullyTransparent = 0,
  });

  int get total =>
      textFields +
      unknownObjects +
      missingTextures +
      emptyShapes +
      invalidGeometry +
      unsupportedBlendModes +
      renderErrors +
      fullyTransparent;

  bool get hasWarnings =>
      textFields +
          unknownObjects +
          missingTextures +
          emptyShapes +
          invalidGeometry +
          renderErrors >
      0;

  String describe({required AppLanguage language}) {
    final parts = <String>[];
    String localized(String key, [int? count]) => AppStrings.get(
      key,
      language,
      args: count == null ? const [] : [count.toString()],
    );
    if (textFields > 0)
      parts.add(localized('sc_diagnosticTextFields', textFields));
    if (unknownObjects > 0)
      parts.add(localized('sc_diagnosticUnknownObjects', unknownObjects));
    if (missingTextures > 0)
      parts.add(localized('sc_diagnosticMissingTextures', missingTextures));
    if (emptyShapes > 0)
      parts.add(localized('sc_diagnosticEmptyShapes', emptyShapes));
    if (invalidGeometry > 0)
      parts.add(localized('sc_diagnosticInvalidGeometry', invalidGeometry));
    if (unsupportedBlendModes > 0)
      parts.add(localized('sc_diagnosticUnsupportedBlendModes'));
    if (renderErrors > 0) parts.add(localized('sc_diagnosticRenderError'));
    if (fullyTransparent > 0)
      parts.add(localized('sc_diagnosticFullyTransparent'));
    return parts.join(' · ');
  }
}

class ScRenderedFrame {
  final ui.Image? image;
  final double pixelsPerSceneUnit;
  final double originX;
  final double originY;
  final ScRenderDiagnostics diagnostics;
  final List<ScRenderedTextField> textFields;
  final Map<int, ui.Path> maskPaths;

  const ScRenderedFrame({
    required this.image,
    required this.pixelsPerSceneUnit,
    required this.originX,
    required this.originY,
    required this.diagnostics,
    this.textFields = const <ScRenderedTextField>[],
    this.maskPaths = const <int, ui.Path>{},
  });

  bool get isEmpty => image == null && !diagnostics.hasWarnings;
}

enum ScSaveCompression { zstandard, lzma, lzham }

class ScSaveOptions {
  final ScSaveCompression compression;
  final int sc2Version;
  final bool sc2HalfPrecisionMatrices;
  final bool sc2ShortFrames;
  final bool sc2ExternalMatrixBanks;
  final bool sc1HighPrecisionMatrices;
  final bool sc1IncludeLowResTextures;

  const ScSaveOptions({
    this.compression = ScSaveCompression.zstandard,
    this.sc2Version = 5,
    this.sc2HalfPrecisionMatrices = false,
    this.sc2ShortFrames = false,
    this.sc2ExternalMatrixBanks = false,
    this.sc1HighPrecisionMatrices = false,
    this.sc1IncludeLowResTextures = false,
  });

  int get nativeFlags =>
      (sc2HalfPrecisionMatrices ? 1 : 0) |
      (sc2ShortFrames ? 2 : 0) |
      (sc2ExternalMatrixBanks ? 4 : 0) |
      (sc1HighPrecisionMatrices ? 8 : 0) |
      (sc1IncludeLowResTextures ? 16 : 0);

  ScSaveOptions copyWith({
    ScSaveCompression? compression,
    int? sc2Version,
    bool? sc2HalfPrecisionMatrices,
    bool? sc2ShortFrames,
    bool? sc2ExternalMatrixBanks,
    bool? sc1HighPrecisionMatrices,
    bool? sc1IncludeLowResTextures,
  }) => ScSaveOptions(
    compression: compression ?? this.compression,
    sc2Version: sc2Version ?? this.sc2Version,
    sc2HalfPrecisionMatrices:
        sc2HalfPrecisionMatrices ?? this.sc2HalfPrecisionMatrices,
    sc2ShortFrames: sc2ShortFrames ?? this.sc2ShortFrames,
    sc2ExternalMatrixBanks:
        sc2ExternalMatrixBanks ?? this.sc2ExternalMatrixBanks,
    sc1HighPrecisionMatrices:
        sc1HighPrecisionMatrices ?? this.sc1HighPrecisionMatrices,
    sc1IncludeLowResTextures:
        sc1IncludeLowResTextures ?? this.sc1IncludeLowResTextures,
  );
}

class ScFlashDocument {
  ScFlashDocument._(
    this._lib,
    this._handle,
    this.sprites,
    this.movieClips,
    this.symbols,
    this.sourcePath,
  );

  final DynamicLibrary _lib;
  Pointer<_ScHandle> _handle;
  final List<ScSpriteInfo> sprites;
  final List<ScMovieClipInfo> movieClips;
  final List<ScSymbolInfo> symbols;
  final String sourcePath;

  bool get isSc2 => _call(
    (handle) =>
        _lib.lookupFunction<_ScDocumentInfoNative, _ScDocumentInfoDart>(
          'sc_document_format',
        )(handle) ==
        2,
  );

  int get sc2SaveVersion => _call(
    (handle) => _lib.lookupFunction<_ScDocumentInfoNative, _ScDocumentInfoDart>(
      'sc_document_sc2_version',
    )(handle),
  );

  bool get hasLowResTextures => _call(
    (handle) =>
        _lib.lookupFunction<_ScDocumentInfoNative, _ScDocumentInfoDart>(
          'sc_document_has_lowres_textures',
        )(handle) !=
        0,
  );

  ScSaveOptions get defaultSaveOptions => _call((handle) {
    final flags = _lib
        .lookupFunction<_ScDocumentSaveFlagsNative, _ScDocumentSaveFlagsDart>(
          'sc_document_save_flags',
        )(handle);
    final compression = _lib
        .lookupFunction<_ScDocumentInfoNative, _ScDocumentInfoDart>(
          'sc_document_save_compression',
        )(handle)
        .clamp(0, 2)
        .toInt();
    return ScSaveOptions(
      compression: ScSaveCompression.values[compression],
      sc2Version: _lib
          .lookupFunction<_ScDocumentInfoNative, _ScDocumentInfoDart>(
            'sc_document_sc2_version',
          )(handle)
          .clamp(5, 6)
          .toInt(),
      sc2HalfPrecisionMatrices: (flags & 1) != 0,
      sc2ShortFrames: (flags & 2) != 0,
      sc2ExternalMatrixBanks: (flags & 4) != 0,
      sc1HighPrecisionMatrices: (flags & 8) != 0,
      sc1IncludeLowResTextures: (flags & 16) != 0,
    );
  });
  final Map<int, ScVectorShapeData> vectorShapes = <int, ScVectorShapeData>{};
  bool _closeRequested = false;
  bool _nativeMutationInProgress = false;
  Completer<void>? _nativeMutationSignal;
  int _activeRenderTasks = 0;
  Map<int, ScSymbolInfo>? _symbolLookupCache;
  final Map<int, ScTextFieldInfo> _textFieldInfoCache =
      <int, ScTextFieldInfo>{};
  Map<int, int>? _movieClipLookupCache;
  Map<int, List<ScSymbolInfo>>? _symbolsByKindCache;
  final List<ScSymbolInfo> _stageSymbolsCache = <ScSymbolInfo>[];
  Set<String>? _symbolNameCache;
  Map<String, int>? _spriteIndexByNameCache;
  final Map<int, List<ScLayerInfo>> _layersCache = <int, List<ScLayerInfo>>{};
  final Map<int, Map<int, String>> _frameLabelCache = <int, Map<int, String>>{};

  final Map<int, Map<int, bool>> _layerVisibilityCache =
      <int, Map<int, bool>>{};

  int _visibilityCacheKey(int frameIndex, int layerIndex) =>
      (frameIndex << 16) | (layerIndex & 0xFFFF);

  List<ScSymbolInfo> get librarySymbols => symbols;

  List<ScMovieClipInfo> get libraryMovieClips => movieClips;

  void _invalidateFrameCaches(int clipIndex) {
    _frameLabelCache.remove(clipIndex);
    _layerVisibilityCache.remove(clipIndex);
  }

  bool get isClosed => _handle == nullptr || _closeRequested;

  Future<void> _buildLookupCaches({int chunkSize = 1024}) async {
    final symbolsById = <int, ScSymbolInfo>{};
    final movieClipsById = <int, int>{};
    final symbolsByKind = <int, List<ScSymbolInfo>>{};
    final symbolNames = <String>{};
    _stageSymbolsCache.clear();
    for (var start = 0; start < symbols.length; start += chunkSize) {
      final end = math.min(start + chunkSize, symbols.length);
      for (var i = start; i < end; i++) {
        final symbol = symbols[i];
        symbolsById[symbol.id] = symbol;
        symbolNames.add(symbol.name);
        (symbolsByKind[symbol.kind] ??= <ScSymbolInfo>[]).add(symbol);
        _stageSymbolsCache.add(symbol);
      }
      if (end < symbols.length) await Future<void>.delayed(Duration.zero);
    }
    for (var start = 0; start < movieClips.length; start += chunkSize) {
      final end = math.min(start + chunkSize, movieClips.length);
      for (var i = start; i < end; i++) {
        movieClipsById[movieClips[i].id] = i;
      }
      if (end < movieClips.length) await Future<void>.delayed(Duration.zero);
    }
    final spriteByName = <String, int>{};
    for (var start = 0; start < sprites.length; start += chunkSize) {
      final end = math.min(start + chunkSize, sprites.length);
      for (var i = start; i < end; i++) {
        spriteByName[sprites[i].name] = i;
      }
      if (end < sprites.length) await Future<void>.delayed(Duration.zero);
    }
    _symbolLookupCache = symbolsById;
    _movieClipLookupCache = movieClipsById;
    _symbolsByKindCache = symbolsByKind;
    _symbolNameCache = symbolNames;
    _spriteIndexByNameCache = spriteByName;
  }

  void _registerSymbol(ScSymbolInfo symbol) {
    _symbolLookupCache?[symbol.id] = symbol;
    _symbolNameCache?.add(symbol.name);
    _symbolsByKindCache = null;
    _stageSymbolsCache.add(symbol);
  }

  void _registerMovieClip(ScMovieClipInfo clip) {
    _movieClipLookupCache?[clip.id] = clip.index;
  }

  int _nativeLayerCount(Pointer<_ScHandle> handle, int clipIndex) => _lib
      .lookupFunction<_ScIndexNative, _ScIndexDart>('sc_movieclip_layer_count')(
        handle,
        clipIndex,
      )
      .clamp(0, 100000)
      .toInt();

  void _registerSprite(ScSpriteInfo sprite) {
    _spriteIndexByNameCache?[sprite.name] = sprite.index;
  }

  ScSymbolInfo? symbolById(int id) {
    final cache = _symbolLookupCache ??= {
      for (final symbol in symbols) symbol.id: symbol,
    };
    return cache[id];
  }

  int? movieClipIndexById(int id) {
    final cache = _movieClipLookupCache ??= {
      for (var i = 0; i < movieClips.length; i++) movieClips[i].id: i,
    };
    return cache[id];
  }

  List<ScSymbolInfo> symbolsOfKind(int kind) {
    final cache = _symbolsByKindCache ??= () {
      final byKind = <int, List<ScSymbolInfo>>{};
      for (final symbol in symbols) {
        (byKind[symbol.kind] ??= <ScSymbolInfo>[]).add(symbol);
      }
      return {
        for (final entry in byKind.entries)
          entry.key: List<ScSymbolInfo>.unmodifiable(entry.value),
      };
    }();
    return cache[kind] ?? const <ScSymbolInfo>[];
  }

  List<ScSymbolInfo> get stageSymbols => _stageSymbolsCache;

  static DynamicLibrary _openLib() {
    if (!Platform.isAndroid) {
      throw UnsupportedError('SC Editor is available on Android only');
    }
    return DynamicLibrary.open('libscflash.so');
  }

  static Future<ScFlashDocument> open(String path) async {
    final lib = _openLib();
    final startOpen = lib.lookupFunction<_ScOpenStartNative, _ScOpenStartDart>(
      'sc_open_start',
    );
    final openStatus = lib
        .lookupFunction<_ScOpenStatusNative, _ScOpenStatusDart>(
          'sc_open_status',
        );
    final finishOpen = lib
        .lookupFunction<_ScOpenFinishNative, _ScOpenFinishDart>(
          'sc_open_finish',
        );
    final errorPtr = calloc<Pointer<Utf8>>();
    final pathPtr = path.toNativeUtf8();
    Pointer<_ScHandle> handle = nullptr;
    try {
      final taskId = startOpen(pathPtr, errorPtr);
      if (taskId <= 0) {
        final message = errorPtr.value == nullptr
            ? 'Failed to load .sc'
            : errorPtr.value.toDartString();
        throw StateError(message);
      }

      var status = 0;
      do {
        await Future<void>.delayed(const Duration(milliseconds: 24));
        status = openStatus(taskId);
      } while (status == 0);

      handle = finishOpen(taskId, errorPtr);
      if (handle == nullptr) {
        final message = errorPtr.value == nullptr
            ? 'Failed to load .sc'
            : errorPtr.value.toDartString();
        throw StateError(message);
      }

      final sprites = await _readSprites(lib, handle);
      final movieClips = await _readMovieClips(lib, handle);
      final symbols = await _readSymbols(lib, handle);
      final document = ScFlashDocument._(
        lib,
        handle,
        sprites,
        movieClips,
        symbols,
        path,
      );
      await document._buildLookupCaches();
      return document;
    } catch (_) {
      if (handle != nullptr) {
        lib.lookupFunction<_ScCloseNative, _ScCloseDart>('sc_close')(handle);
      }
      rethrow;
    } finally {
      malloc.free(pathPtr);
      calloc.free(errorPtr);
    }
  }

  static Future<List<ScSpriteInfo>> _readSprites(
    DynamicLibrary lib,
    Pointer<_ScHandle> handle, {
    int chunkSize = 256,
  }) async {
    final count = lib.lookupFunction<_ScCountNative, _ScCountDart>(
      'sc_sprite_count',
    )(handle);
    final name = lib.lookupFunction<_ScNameNative, _ScNameDart>(
      'sc_sprite_name',
    );
    final width = lib.lookupFunction<_ScIndexNative, _ScIndexDart>(
      'sc_sprite_width',
    );
    final height = lib.lookupFunction<_ScIndexNative, _ScIndexDart>(
      'sc_sprite_height',
    );
    final result = <ScSpriteInfo>[];
    for (var start = 0; start < count; start += chunkSize) {
      final end = math.min(start + chunkSize, count);
      for (var i = start; i < end; i++) {
        result.add(
          ScSpriteInfo(
            index: i,
            name: name(handle, i).toDartString(),
            width: width(handle, i),
            height: height(handle, i),
          ),
        );
      }
      if (end < count) await Future<void>.delayed(Duration.zero);
    }
    return result;
  }

  static Future<List<ScMovieClipInfo>> _readMovieClips(
    DynamicLibrary lib,
    Pointer<_ScHandle> handle, {
    int chunkSize = 2048,
  }) async {
    final count = lib
        .lookupFunction<_ScCountNative, _ScCountDart>('sc_movieclip_count')(
          handle,
        )
        .clamp(0, 500000)
        .toInt();
    if (count == 0) return <ScMovieClipInfo>[];
    const nameStride = 256;
    final ids = malloc.allocate<Int32>(count * sizeOf<Int32>());
    final fps = malloc.allocate<Int32>(count * sizeOf<Int32>());
    final frames = malloc.allocate<Int32>(count * sizeOf<Int32>());
    final layers = malloc.allocate<Int32>(count * sizeOf<Int32>());
    final names = malloc.allocate<Uint8>(count * nameStride);
    try {
      final copied = lib
          .lookupFunction<_ScMovieClipsCopyNative, _ScMovieClipsCopyDart>(
            'sc_movieclips_copy',
          )(handle, count, ids, fps, frames, layers, names, nameStride);
      if (copied != count) throw StateError('Could not read MovieClip library');
      final result = <ScMovieClipInfo>[];
      final safeChunk = chunkSize.clamp(128, 8192).toInt();
      for (var start = 0; start < count; start += safeChunk) {
        final end = math.min(start + safeChunk, count);
        for (var index = start; index < end; index++) {
          final namePointer = Pointer<Utf8>.fromAddress(
            (names + index * nameStride).address,
          );
          result.add(
            ScMovieClipInfo(
              index: index,
              id: ids[index],
              name: namePointer.toDartString(),
              frameRate: fps[index],
              frameCount: frames[index],
              layerCount: layers[index],
            ),
          );
        }
        if (end < count) await Future<void>.delayed(Duration.zero);
      }
      return result;
    } finally {
      malloc.free(names);
      malloc.free(layers);
      malloc.free(frames);
      malloc.free(fps);
      malloc.free(ids);
    }
  }

  static Future<List<ScSymbolInfo>> _readSymbols(
    DynamicLibrary lib,
    Pointer<_ScHandle> handle, {
    int chunkSize = 4096,
  }) async {
    final count = lib
        .lookupFunction<_ScCountNative, _ScCountDart>('sc_symbol_count')(handle)
        .clamp(0, 500000)
        .toInt();
    if (count == 0) return <ScSymbolInfo>[];
    const nameStride = 256;
    final ids = malloc.allocate<Int32>(count * sizeOf<Int32>());
    final kinds = malloc.allocate<Int32>(count * sizeOf<Int32>());
    final modifierTypes = malloc.allocate<Int32>(count * sizeOf<Int32>());
    final names = malloc.allocate<Uint8>(count * nameStride);
    try {
      final copied = lib
          .lookupFunction<_ScSymbolsCopyNative, _ScSymbolsCopyDart>(
            'sc_symbols_copy',
          )(handle, count, ids, kinds, modifierTypes, names, nameStride);
      if (copied != count) throw StateError('Could not read symbol library');
      final result = <ScSymbolInfo>[];
      final safeChunk = chunkSize.clamp(128, 8192).toInt();
      for (var start = 0; start < count; start += safeChunk) {
        final end = math.min(start + safeChunk, count);
        for (var index = start; index < end; index++) {
          final namePointer = Pointer<Utf8>.fromAddress(
            (names + index * nameStride).address,
          );
          result.add(
            ScSymbolInfo(
              id: ids[index],
              name: namePointer.toDartString(),
              kind: kinds[index],
              modifierType: modifierTypes[index],
            ),
          );
        }
        if (end < count) await Future<void>.delayed(Duration.zero);
      }
      return result;
    } finally {
      malloc.free(names);
      malloc.free(modifierTypes);
      malloc.free(kinds);
      malloc.free(ids);
    }
  }

  T _call<T>(T Function(Pointer<_ScHandle>) callback) {
    if (_handle == nullptr || _closeRequested)
      throw StateError('The .sc document is closed');
    if (_nativeMutationInProgress) {
      throw StateError(
        'The .sc document is busy with a background operation. Please wait.',
      );
    }
    return callback(_handle);
  }

  void _beginNativeMutation() {
    if (_nativeMutationInProgress || _activeRenderTasks > 0) {
      throw StateError('The .sc document is busy. Please wait.');
    }
    _nativeMutationInProgress = true;
    _nativeMutationSignal = Completer<void>();
  }

  void _finishNativeMutation() {
    _nativeMutationInProgress = false;
    final signal = _nativeMutationSignal;
    _nativeMutationSignal = null;
    if (signal != null && !signal.isCompleted) signal.complete();
    if (_closeRequested && _activeRenderTasks == 0) _closeHandleNow();
  }

  Future<void>? _nativeMutationWaitFuture() =>
      _nativeMutationInProgress ? _nativeMutationSignal?.future : null;

  int layerCountFor(int clipIndex) {
    final cached = _layersCache[clipIndex];
    if (cached != null) return cached.length;
    return _call(
      (handle) => _lib
          .lookupFunction<_ScIndexNative, _ScIndexDart>(
            'sc_movieclip_layer_count',
          )(handle, clipIndex)
          .clamp(0, 100000)
          .toInt(),
    );
  }

  List<ScLayerInfo> layersFor(int clipIndex) {
    if (_nativeMutationInProgress) {
      throw StateError('The .sc document is busy. Please wait.');
    }
    final cached = _layersCache[clipIndex];
    if (cached != null) return cached;
    final handle = _handle;
    if (handle == nullptr || _closeRequested)
      throw StateError('The .sc document is closed');
    final count = _lib
        .lookupFunction<_ScIndexNative, _ScIndexDart>(
          'sc_movieclip_layer_count',
        )(handle, clipIndex)
        .clamp(0, 100000)
        .toInt();
    if (count == 0) return _layersCache[clipIndex] = const <ScLayerInfo>[];
    const nameStride = 256;
    final ids = malloc.allocate<Int32>(count * sizeOf<Int32>());
    final names = malloc.allocate<Uint8>(count * nameStride);
    try {
      final copied = _lib
          .lookupFunction<
            _ScMovieClipLayersCopyNative,
            _ScMovieClipLayersCopyDart
          >(
            'sc_movieclip_layers_copy',
          )(handle, clipIndex, count, ids, names, nameStride);
      if (copied != count) throw StateError('Could not read MovieClip layers');
      final result = List<ScLayerInfo>.generate(count, (index) {
        final namePointer = Pointer<Utf8>.fromAddress(
          (names + index * nameStride).address,
        );
        return ScLayerInfo(
          index: index,
          symbolId: ids[index],
          name: namePointer.toDartString(),
        );
      }, growable: false);
      final immutableResult = List<ScLayerInfo>.unmodifiable(result);
      _layersCache[clipIndex] = immutableResult;
      _updateMovieClipLayerCount(clipIndex, count);
      return immutableResult;
    } finally {
      malloc.free(names);
      malloc.free(ids);
    }
  }

  void _updateMovieClipLayerCount(int clipIndex, int layerCount) {
    if (clipIndex < 0 || clipIndex >= movieClips.length) return;
    final old = movieClips[clipIndex];
    if (old.layerCount == layerCount) return;
    movieClips[clipIndex] = ScMovieClipInfo(
      index: old.index,
      id: old.id,
      name: old.name,
      frameRate: old.frameRate,
      frameCount: old.frameCount,
      layerCount: layerCount,
    );
  }

  Future<List<ScLayerInfo>> layersForAsync(
    int clipIndex, {
    int chunkSize = 512,
    bool Function()? shouldCancel,
  }) async {
    while (true) {
      final wait = _nativeMutationWaitFuture();
      if (wait == null) break;
      await wait;
    }
    final cached = _layersCache[clipIndex];
    if (cached != null) return cached;
    final handle = _handle;
    if (handle == nullptr || _closeRequested)
      throw StateError('The .sc document is closed');
    final count = _lib
        .lookupFunction<_ScIndexNative, _ScIndexDart>(
          'sc_movieclip_layer_count',
        )(handle, clipIndex)
        .clamp(0, 100000)
        .toInt();
    if (count == 0) return _layersCache[clipIndex] = const <ScLayerInfo>[];

    const nameStride = 256;
    final safeChunk = chunkSize.clamp(128, 2048).toInt();
    final ids = malloc.allocate<Int32>(safeChunk * sizeOf<Int32>());
    final names = malloc.allocate<Uint8>(safeChunk * nameStride);
    final result = <ScLayerInfo>[];
    final copyRange = _lib
        .lookupFunction<
          _ScMovieClipLayersCopyRangeNative,
          _ScMovieClipLayersCopyRangeDart
        >('sc_movieclip_layers_copy_range');
    try {
      for (var start = 0; start < count; start += safeChunk) {
        while (true) {
          final wait = _nativeMutationWaitFuture();
          if (wait == null) break;
          await wait;
        }
        if (_handle == nullptr || _closeRequested)
          throw StateError('The .sc document is closed');
        if (shouldCancel?.call() ?? false) return const <ScLayerInfo>[];
        final expected = math.min(safeChunk, count - start);
        final copied = copyRange(
          handle,
          clipIndex,
          start,
          expected,
          ids,
          names,
          nameStride,
        );
        if (copied != expected)
          throw StateError('Could not read MovieClip layer page');
        for (var localIndex = 0; localIndex < copied; localIndex++) {
          final namePointer = Pointer<Utf8>.fromAddress(
            (names + localIndex * nameStride).address,
          );
          result.add(
            ScLayerInfo(
              index: start + localIndex,
              symbolId: ids[localIndex],
              name: namePointer.toDartString(),
            ),
          );
        }
        if (start + copied < count) {
          await Future<void>.delayed(const Duration(milliseconds: 1));
          if (shouldCancel?.call() ?? false) return const <ScLayerInfo>[];
        }
      }
      final immutableResult = List<ScLayerInfo>.unmodifiable(result);
      _layersCache[clipIndex] = immutableResult;
      _updateMovieClipLayerCount(clipIndex, count);
      return immutableResult;
    } finally {
      malloc.free(names);
      malloc.free(ids);
    }
  }

  int currentFrameCount(int clipIndex) {
    final value = _call(
      (handle) => _lib.lookupFunction<_ScIndexNative, _ScIndexDart>(
        'sc_movieclip_frame_count',
      )(handle, clipIndex),
    );
    if (clipIndex >= 0 && clipIndex < movieClips.length) {
      final old = movieClips[clipIndex];
      if (old.frameCount != value) {
        movieClips[clipIndex] = ScMovieClipInfo(
          index: old.index,
          id: old.id,
          name: old.name,
          frameRate: old.frameRate,
          frameCount: value,
          layerCount: old.layerCount,
        );
      }
    }
    return value;
  }

  int currentFrameRate(int clipIndex) {
    final value = _call(
      (handle) => _lib.lookupFunction<_ScIndexNative, _ScIndexDart>(
        'sc_movieclip_fps',
      )(handle, clipIndex),
    );
    if (clipIndex >= 0 && clipIndex < movieClips.length) {
      final old = movieClips[clipIndex];
      if (old.frameRate != value) {
        movieClips[clipIndex] = ScMovieClipInfo(
          index: old.index,
          id: old.id,
          name: old.name,
          frameRate: value,
          frameCount: old.frameCount,
          layerCount: old.layerCount,
        );
      }
    }
    return value;
  }

  bool isLayerVisible(int clipIndex, int frameIndex, int layerIndex) {
    final key = _visibilityCacheKey(frameIndex, layerIndex);
    final clipCache = _layerVisibilityCache[clipIndex];
    if (clipCache != null && clipCache.containsKey(key)) return clipCache[key]!;
    final visible = _call(
      (handle) =>
          _lib.lookupFunction<_ScLayerVisibleNative, _ScLayerVisibleDart>(
            'sc_layer_visible',
          )(handle, clipIndex, frameIndex, layerIndex) !=
          0,
    );
    (_layerVisibilityCache[clipIndex] ??= <int, bool>{})[key] = visible;
    return visible;
  }

  Future<ui.Image> decodeSprite(int index) async {
    return _decode(
      (handle, width, height) =>
          _lib.lookupFunction<_ScRgbaNative, _ScRgbaDart>('sc_sprite_rgba')(
            handle,
            index,
            width,
            height,
          ),
    );
  }

  void clearRenderSceneCache() {
    final handle = _handle;
    if (handle == nullptr || _closeRequested || _nativeMutationInProgress)
      return;
    _lib.lookupFunction<
      _ScRenderSceneCacheClearNative,
      _ScRenderSceneCacheClearDart
    >('sc_render_scene_cache_clear')(handle);
  }

  ScTextFieldInfo? _textFieldInfo(Pointer<_ScHandle> handle, int symbolId) {
    final cached = _textFieldInfoCache[symbolId];
    if (cached != null) return cached;
    final bounds = calloc<Float>(4);
    final attributes = calloc<Int32>(5);
    final colors = calloc<Uint32>(2);
    final bend = calloc<Float>();
    final buffer = calloc<Int8>(4096);
    try {
      final getInfo = _lib
          .lookupFunction<_ScTextFieldGetInfoNative, _ScTextFieldGetInfoDart>(
            'sc_text_field_get_info',
          );
      if (getInfo(handle, symbolId, bounds, attributes, colors, bend) == 0)
        return null;
      final getString = _lib
          .lookupFunction<
            _ScTextFieldGetStringNative,
            _ScTextFieldGetStringDart
          >('sc_text_field_get_string');
      String readString(int which) {
        buffer[0] = 0;
        final length = getString(handle, symbolId, which, buffer, 4096);
        if (length < 0) return '';
        return buffer.cast<Utf8>().toDartString();
      }

      final field = ScTextFieldInfo(
        id: symbolId,
        text: readString(0),
        fontName: readString(1),
        typographyFile: readString(2),
        bounds: ui.Rect.fromLTRB(bounds[0], bounds[1], bounds[2], bounds[3]),
        fontSize: attributes[0],
        styleFlags: attributes[1],
        horizontalAlign: attributes[2],
        verticalAlign: attributes[3],
        outlineAngle: attributes[4],
        fontColor: colors[0],
        outlineColor: colors[1],
        bendAngle: bend.value,
      );
      _textFieldInfoCache[symbolId] = field;
      return field;
    } finally {
      calloc.free(buffer);
      calloc.free(bend);
      calloc.free(colors);
      calloc.free(attributes);
      calloc.free(bounds);
    }
  }

  ScTextFieldInfo? textFieldInfo(int symbolId) =>
      _call((handle) => _textFieldInfo(handle, symbolId));

  void setTextFieldString(int symbolId, int which, String value) =>
      _call((handle) {
        if (which < 0 || which > 2) throw ArgumentError.value(which, 'which');
        final text = value.toNativeUtf8();
        try {
          final ok = _lib
              .lookupFunction<
                _ScTextFieldSetStringNative,
                _ScTextFieldSetStringDart
              >('sc_text_field_set_string')(handle, symbolId, which, text);
          if (ok == 0) throw StateError('Could not update TextField string');
          _textFieldInfoCache.remove(symbolId);
          clearRenderSceneCache();
        } finally {
          malloc.free(text);
        }
      });

  void setTextFieldInfo(ScTextFieldInfo value) => _call((handle) {
    final bounds = calloc<Float>(4);
    final attributes = calloc<Int32>(5);
    final colors = calloc<Uint32>(2);
    try {
      bounds[0] = value.bounds.left;
      bounds[1] = value.bounds.top;
      bounds[2] = value.bounds.right;
      bounds[3] = value.bounds.bottom;
      attributes[0] = value.fontSize;
      attributes[1] = value.styleFlags;
      attributes[2] = value.horizontalAlign;
      attributes[3] = value.verticalAlign;
      attributes[4] = value.outlineAngle;
      colors[0] = value.fontColor;
      colors[1] = value.outlineColor;
      final ok = _lib
          .lookupFunction<_ScTextFieldSetInfoNative, _ScTextFieldSetInfoDart>(
            'sc_text_field_set_info',
          )(handle, value.id, bounds, attributes, colors, value.bendAngle);
      if (ok == 0) throw StateError('Could not update TextField properties');
      _textFieldInfoCache.remove(value.id);
      clearRenderSceneCache();
    } finally {
      calloc.free(colors);
      calloc.free(attributes);
      calloc.free(bounds);
    }
  });

  int createTextField(int clipIndex, int frameIndex, String name) =>
      _call((handle) {
        final uniqueName = _uniqueSymbolName(name);
        final label = uniqueName.toNativeUtf8();
        try {
          final id = _lib
              .lookupFunction<_ScCreateTextFieldNative, _ScCreateTextFieldDart>(
                'sc_create_text_field',
              )(handle, clipIndex, frameIndex, label);
          if (id < 0) throw StateError('Could not create TextField');
          _layersCache.remove(clipIndex);
          _invalidateFrameCaches(clipIndex);
          final symbol = ScSymbolInfo(id: id, name: uniqueName, kind: 2);
          symbols.add(symbol);
          _registerSymbol(symbol);
          clearRenderSceneCache();
          return id;
        } finally {
          malloc.free(label);
        }
      });

  int createMovieClipModifier(
    int clipIndex,
    int frameIndex,
    int modifierType,
    String name,
  ) => _call((handle) {
    if (![38, 39, 40].contains(modifierType))
      throw ArgumentError.value(modifierType, 'modifierType');
    final uniqueName = _uniqueSymbolName(name);
    final label = uniqueName.toNativeUtf8();
    try {
      final id = _lib
          .lookupFunction<_ScCreateModifierNative, _ScCreateModifierDart>(
            'sc_create_movieclip_modifier',
          )(handle, clipIndex, frameIndex, modifierType, label);
      if (id < 0) throw StateError('Could not create MovieClip modifier');
      _layersCache.remove(clipIndex);
      _invalidateFrameCaches(clipIndex);
      final symbol = ScSymbolInfo(
        id: id,
        name: uniqueName,
        kind: 3,
        modifierType: modifierType,
      );
      symbols.add(symbol);
      _registerSymbol(symbol);
      clearRenderSceneCache();
      return id;
    } finally {
      malloc.free(label);
    }
  });

  void setMovieClipModifierType(int symbolId, int modifierType) =>
      _call((handle) {
        if (![38, 39, 40].contains(modifierType))
          throw ArgumentError.value(modifierType, 'modifierType');
        final ok = _lib
            .lookupFunction<_ScModifierSetTypeNative, _ScModifierSetTypeDart>(
              'sc_movieclip_modifier_set_type',
            )(handle, symbolId, modifierType);
        if (ok == 0) throw StateError('Could not update MovieClip modifier');
        final index = symbols.indexWhere((item) => item.id == symbolId);
        if (index >= 0) {
          final old = symbols[index];
          final updated = ScSymbolInfo(
            id: old.id,
            name: old.name,
            kind: old.kind,
            modifierType: modifierType,
          );
          symbols[index] = updated;
          _symbolLookupCache?[symbolId] = updated;
          _symbolsByKindCache = null;
          final stageIndex = _stageSymbolsCache.indexWhere(
            (item) => item.id == symbolId,
          );
          if (stageIndex >= 0) _stageSymbolsCache[stageIndex] = updated;
        }
        clearRenderSceneCache();
      });

  String _uniqueSymbolName(String requested) {
    final base = requested.trim().isEmpty ? 'TextField' : requested.trim();
    var candidate = base;
    var suffix = 2;
    final names = _symbolNameCache;
    while (names?.contains(candidate) ??
        symbols.any((symbol) => symbol.name == candidate)) {
      candidate = '${base}_$suffix';
      suffix++;
    }
    return candidate;
  }

  List<ScRenderedTextField> _renderTextFields(
    Pointer<_ScHandle> handle,
    int clipIndex,
    int frameIndex,
  ) {
    final count = _lib
        .lookupFunction<
          _ScRenderTextFieldCountNative,
          _ScRenderTextFieldCountDart
        >('sc_render_text_field_count')(handle, clipIndex, frameIndex);
    if (count < 0) throw StateError('Could not collect TextField instances');
    if (count == 0) return const <ScRenderedTextField>[];
    if (count > 100000)
      throw StateError('Too many TextField instances in one frame');
    final ids = malloc.allocate<Int32>(count * sizeOf<Int32>());
    final matrices = malloc.allocate<Float>(count * 15 * sizeOf<Float>());
    try {
      final copied = _lib
          .lookupFunction<
            _ScRenderTextFieldsCopyNative,
            _ScRenderTextFieldsCopyDart
          >(
            'sc_render_text_fields_copy',
          )(handle, clipIndex, frameIndex, count, ids, matrices);
      if (copied != count)
        throw StateError('Could not read TextField instances');
      final result = <ScRenderedTextField>[];
      for (var i = 0; i < count; i++) {
        final field = _textFieldInfo(handle, ids[i]);
        if (field == null || field.text.isEmpty || field.bounds.isEmpty)
          continue;
        final offset = i * 15;
        result.add(
          ScRenderedTextField(
            field: field,
            rootLayerIndex: matrices[offset + 14].round(),
            transform: ScTransform(
              a: matrices[offset],
              b: matrices[offset + 1],
              c: matrices[offset + 2],
              d: matrices[offset + 3],
              x: matrices[offset + 4],
              y: matrices[offset + 5],
            ),
            multiplyRed: matrices[offset + 6],
            multiplyGreen: matrices[offset + 7],
            multiplyBlue: matrices[offset + 8],
            alpha: matrices[offset + 9],
            addRed: matrices[offset + 10],
            addGreen: matrices[offset + 11],
            addBlue: matrices[offset + 12],
            maskIndex: matrices[offset + 13].round(),
          ),
        );
      }
      return result;
    } finally {
      malloc.free(matrices);
      malloc.free(ids);
    }
  }

  Map<int, ui.Path> _renderMaskPaths(
    Pointer<_ScHandle> handle,
    int clipIndex,
    int frameIndex,
  ) {
    final maskCount = _lib
        .lookupFunction<_ScRenderMaskCountNative, _ScRenderMaskCountDart>(
          'sc_render_mask_count',
        )(handle, clipIndex, frameIndex);
    if (maskCount < 0) throw StateError('Could not collect mask records');
    if (maskCount > 100000) throw StateError('Too many masks in one frame');
    final paths = <int, ui.Path>{
      for (var index = 0; index < maskCount; index++) index: ui.Path(),
    };
    final count = _lib
        .lookupFunction<
          _ScRenderMaskTriangleCountNative,
          _ScRenderMaskTriangleCountDart
        >('sc_render_mask_triangle_count')(handle, clipIndex, frameIndex);
    if (count < 0) throw StateError('Could not collect mask geometry');
    if (count == 0) return paths;
    if (count > 500000) throw StateError('Too much mask geometry in one frame');
    final triangles = malloc.allocate<Float>(count * 7 * sizeOf<Float>());
    try {
      final copied = _lib
          .lookupFunction<
            _ScRenderMaskTrianglesCopyNative,
            _ScRenderMaskTrianglesCopyDart
          >(
            'sc_render_mask_triangles_copy',
          )(handle, clipIndex, frameIndex, count, triangles);
      if (copied != count) throw StateError('Could not read mask geometry');
      for (var i = 0; i < count; i++) {
        final offset = i * 7;
        final maskIndex = triangles[offset].round();
        final path = paths.putIfAbsent(maskIndex, () => ui.Path());
        path
          ..moveTo(triangles[offset + 1], triangles[offset + 2])
          ..lineTo(triangles[offset + 3], triangles[offset + 4])
          ..lineTo(triangles[offset + 5], triangles[offset + 6])
          ..close();
      }
      return paths;
    } finally {
      malloc.free(triangles);
    }
  }

  Future<ScRenderedFrame> readFrameMetadata(
    int clipIndex,
    int frameIndex, {
    required double pixelsPerSceneUnit,
    required double originX,
    required double originY,
    required ScRenderDiagnostics diagnostics,
  }) async {
    while (true) {
      final wait = _nativeMutationWaitFuture();
      if (wait == null) break;
      await wait;
    }
    final handle = _handle;
    if (handle == nullptr || _closeRequested) {
      throw StateError('The .sc document is closed');
    }
    return ScRenderedFrame(
      image: null,
      pixelsPerSceneUnit: pixelsPerSceneUnit,
      originX: originX,
      originY: originY,
      diagnostics: diagnostics,
      textFields: _renderTextFields(handle, clipIndex, frameIndex),
      maskPaths: _renderMaskPaths(handle, clipIndex, frameIndex),
    );
  }

  Future<void> setStageViewportAspect(double aspect) async {
    if (!aspect.isFinite || aspect < 0.01 || aspect > 100) return;
    while (true) {
      if (_handle == nullptr || _closeRequested) {
        throw StateError('The .sc document is closed');
      }
      if (!_nativeMutationInProgress && _activeRenderTasks == 0) break;
      final wait = _nativeMutationWaitFuture();
      if (wait != null) {
        await wait;
      } else {
        await Future<void>.delayed(const Duration(milliseconds: 12));
      }
    }
    _beginNativeMutation();
    try {
      final setAspect = _lib
          .lookupFunction<
            _ScStageViewportAspectNative,
            _ScStageViewportAspectDart
          >('sc_stage_set_viewport_aspect');
      if (setAspect(_handle, aspect) != 1) {
        throw StateError('Could not update the stage viewport bounds');
      }
    } finally {
      _finishNativeMutation();
    }
  }

  Future<ScRenderedFrame> renderFrame(
    int clipIndex,
    int frameIndex, {
    int maxDimension = 2048,
  }) => _renderFrame(clipIndex, frameIndex, maxDimension: maxDimension);

  Future<ScRenderedFrame> renderFrameExcludingLayer(
    int clipIndex,
    int frameIndex,
    int excludedLayerIndex, {
    int maxDimension = 2048,
  }) {
    if (excludedLayerIndex < 0) {
      throw ArgumentError.value(excludedLayerIndex, 'excludedLayerIndex');
    }
    return _renderFrame(
      clipIndex,
      frameIndex,
      maxDimension: maxDimension,
      layerFilterMode: 1,
      layerFilterIndex: excludedLayerIndex,
    );
  }

  Future<ScRenderedFrame> renderFrameOnlyLayer(
    int clipIndex,
    int frameIndex,
    int onlyLayerIndex, {
    int maxDimension = 2048,
  }) {
    if (onlyLayerIndex < 0) {
      throw ArgumentError.value(onlyLayerIndex, 'onlyLayerIndex');
    }
    return _renderFrame(
      clipIndex,
      frameIndex,
      maxDimension: maxDimension,
      layerFilterMode: 2,
      layerFilterIndex: onlyLayerIndex,
    );
  }

  Future<ScRenderedFrame> _renderFrame(
    int clipIndex,
    int frameIndex, {
    int maxDimension = 2048,
    int layerFilterMode = 0,
    int layerFilterIndex = -1,
  }) async {
    final handle = _handle;
    if (handle == nullptr || _closeRequested)
      throw StateError('The .sc document is closed');
    if (_nativeMutationInProgress) {
      throw StateError(
        'The .sc document is busy with a background operation. Please wait.',
      );
    }
    _activeRenderTasks++;

    final errorPtr = calloc<Pointer<Utf8>>();
    final pixelsPtr = calloc<Pointer<Uint8>>();
    final widthPtr = calloc<Int32>();
    final heightPtr = calloc<Int32>();
    final scalePtr = calloc<Float>();
    final originXPtr = calloc<Float>();
    final originYPtr = calloc<Float>();
    final diagnosticsPtr = calloc<Int32>(8);
    var taskId = 0;
    var pixels = nullptr.cast<Uint8>();
    try {
      if (layerFilterMode == 1) {
        final start = _lib
            .lookupFunction<
              _ScRenderStartExcludingLayerNative,
              _ScRenderStartExcludingLayerDart
            >('sc_render_start_excluding_layer');
        taskId = start(
          handle,
          clipIndex,
          frameIndex,
          layerFilterIndex,
          maxDimension,
          errorPtr,
        );
      } else if (layerFilterMode == 2) {
        final start = _lib
            .lookupFunction<
              _ScRenderStartOnlyLayerNative,
              _ScRenderStartOnlyLayerDart
            >('sc_render_start_only_layer');
        taskId = start(
          handle,
          clipIndex,
          frameIndex,
          layerFilterIndex,
          maxDimension,
          errorPtr,
        );
      } else {
        final start = _lib
            .lookupFunction<_ScRenderStartNative, _ScRenderStartDart>(
              'sc_render_start',
            );
        taskId = start(handle, clipIndex, frameIndex, maxDimension, errorPtr);
      }
      if (taskId <= 0) {
        final message = errorPtr.value == nullptr
            ? 'Could not start background render'
            : errorPtr.value.toDartString();
        throw StateError(message);
      }

      final status = _lib
          .lookupFunction<_ScRenderStatusNative, _ScRenderStatusDart>(
            'sc_render_status',
          );
      while (status(handle, taskId) == 0) {
        await Future<void>.delayed(const Duration(milliseconds: 12));
      }

      final finish = _lib
          .lookupFunction<_ScRenderFinishNative, _ScRenderFinishDart>(
            'sc_render_finish',
          );
      final finishResult = finish(
        handle,
        taskId,
        pixelsPtr,
        widthPtr,
        heightPtr,
        scalePtr,
        originXPtr,
        originYPtr,
        diagnosticsPtr,
        errorPtr,
      );
      if (finishResult < 0) {
        final message = errorPtr.value == nullptr
            ? 'Background render failed'
            : errorPtr.value.toDartString();
        throw StateError(message);
      }
      pixels = pixelsPtr.value;
      var textFields = _renderTextFields(handle, clipIndex, frameIndex);
      if (layerFilterMode == 1 && layerFilterIndex >= 0) {
        textFields = textFields
            .where((item) => item.rootLayerIndex != layerFilterIndex)
            .toList(growable: false);
      } else if (layerFilterMode == 2 && layerFilterIndex >= 0) {
        textFields = textFields
            .where((item) => item.rootLayerIndex == layerFilterIndex)
            .toList(growable: false);
      }
      final maskPaths = _renderMaskPaths(handle, clipIndex, frameIndex);
      final diagnostics = ScRenderDiagnostics(
        textFields: 0,
        unknownObjects: diagnosticsPtr[1],
        missingTextures: diagnosticsPtr[2],
        emptyShapes: diagnosticsPtr[3],
        invalidGeometry: diagnosticsPtr[4],
        unsupportedBlendModes: diagnosticsPtr[5],
        renderErrors: diagnosticsPtr[6],
        fullyTransparent: diagnosticsPtr[7],
      );
      final width = widthPtr.value;
      final height = heightPtr.value;
      if (pixels == nullptr || width <= 0 || height <= 0) {
        return ScRenderedFrame(
          image: null,
          pixelsPerSceneUnit: scalePtr.value > 0 ? scalePtr.value : 1,
          originX: originXPtr.value,
          originY: originYPtr.value,
          diagnostics: diagnostics,
          textFields: textFields,
          maskPaths: maskPaths,
        );
      }

      final bytes = pixels.asTypedList(width * height * 4);
      final completer = Completer<ui.Image>();
      ui.decodeImageFromPixels(
        bytes,
        width,
        height,
        ui.PixelFormat.rgba8888,
        completer.complete,
      );
      return ScRenderedFrame(
        image: await completer.future,
        pixelsPerSceneUnit: scalePtr.value > 0 ? scalePtr.value : 1,
        originX: originXPtr.value,
        originY: originYPtr.value,
        diagnostics: diagnostics,
        textFields: textFields,
        maskPaths: maskPaths,
      );
    } finally {
      if (pixels != nullptr) {
        _lib.lookupFunction<_ScFreeNative, _ScFreeDart>('sc_free')(
          pixels.cast(),
        );
      }
      if (taskId > 0) {
        _lib.lookupFunction<_ScRenderReleaseNative, _ScRenderReleaseDart>(
          'sc_render_release',
        )(handle, taskId);
      }
      _activeRenderTasks--;
      if (_closeRequested &&
          _activeRenderTasks == 0 &&
          !_nativeMutationInProgress)
        _closeHandleNow();
      malloc.free(errorPtr);
      calloc.free(pixelsPtr);
      calloc.free(widthPtr);
      calloc.free(heightPtr);
      calloc.free(scalePtr);
      calloc.free(originXPtr);
      calloc.free(originYPtr);
      calloc.free(diagnosticsPtr);
    }
  }

  Future<ui.Image> _decode(
    Pointer<Uint8> Function(Pointer<_ScHandle>, Pointer<Int32>, Pointer<Int32>)
    fetch,
  ) async {
    return _call((handle) async {
      final freeFn = _lib.lookupFunction<_ScFreeNative, _ScFreeDart>('sc_free');
      final widthPtr = calloc<Int32>();
      final heightPtr = calloc<Int32>();
      Pointer<Uint8> pixels = nullptr;
      try {
        pixels = fetch(handle, widthPtr, heightPtr);
        final width = widthPtr.value;
        final height = heightPtr.value;
        if (pixels == nullptr || width <= 0 || height <= 0) {
          throw StateError('This frame has no rasterizable bitmap content');
        }
        final bytes = Uint8List.fromList(
          pixels.asTypedList(width * height * 4),
        );
        final completer = Completer<ui.Image>();
        ui.decodeImageFromPixels(
          bytes,
          width,
          height,
          ui.PixelFormat.rgba8888,
          completer.complete,
        );
        return await completer.future;
      } finally {
        if (pixels != nullptr) freeFn(pixels.cast());
        calloc.free(widthPtr);
        calloc.free(heightPtr);
      }
    });
  }

  String frameLabel(int clipIndex, int frameIndex) {
    final clipCache = _frameLabelCache[clipIndex];
    if (clipCache != null && clipCache.containsKey(frameIndex))
      return clipCache[frameIndex]!;
    final value = _call((handle) {
      final buffer = calloc<Int8>(2048);
      try {
        _lib.lookupFunction<_ScFrameLabelNative, _ScFrameLabelDart>(
          'sc_frame_label',
        )(handle, clipIndex, frameIndex, buffer, 2048);
        return buffer.cast<Utf8>().toDartString();
      } finally {
        calloc.free(buffer);
      }
    });
    (_frameLabelCache[clipIndex] ??= <int, String>{})[frameIndex] = value;
    return value;
  }

  int pickLayerAt(
    int clipIndex,
    int frameIndex,
    double sceneX,
    double sceneY,
  ) => _call(
    (handle) => _lib.lookupFunction<_ScPickNative, _ScPickDart>(
      'sc_pick_layer',
    )(handle, clipIndex, frameIndex, sceneX, sceneY),
  );

  ui.Rect? stageBounds(int clipIndex) => _call((handle) {
    final values = calloc<Float>(4);
    try {
      final ok = _lib.lookupFunction<_ScStageBoundsNative, _ScStageBoundsDart>(
        'sc_stage_get_bounds',
      )(handle, clipIndex, values);
      if (ok == 0) return null;
      final left = values[0];
      final top = values[1];
      final right = values[2];
      final bottom = values[3];
      if (!left.isFinite ||
          !top.isFinite ||
          !right.isFinite ||
          !bottom.isFinite ||
          right <= left ||
          bottom <= top) {
        return null;
      }
      return ui.Rect.fromLTRB(left, top, right, bottom);
    } finally {
      calloc.free(values);
    }
  });

  ui.Rect? layerBounds(int clipIndex, int frameIndex, int layerIndex) => _call((
    handle,
  ) {
    final values = calloc<Float>(4);
    try {
      final ok = _lib.lookupFunction<_ScLayerBoundsNative, _ScLayerBoundsDart>(
        'sc_layer_bounds',
      )(handle, clipIndex, frameIndex, layerIndex, values);
      if (ok == 0) return null;
      final left = values[0];
      final top = values[1];
      final right = values[2];
      final bottom = values[3];
      if (!left.isFinite ||
          !top.isFinite ||
          !right.isFinite ||
          !bottom.isFinite ||
          right <= left ||
          bottom <= top) {
        return null;
      }
      return ui.Rect.fromLTRB(left, top, right, bottom);
    } finally {
      calloc.free(values);
    }
  });

  ui.Rect? layerFrameBounds(int clipIndex, int frameIndex, int layerIndex) =>
      _call((handle) {
        final values = calloc<Float>(4);
        try {
          final ok = _lib
              .lookupFunction<_ScLayerBoundsNative, _ScLayerBoundsDart>(
                'sc_layer_frame_bounds',
              )(handle, clipIndex, frameIndex, layerIndex, values);
          if (ok == 0) return null;
          final left = values[0];
          final top = values[1];
          final right = values[2];
          final bottom = values[3];
          if (!left.isFinite ||
              !top.isFinite ||
              !right.isFinite ||
              !bottom.isFinite ||
              right <= left ||
              bottom <= top) {
            return null;
          }
          return ui.Rect.fromLTRB(left, top, right, bottom);
        } finally {
          calloc.free(values);
        }
      });

  ScTransform? layerTransform(int clipIndex, int frameIndex, int layerIndex) =>
      _call((handle) {
        final values = calloc<Float>(6);
        try {
          final ok = _lib.lookupFunction<_ScMatrixGetNative, _ScMatrixGetDart>(
            'sc_layer_get_matrix',
          )(handle, clipIndex, frameIndex, layerIndex, values);
          if (ok == 0) return null;
          return ScTransform(
            a: values[0],
            b: values[1],
            c: values[2],
            d: values[3],
            x: values[4],
            y: values[5],
          );
        } finally {
          calloc.free(values);
        }
      });

  void setLayerTransform(
    int clipIndex,
    int frameIndex,
    int layerIndex,
    ScTransform transform,
  ) => _call((handle) {
    final values = calloc<Float>(6);
    try {
      values[0] = transform.a;
      values[1] = transform.b;
      values[2] = transform.c;
      values[3] = transform.d;
      values[4] = transform.x;
      values[5] = transform.y;
      final ok = _lib.lookupFunction<_ScMatrixSetNative, _ScMatrixSetDart>(
        'sc_layer_set_matrix',
      )(handle, clipIndex, frameIndex, layerIndex, values);
      if (ok == 0)
        throw StateError('Could not write the layer transform for this frame');
    } finally {
      calloc.free(values);
    }
  });

  double? layerAlpha(int clipIndex, int frameIndex, int layerIndex) =>
      _call((handle) {
        final value = calloc<Float>();
        try {
          final ok = _lib.lookupFunction<_ScAlphaGetNative, _ScAlphaGetDart>(
            'sc_layer_get_alpha',
          )(handle, clipIndex, frameIndex, layerIndex, value);
          return ok == 0 ? null : value.value;
        } finally {
          calloc.free(value);
        }
      });

  void setLayerAlpha(
    int clipIndex,
    int frameIndex,
    int layerIndex,
    double alphaPercent,
  ) => _call((handle) {
    final ok = _lib.lookupFunction<_ScAlphaSetNative, _ScAlphaSetDart>(
      'sc_layer_set_alpha',
    )(handle, clipIndex, frameIndex, layerIndex, alphaPercent);
    if (ok == 0) throw StateError('Opacity must be between 0 and 100 percent');
  });

  void setLayerVisible(
    int clipIndex,
    int frameIndex,
    int layerIndex,
    bool visible,
  ) => _call((handle) {
    final ok = _lib
        .lookupFunction<_ScLayerSetVisibleNative, _ScLayerSetVisibleDart>(
          'sc_layer_set_visible',
        )(handle, clipIndex, frameIndex, layerIndex, visible ? 1 : 0);
    if (ok == 0) throw StateError('Could not update layer visibility');
    (_layerVisibilityCache[clipIndex] ??= <int, bool>{})[_visibilityCacheKey(
          frameIndex,
          layerIndex,
        )] =
        visible;
  });

  void deleteLayer(int clipIndex, int layerIndex) {
    _call((handle) {
      final ok = _lib.lookupFunction<_ScLayerDeleteNative, _ScLayerDeleteDart>(
        'sc_layer_delete',
      )(handle, clipIndex, layerIndex);
      if (ok == 0) throw StateError('Could not delete layer');
      _layersCache.remove(clipIndex);
      _invalidateFrameCaches(clipIndex);
    });
  }

  int moveLayer(int clipIndex, int layerIndex, int direction) =>
      _call((handle) {
        final moved = _lib.lookupFunction<_ScLayerMoveNative, _ScLayerMoveDart>(
          'sc_layer_move',
        )(handle, clipIndex, layerIndex, direction);
        if (moved >= 0) {
          _layersCache.remove(clipIndex);
          _invalidateFrameCaches(clipIndex);
        }
        return moved;
      });

  int addLayer(int clipIndex, int frameIndex, int symbolId, String name) =>
      _call((handle) {
        final label = name.toNativeUtf8();
        try {
          final added = _lib.lookupFunction<_ScLayerAddNative, _ScLayerAddDart>(
            'sc_layer_add',
          )(handle, clipIndex, frameIndex, symbolId, label);
          if (added >= 0) {
            final cachedLayers = _layersCache[clipIndex];
            if (cachedLayers != null && added == cachedLayers.length) {
              _layersCache[clipIndex] = List<ScLayerInfo>.unmodifiable([
                ...cachedLayers,
                ScLayerInfo(index: added, symbolId: symbolId, name: name),
              ]);
              _updateMovieClipLayerCount(clipIndex, added + 1);
            } else {
              _layersCache.remove(clipIndex);
            }
            _invalidateFrameCaches(clipIndex);
          }
          return added;
        } finally {
          malloc.free(label);
        }
      });

  void replaceLayerSymbol(
    int clipIndex,
    int layerIndex,
    int symbolId,
  ) => _call((handle) {
    final rows = layersFor(clipIndex);
    if (layerIndex < 0 || layerIndex >= rows.length)
      throw RangeError.index(layerIndex, rows);
    final ok = _lib
        .lookupFunction<_ScLayerReplaceSymbolNative, _ScLayerReplaceSymbolDart>(
          'sc_layer_replace_symbol',
        )(handle, clipIndex, layerIndex, symbolId);
    if (ok == 0) throw StateError('Could not replace the layer symbol');
    _layersCache.remove(clipIndex);
    _invalidateFrameCaches(clipIndex);
  });

  void renameLayer(int clipIndex, int layerIndex, String value) =>
      _call((handle) {
        final rows = layersFor(clipIndex);
        if (layerIndex < 0 || layerIndex >= rows.length)
          throw RangeError.index(layerIndex, rows);
        final name = value.toNativeUtf8();
        try {
          final ok = _lib
              .lookupFunction<_ScLayerSetNameNative, _ScLayerSetNameDart>(
                'sc_layer_set_name',
              )(handle, clipIndex, layerIndex, name);
          if (ok == 0) throw StateError('Could not rename layer');
          _layersCache.remove(clipIndex);
        } finally {
          malloc.free(name);
        }
      });

  void setFrameLabel(int clipIndex, int frameIndex, String value) =>
      _call((handle) {
        final text = value.toNativeUtf8();
        try {
          final ok = _lib
              .lookupFunction<_ScFrameSetLabelNative, _ScFrameSetLabelDart>(
                'sc_frame_set_label',
              )(handle, clipIndex, frameIndex, text);
          if (ok == 0) throw StateError('Could not rename frame');

          _frameLabelCache.clear();
          (_frameLabelCache[clipIndex] ??= <int, String>{})[frameIndex] = value;
        } finally {
          malloc.free(text);
        }
      });

  void _refreshMovieClipFrameRates() {
    for (var index = 0; index < movieClips.length; index++) {
      currentFrameRate(index);
    }
  }

  void setFrameRate(int clipIndex, int fps) {
    final ok = _call(
      (handle) => _lib.lookupFunction<_ScClipSetFpsNative, _ScClipSetFpsDart>(
        'sc_clip_set_fps',
      )(handle, clipIndex, fps),
    );
    if (ok == 0) throw StateError('Frame rate must be between 1 and 120');
    _refreshMovieClipFrameRates();
  }

  void _refreshMovieClipFrameCounts() {
    for (var index = 0; index < movieClips.length; index++) {
      currentFrameCount(index);
    }
  }

  int addFrame(int clipIndex) {
    final result = _call(
      (handle) => _lib.lookupFunction<_ScFrameSimpleNative, _ScFrameSimpleDart>(
        'sc_frame_add',
      )(handle, clipIndex),
    );
    if (result >= 0) {
      for (var i = 0; i < movieClips.length; i++) _invalidateFrameCaches(i);
      _refreshMovieClipFrameCounts();
    }
    return result;
  }

  int duplicateFrame(int clipIndex, int frameIndex) {
    final result = _call(
      (handle) => _lib.lookupFunction<_ScFrameActionNative, _ScFrameActionDart>(
        'sc_frame_duplicate',
      )(handle, clipIndex, frameIndex),
    );
    if (result >= 0) {
      for (var i = 0; i < movieClips.length; i++) _invalidateFrameCaches(i);
      _refreshMovieClipFrameCounts();
    }
    return result;
  }

  void deleteFrame(int clipIndex, int frameIndex) {
    final ok = _call(
      (handle) => _lib.lookupFunction<_ScFrameActionNative, _ScFrameActionDart>(
        'sc_frame_delete',
      )(handle, clipIndex, frameIndex),
    );
    if (ok == 0) throw StateError('The last frame cannot be deleted');
    for (var i = 0; i < movieClips.length; i++) _invalidateFrameCaches(i);
    _refreshMovieClipFrameCounts();
  }

  int createMovieClip(String name) => _call((handle) {
    var uniqueName = name;
    var suffix = 2;
    final names = _symbolNameCache;
    while (names?.contains(uniqueName) ??
        symbols.any((symbol) => symbol.name == uniqueName)) {
      uniqueName = '${name}_$suffix';
      suffix++;
    }
    final label = uniqueName.toNativeUtf8();
    try {
      final id = _lib.lookupFunction<_ScCreateClipNative, _ScCreateClipDart>(
        'sc_create_movieclip',
      )(handle, label);
      if (id < 0) throw StateError('Could not create MovieClip');
      movieClips.add(
        ScMovieClipInfo(
          index: movieClips.length,
          id: id,
          name: uniqueName,
          frameRate: 24,
          frameCount: 1,
          layerCount: 0,
        ),
      );
      final symbol = ScSymbolInfo(id: id, name: uniqueName, kind: 1);
      symbols.add(symbol);
      _registerSymbol(symbol);
      _registerMovieClip(movieClips.last);
      return movieClips.length - 1;
    } finally {
      malloc.free(label);
    }
  });

  Future<int> importBitmapAsync(
    int clipIndex,
    int frameIndex,
    Uint8List rgba,
    int width,
    int height,
    String name, {
    int? replaceLayerIndex,
  }) async {
    if (width <= 0 || height <= 0 || rgba.length != width * height * 4) {
      throw ArgumentError('Invalid RGBA image data');
    }
    if (_handle == nullptr || _closeRequested)
      throw StateError('The .sc document is closed');
    var uniqueName = name.trim().isEmpty ? 'Imported Image' : name.trim();
    var suffix = 2;
    final names = _symbolNameCache;
    while (names?.contains(uniqueName) ??
        symbols.any((symbol) => symbol.name == uniqueName)) {
      uniqueName = '${name}_$suffix';
      suffix++;
    }

    _beginNativeMutation();
    try {
      final transferredPixels = TransferableTypedData.fromList([rgba]);
      final handleAddress = _handle.address;
      final id = await Isolate.run<int>(
        () => _runScBitmapNativeMutation(
          handleAddress: handleAddress,
          clipIndex: clipIndex,
          frameIndex: frameIndex,
          pixelsData: transferredPixels,
          width: width,
          height: height,
          name: uniqueName,
          replaceLayerIndex: replaceLayerIndex ?? -1,
        ),
      );
      if (id < 0) throw StateError('Could not import image into this .sc file');
      _layersCache.remove(clipIndex);
      _invalidateFrameCaches(clipIndex);
      final symbol = ScSymbolInfo(id: id, name: uniqueName, kind: 0);
      symbols.add(symbol);
      _registerSymbol(symbol);
      final sprite = ScSpriteInfo(
        index: sprites.length,
        name: uniqueName,
        width: width,
        height: height,
      );
      sprites.add(sprite);
      _registerSprite(sprite);
      return id;
    } finally {
      _finishNativeMutation();
    }
  }

  int importBitmap(
    int clipIndex,
    int frameIndex,
    Uint8List rgba,
    int width,
    int height,
    String name, {
    int? replaceLayerIndex,
  }) => _call((handle) {
    var uniqueName = name;
    var suffix = 2;
    final names = _symbolNameCache;
    while (names?.contains(uniqueName) ??
        symbols.any((symbol) => symbol.name == uniqueName)) {
      uniqueName = '${name}_$suffix';
      suffix++;
    }
    if (width <= 0 || height <= 0 || rgba.length != width * height * 4) {
      throw ArgumentError('Invalid RGBA image data');
    }
    final pixels = malloc.allocate<Uint8>(rgba.length);
    final label = uniqueName.toNativeUtf8();
    try {
      pixels.asTypedList(rgba.length).setAll(0, rgba);
      final id =
          _lib.lookupFunction<_ScImportBitmapNative, _ScImportBitmapDart>(
            'sc_import_bitmap',
          )(
            handle,
            clipIndex,
            frameIndex,
            pixels,
            width,
            height,
            label,
            replaceLayerIndex ?? -1,
          );
      if (id < 0) throw StateError('Could not import image into this .sc file');
      _layersCache.remove(clipIndex);
      _invalidateFrameCaches(clipIndex);
      final symbol = ScSymbolInfo(id: id, name: uniqueName, kind: 0);
      symbols.add(symbol);
      _registerSymbol(symbol);
      final sprite = ScSpriteInfo(
        index: sprites.length,
        name: uniqueName,
        width: width,
        height: height,
      );
      sprites.add(sprite);
      _registerSprite(sprite);
      return id;
    } finally {
      malloc.free(pixels);
      malloc.free(label);
    }
  });

  int createVectorShape(
    int clipIndex,
    int frameIndex,
    ScVectorShapeData data, {
    int? replaceLayerIndex,
  }) => _createVectorShapeFromTriangles(
    clipIndex,
    frameIndex,
    data,
    data.triangulatedVertices(),
    replaceLayerIndex: replaceLayerIndex,
  );

  Future<int> createVectorShapeAsync(
    int clipIndex,
    int frameIndex,
    ScVectorShapeData data, {
    int? replaceLayerIndex,
  }) async {
    if (_handle == nullptr || _closeRequested)
      throw StateError('The .sc document is closed');
    _beginNativeMutation();
    try {
      final payload = data.toJson();
      final triangles = await Isolate.run<Float32List>(
        () => _triangulateScVectorShape(payload),
      );
      if (_handle == nullptr || _closeRequested)
        throw StateError('The .sc document is closed');

      _nativeMutationInProgress = false;
      return _createVectorShapeFromTriangles(
        clipIndex,
        frameIndex,
        data,
        triangles,
        replaceLayerIndex: replaceLayerIndex,
      );
    } finally {
      _finishNativeMutation();
    }
  }

  int _createVectorShapeFromTriangles(
    int clipIndex,
    int frameIndex,
    ScVectorShapeData data,
    Float32List triangles, {
    int? replaceLayerIndex,
  }) => _call((handle) {
    var uniqueName = data.name.trim().isEmpty
        ? 'Vector Shape'
        : data.name.trim();
    final baseName = uniqueName;
    var suffix = 2;
    final names = _symbolNameCache;
    while (names?.contains(uniqueName) ??
        symbols.any((symbol) => symbol.name == uniqueName)) {
      uniqueName = '${baseName}_$suffix';
      suffix++;
    }
    final storedData = data.copyWith(name: uniqueName);
    final vertices = malloc.allocate<Float>(triangles.length * sizeOf<Float>());
    final color = malloc.allocate<Uint8>(4);
    final label = uniqueName.toNativeUtf8();
    try {
      vertices.asTypedList(triangles.length).setAll(0, triangles);
      final colorBytes = color.asTypedList(4);
      colorBytes[0] = (storedData.color >> 16) & 0xFF;
      colorBytes[1] = (storedData.color >> 8) & 0xFF;
      colorBytes[2] = storedData.color & 0xFF;
      colorBytes[3] = (storedData.color >> 24) & 0xFF;
      final id =
          _lib.lookupFunction<_ScCreateVectorNative, _ScCreateVectorDart>(
            'sc_create_vector_shape',
          )(
            handle,
            clipIndex,
            frameIndex,
            vertices,
            triangles.length ~/ 2,
            color,
            label,
            replaceLayerIndex ?? -1,
          );
      if (id < 0) throw StateError('Could not create vector Shape');
      _layersCache.remove(clipIndex);
      _invalidateFrameCaches(clipIndex);
      vectorShapes[id] = storedData;
      final symbol = ScSymbolInfo(id: id, name: uniqueName, kind: 0);
      symbols.add(symbol);
      _registerSymbol(symbol);
      final sprite = ScSpriteInfo(
        index: sprites.length,
        name: uniqueName,
        width: 1,
        height: 1,
      );
      sprites.add(sprite);
      _registerSprite(sprite);
      return id;
    } finally {
      malloc.free(vertices);
      malloc.free(color);
      malloc.free(label);
    }
  });

  void updateVectorShape(int symbolId, ScVectorShapeData data) =>
      _updateVectorShapeFromTriangles(
        symbolId,
        data,
        data.triangulatedVertices(),
      );

  Future<void> updateVectorShapeAsync(
    int symbolId,
    ScVectorShapeData data,
  ) async {
    if (_handle == nullptr || _closeRequested)
      throw StateError('The .sc document is closed');
    _beginNativeMutation();
    try {
      final payload = data.toJson();
      final triangles = await Isolate.run<Float32List>(
        () => _triangulateScVectorShape(payload),
      );
      if (_handle == nullptr || _closeRequested)
        throw StateError('The .sc document is closed');
      _nativeMutationInProgress = false;
      _updateVectorShapeFromTriangles(symbolId, data, triangles);
    } finally {
      _finishNativeMutation();
    }
  }

  void _updateVectorShapeFromTriangles(
    int symbolId,
    ScVectorShapeData data,
    Float32List triangles,
  ) => _call((handle) {
    final vertices = malloc.allocate<Float>(triangles.length * sizeOf<Float>());
    final color = malloc.allocate<Uint8>(4);
    try {
      vertices.asTypedList(triangles.length).setAll(0, triangles);
      final colorBytes = color.asTypedList(4);
      colorBytes[0] = (data.color >> 16) & 0xFF;
      colorBytes[1] = (data.color >> 8) & 0xFF;
      colorBytes[2] = data.color & 0xFF;
      colorBytes[3] = (data.color >> 24) & 0xFF;
      final ok = _lib
          .lookupFunction<_ScUpdateVectorNative, _ScUpdateVectorDart>(
            'sc_update_vector_shape',
          )(handle, symbolId, vertices, triangles.length ~/ 2, color);
      if (ok == 0) throw StateError('Could not update vector Shape');
      vectorShapes[symbolId] = data;
    } finally {
      malloc.free(vertices);
      malloc.free(color);
    }
  });

  void save(String path) => _call((handle) {
    final pathPtr = path.toNativeUtf8();
    final errorPtr = calloc<Pointer<Utf8>>();
    try {
      final ok = _lib.lookupFunction<_ScSaveNative, _ScSaveDart>('sc_save')(
        handle,
        pathPtr,
        errorPtr,
      );
      if (ok == 0) {
        final error = errorPtr.value == nullptr
            ? 'Failed to save .sc'
            : errorPtr.value.toDartString();
        throw StateError(error);
      }
    } finally {
      malloc.free(pathPtr);
      calloc.free(errorPtr);
    }
  });

  Future<void> saveAsync(String path, {ScSaveOptions? options}) async {
    if (_nativeMutationInProgress) {
      throw StateError(
        'Wait until the background operation is complete before saving.',
      );
    }
    final handle = _handle;
    if (handle == nullptr) throw StateError('The .sc document is closed');

    final selectedOptions = options ?? defaultSaveOptions;
    final configured =
        _lib.lookupFunction<_ScSaveConfigureNative, _ScSaveConfigureDart>(
          'sc_save_configure',
        )(
          handle,
          selectedOptions.compression.index,
          selectedOptions.sc2Version,
          selectedOptions.nativeFlags,
        );
    if (configured == 0) throw StateError('Invalid .sc save options');

    final pathPtr = path.toNativeUtf8();
    final errorPtr = calloc<Pointer<Utf8>>();
    var taskId = 0;
    try {
      taskId = _lib.lookupFunction<_ScSaveStartNative, _ScSaveStartDart>(
        'sc_save_start',
      )(handle, pathPtr, errorPtr);
      if (taskId <= 0) {
        final message = errorPtr.value == nullptr
            ? 'Could not start background save'
            : errorPtr.value.toDartString();
        throw StateError(message);
      }

      final status = _lib
          .lookupFunction<_ScSaveStatusNative, _ScSaveStatusDart>(
            'sc_save_status',
          );
      final readError = _lib
          .lookupFunction<_ScSaveErrorNative, _ScSaveErrorDart>(
            'sc_save_error',
          );

      while (true) {
        await Future<void>.delayed(const Duration(milliseconds: 90));
        if (_handle == nullptr)
          throw StateError('The .sc document was closed during save');
        final result = status(handle, taskId);
        if (result == 0) continue;
        if (result < 0) {
          final nativeError = readError(handle, taskId);
          final message = nativeError == nullptr
              ? 'Unknown error while saving .sc'
              : nativeError.toDartString();
          throw StateError(
            message.isEmpty ? 'Unknown error while saving .sc' : message,
          );
        }
        return;
      }
    } finally {
      if (taskId > 0 && _handle != nullptr) {
        _lib.lookupFunction<_ScSaveReleaseNative, _ScSaveReleaseDart>(
          'sc_save_release',
        )(handle, taskId);
      }
      malloc.free(pathPtr);
      calloc.free(errorPtr);
    }
  }

  void close() {
    if (_handle == nullptr) return;
    _closeRequested = true;
    if (_activeRenderTasks == 0 && !_nativeMutationInProgress)
      _closeHandleNow();
  }

  void _closeHandleNow() {
    if (_handle == nullptr ||
        _nativeMutationInProgress ||
        _activeRenderTasks > 0)
      return;
    final handle = _handle;
    _handle = nullptr;
    _lib.lookupFunction<_ScCloseNative, _ScCloseDart>('sc_close')(handle);
  }
}

int _runScBitmapNativeMutation({
  required int handleAddress,
  required int clipIndex,
  required int frameIndex,
  required TransferableTypedData pixelsData,
  required int width,
  required int height,
  required String name,
  int replaceLayerIndex = -1,
}) {
  final library = DynamicLibrary.open('libscflash.so');
  final handle = Pointer<_ScHandle>.fromAddress(handleAddress);
  final pixelsBytes = pixelsData.materialize().asUint8List();
  final pixels = malloc.allocate<Uint8>(pixelsBytes.length);
  Pointer<Utf8> label = nullptr;
  try {
    pixels.asTypedList(pixelsBytes.length).setAll(0, pixelsBytes);
    label = name.toNativeUtf8();
    return library.lookupFunction<_ScImportBitmapNative, _ScImportBitmapDart>(
      'sc_import_bitmap',
    )(
      handle,
      clipIndex,
      frameIndex,
      pixels,
      width,
      height,
      label,
      replaceLayerIndex,
    );
  } finally {
    if (label != nullptr) malloc.free(label);
    malloc.free(pixels);
  }
}

Float32List _triangulateScVectorShape(Map<String, Object?> payload) =>
    ScVectorShapeData.fromJson(payload).triangulatedVertices();

typedef _ScFrameSetLabelNative = Int32 Function(
  Pointer<_ScHandle>,
  Int32,
  Int32,
  Pointer<Utf8>,
);
typedef _ScFrameSetLabelDart = int Function(
  Pointer<_ScHandle>,
  int,
  int,
  Pointer<Utf8>,
);
