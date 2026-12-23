import 'package:flutter/material.dart';

import '../../game/tile_set.dart';
import '../../theme/ludi_theme.dart';
import '../mahjong_tile.dart';

final Set<String> _validTileCodes = Set<String>.unmodifiable(
  TileSet.allTilesWithFlowers,
);

/// Returns true if [raw] (trimmed) is an exact internal mahjong tile ID
/// (e.g. `'m1'`, `'p5'`, `'s9'`, `'east'`, `'white'`, `'f_spring'`).
///
/// Case-sensitive so capitalized English prose words like `'East'` or `'Red'`
/// stay readable text while lowercase tile codes render as graphics.
bool isValidTileCode(String raw) => _validTileCodes.contains(raw.trim());

/// Extracts a single valid tile ID when [raw] is either a bare tile code
/// (`'m1'`, `'east'`) or a single marker (`'{{m1}}'`, `'{{east}}'`).
String? extractSingleTileCode(String raw) {
  final trimmed = raw.trim();
  if (_validTileCodes.contains(trimmed)) return trimmed;
  final match = RegExp(r'^\{\{([a-z0-9_]+)\}\}$').firstMatch(trimmed);
  if (match != null) {
    final code = match.group(1)!;
    if (_validTileCodes.contains(code)) return code;
  }
  return null;
}

/// If [raw] consists exclusively of one or more valid tile codes (bare single
/// code like `'m1'`, single marker `'{{m1}}'`, or a run like `'{{s3}}{{s4}}{{s5}}'`
/// separated only by whitespace), returns those tile IDs in order. Otherwise
/// returns `null` so callers fall back to mixed rich text.
List<String>? extractOnlyTileCodes(String raw) {
  final trimmed = raw.trim();
  if (trimmed.isEmpty) return null;

  final single = extractSingleTileCode(trimmed);
  if (single != null) return <String>[single];

  final runPattern = RegExp(r'^(?:\{\{[a-z0-9_]+\}\}\s*)+$');
  if (!runPattern.hasMatch(trimmed)) return null;

  final codes = RegExp(r'\{\{([a-z0-9_]+)\}\}')
      .allMatches(trimmed)
      .map((m) => m.group(1)!)
      .toList();
  if (codes.isEmpty || !codes.every(_validTileCodes.contains)) return null;
  return codes;
}

/// A question stem split into prose and a trailing run of tiles.
///
/// Mahjong hands are written as a run of markers at the end of the stem. Kept
/// inline they wrap with the prose and the last few tiles drift onto their own
/// line, so the UI pulls the run out and lays it down as a grouped hand.
class PromptParts {
  final String text;
  final List<String> handTiles;

  const PromptParts(this.text, this.handTiles);
}

/// Splits a trailing run of at least three `{{tile_id}}` markers off [raw].
/// Shorter runs (inline references like “waiting on {{p8}}”) stay in the prose.
PromptParts splitTrailingHand(String raw) {
  final trimmed = raw.trimRight();
  final match = RegExp(r'((?:\{\{[a-z0-9_]+\}\}\s*){3,})$').firstMatch(trimmed);
  if (match == null) return PromptParts(raw, const []);

  final tiles = RegExp(
    r'\{\{([a-z0-9_]+)\}\}',
  ).allMatches(match.group(1)!).map((m) => m.group(1)!).toList();
  return PromptParts(trimmed.substring(0, match.start).trimRight(), tiles);
}

/// Splits [text] into inline spans, turning `{{tile_id}}` markers (and bare
/// single tile codes like `'m1'` or `'east'`) into mahjong tile images. Shared
/// by dialogues, question stems, answer options, matching items, and
/// explanations so tiles render consistently everywhere.
List<InlineSpan> parseTileMarkers(
  String text, {
  double fontSize = 15,
  double height = 1.5,
  Color color = const Color(0xFF2D2D2D),
  FontWeight? fontWeight,
  FontStyle? fontStyle,
  double tileSize = 32,
}) {
  final trimmed = text.trim();
  if (_validTileCodes.contains(trimmed)) {
    return <InlineSpan>[
      WidgetSpan(
        alignment: PlaceholderAlignment.middle,
        child: MahjongTile(tileId: trimmed, size: tileSize),
      ),
    ];
  }

  final exp = RegExp(r'\{\{(.+?)\}\}');
  final spans = <InlineSpan>[];
  var lastEnd = 0;

  TextSpan textSpan(String value) => TextSpan(
    text: value,
    style: ludiFont(
      fontSize: fontSize,
      height: height,
      color: color,
      fontWeight: fontWeight,
      fontStyle: fontStyle,
    ),
  );

  for (final match in exp.allMatches(text)) {
    if (match.start > lastEnd) {
      spans.add(textSpan(text.substring(lastEnd, match.start)));
    }
    spans.add(
      WidgetSpan(
        alignment: PlaceholderAlignment.middle,
        child: MahjongTile(tileId: match.group(1)!.trim(), size: tileSize),
      ),
    );
    lastEnd = match.end;
  }

  if (lastEnd < text.length) {
    spans.add(textSpan(text.substring(lastEnd)));
  }
  if (spans.isEmpty) spans.add(textSpan(''));
  return spans;
}
