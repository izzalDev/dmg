import 'dart:io';

import 'pipeline.dart';

class WindowSize {
  final int width;
  final int height;

  WindowSize({
    required this.width,
    required this.height,
  });
}

class ContentItem {
  final int x;
  final int y;
  final String type;
  final String path;

  ContentItem({
    required this.x,
    required this.y,
    required this.type,
    required this.path,
  });
}

class Specification {
  final String title;
  final String icon;
  final String background;
  final int iconSize;
  final String format;
  final String filesystem;
  final WindowSize windowSize;
  final List<ContentItem> contents;

  Specification({
    required this.title,
    required this.icon,
    required this.background,
    required this.iconSize,
    required this.format,
    required this.filesystem,
    required this.windowSize,
    required this.contents,
  });
}

class DMG {
  final Pipeline _pipeline;
  final String target;
  final String basepath;
  final Specification specification;

  DMG._(
    this._pipeline, {
    required this.target,
    required this.basepath,
    required this.specification,
  });

  factory DMG({
    required String target,
    required String basepath,
    required Specification specification,
  }) {
    if (!Platform.isMacOS) {
      throw Exception("Platform not supported: ${Platform.operatingSystem}");
    }

    final dmg = DMG._(
      Pipeline(),
      target: target,
      basepath: basepath,
      specification: specification,
    );

    dmg._pipeline.addStep("Looking for target", (next) async {
      final file = File(target);
      try {
        final exists = await file.exists();
        if (exists) {
          throw Exception("Target already exist");
        }
        await file.writeAsString("");
      } catch (e) {
        rethrow;
      }

      dmg._pipeline.addCleanupStep(
        "unlink-target",
        "Removing target image",
        (next, hasError) async {
          if (hasError) {
            await file.delete();
          }
        },
      );
    });

    return dmg;
  }
}
