import 'dart:html' as html;
import 'package:flutter/material.dart';

Widget buildAraAvatarStage(double height, {String? outfit}) => ClipRRect(
  borderRadius: BorderRadius.circular(23),
  child: SizedBox(
    height: height,
    width: double.infinity,
    child: HtmlElementView.fromTagName(
      tagName: 'iframe',
      onElementCreated: (Object element) {
        final frame = element as html.IFrameElement;
        final page = Uri.base.resolve('ara_avatar.html');
        frame.src = outfit == null ? page.toString() : page.replace(queryParameters: {'outfit': outfit}).toString();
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
