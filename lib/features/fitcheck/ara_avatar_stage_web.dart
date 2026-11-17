import 'dart:convert';
import 'dart:html' as html;
import 'package:flutter/material.dart';

html.IFrameElement? _activeFitCheckFrame;

void updateAraAvatarStage({
  String? outfit,
  String environment = 'studio',
  String animation = 'idle',
  String detail = 'low',
  String outfitColor = '#60466b',
  Map<String, double>? modelMeasurements,
  String? modelPresentation,
}) {
  _activeFitCheckFrame?.contentWindow?.postMessage({
    'type': 'fitcheck-tryon-update',
    'outfit': outfit,
    'environment': environment,
    'animation': animation,
    'detail': detail,
    'outfitColor': outfitColor,
    'modelMeasurements': modelMeasurements,
    'modelPresentation': modelPresentation,
  }, Uri.base.origin);
}

Widget buildAraAvatarStage(double height, {
  String? outfit,
  Map<String, double>? modelMeasurements,
  String? modelPresentation,
  String environment = 'studio',
  String animation = 'idle',
  String detail = 'low',
  String outfitColor = '#60466b',
}) => ClipRRect(
  borderRadius: BorderRadius.circular(23),
  child: SizedBox(
    height: height,
    width: double.infinity,
    child: HtmlElementView.fromTagName(
      tagName: 'iframe',
      onElementCreated: (Object element) {
        final frame = element as html.IFrameElement;
        _activeFitCheckFrame = frame;
        final page = Uri.base.resolve('ara_avatar.html');
        final query = <String, String>{};
        if (outfit != null) query['outfit'] = outfit;
        query['environment'] = environment;
        query['animation'] = animation;
        query['detail'] = detail;
        query['outfitColor'] = outfitColor;
        if (modelMeasurements != null) query['model'] = jsonEncode({
          ...modelMeasurements,
          if (modelPresentation != null) 'presentation': modelPresentation,
          'units': 'cm',
        });
        frame.src = page.replace(queryParameters: query).toString();
        frame.onLoad.listen((_) => updateAraAvatarStage(
          outfit: outfit,
          environment: environment,
          animation: animation,
          detail: detail,
          outfitColor: outfitColor,
          modelMeasurements: modelMeasurements,
          modelPresentation: modelPresentation,
        ));
        frame.title = 'FitCheck personalised 3D character studio';
        frame.allow = 'fullscreen';
        frame.setAttribute('loading', 'eager');
        frame.style
          ..border = '0'
          ..width = '100%'
          ..height = '100%'
          ..backgroundColor = '#17111d';
      },
    ),
  ),
);
