import 'package:flutter/material.dart';

import '../config/app_theme.dart';

class BrandMark extends StatelessWidget {
  final bool showName;
  final double iconSize;

  const BrandMark({super.key, this.showName = true, this.iconSize = 42});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: iconSize,
          height: iconSize,
          decoration: BoxDecoration(
            color: AppColors.coffee,
            borderRadius: BorderRadius.circular(iconSize * 0.3),
          ),
          child: Icon(
            Icons.local_cafe_rounded,
            color: AppColors.cream,
            size: iconSize * 0.52,
          ),
        ),
        if (showName) ...[
          SizedBox(width: iconSize * 0.26),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Seduh Coffee',
                style: TextStyle(
                  color: AppColors.darkBrown,
                  fontSize: iconSize * 0.42,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.6,
                ),
              ),
              Text(
                'Kopi dengan tenang',
                style: TextStyle(
                  color: AppColors.mocha,
                  fontSize: iconSize * 0.25,
                  letterSpacing: 0.2,
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }
}
