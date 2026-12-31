import 'package:flutter/material.dart';

import '../../../../core/constants/app_assets.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radii.dart';

/// Exact staggered 4-row grocery tile mosaic matching Figma `5:10594` (`5:10600`).
class FoodMosaicGrid extends StatelessWidget {
  const FoodMosaicGrid({super.key});

  static const _row1 = [
    _TileSpec(AppAssets.authTile1, AppColors.tileAccentYellow),
    _TileSpec(AppAssets.authTile2, AppColors.tileAccentCoral),
    _TileSpec(AppAssets.authTile3, AppColors.tileAccentCoral),
    _TileSpec(AppAssets.authTile4, AppColors.tileAccentCoral),
    _TileSpec(AppAssets.authTile5, AppColors.tileAccentCoral),
    _TileSpec(AppAssets.authTile6, AppColors.tileAccentCoral),
    _TileSpec(AppAssets.authTile7, AppColors.tileAccentCoral),
  ];

  static const _row2 = [
    _TileSpec(AppAssets.authTile3, AppColors.tileAccentCoral),
    _TileSpec(AppAssets.authTile1, AppColors.tileAccentYellow),
    _TileSpec(AppAssets.authTile5, AppColors.tileAccentCoral),
    _TileSpec(AppAssets.authTile6, AppColors.tileAccentCoral),
    _TileSpec(AppAssets.authTile2, AppColors.tileAccentCoral),
    _TileSpec(AppAssets.authTile7, AppColors.tileAccentCoral),
    _TileSpec(AppAssets.authTile4, AppColors.tileAccentCoral),
  ];

  static const _row3 = [
    _TileSpec(AppAssets.authTile6, AppColors.tileAccentCoral),
    _TileSpec(AppAssets.authTile5, AppColors.tileAccentCoral),
    _TileSpec(AppAssets.authTile2, AppColors.tileAccentCoral),
    _TileSpec(AppAssets.authTile1, AppColors.tileAccentYellow),
    _TileSpec(AppAssets.authTile7, AppColors.tileAccentCoral),
    _TileSpec(AppAssets.authTile3, AppColors.tileAccentCoral),
    _TileSpec(AppAssets.authTile4, AppColors.tileAccentCoral),
  ];

  static const _row4 = [
    _TileSpec(AppAssets.authTile1, AppColors.tileAccentYellow),
    _TileSpec(AppAssets.authTile4, AppColors.tileAccentCoral),
    _TileSpec(AppAssets.authTile2, AppColors.tileAccentCoral),
    _TileSpec(AppAssets.authTile3, AppColors.tileAccentCoral),
    _TileSpec(AppAssets.authTile5, AppColors.tileAccentCoral),
    _TileSpec(AppAssets.authTile6, AppColors.tileAccentCoral),
    _TileSpec(AppAssets.authTile7, AppColors.tileAccentCoral),
  ];

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: 0.85,
      child: ClipRect(
        child: SizedBox(
          width: double.infinity,
          height: 436,
          child: Stack(
            clipBehavior: Clip.hardEdge,
            children: [
              Positioned(
                left: 0,
                top: 0,
                child: _MosaicRow(tiles: _row1),
              ),
              Positioned(
                left: -59,
                top: 104,
                child: _MosaicRow(tiles: _row2),
              ),
              Positioned(
                left: 0,
                top: 208,
                child: _MosaicRow(tiles: _row3),
              ),
              Positioned(
                left: 58,
                top: 312,
                child: _MosaicRow(tiles: _row4),
              ),
              // Subtle bottom inset shadow matching Figma `5:10600`
              const Positioned.fill(
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        stops: [0.58, 1.0],
                        colors: [Colors.transparent, Color(0x40000000)],
                      ),
                    ),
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

class _TileSpec {
  const _TileSpec(this.assetPath, this.bgColor);

  final String assetPath;
  final Color bgColor;
}

class _MosaicRow extends StatelessWidget {
  const _MosaicRow({required this.tiles});

  final List<_TileSpec> tiles;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (int i = 0; i < tiles.length; i++) ...[
          if (i > 0) const SizedBox(width: 8),
          Container(
            width: 100,
            height: 100,
            decoration: BoxDecoration(
              color: tiles[i].bgColor,
              borderRadius: BorderRadius.circular(AppRadii.mosaicTile),
            ),
            clipBehavior: Clip.antiAlias,
            child: Image.asset(
              tiles[i].assetPath,
              fit: BoxFit.cover,
              cacheWidth: 300,
            ),
          ),
        ],
      ],
    );
  }
}
