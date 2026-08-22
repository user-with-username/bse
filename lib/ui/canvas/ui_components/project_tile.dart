import 'package:flutter/material.dart';

import 'base_container.dart';
import 'base_icon.dart';
import 'base_text.dart';

class ProjectTileComponent extends BaseContainer {
  ProjectTileComponent({
    required super.position,
    required super.size,
    required String titleText,
  }) : super(
         borderRadius: 12.0,
         children: [
           BaseIconComponent(
             position: Offset(
               position.dx + 16,
               position.dy + (size.height - 24) / 2,
             ),
             icon: Icons.folder_outlined,
             iconSize: 24,
           ),
           BaseText(
             position: Offset(
               position.dx + 52,
               position.dy + (size.height - 18) / 2,
             ),
             text: titleText,
             fontSize: 15,
             fontWeight: FontWeight.w500,
           ),
           BaseIconComponent(
             position: Offset(
               position.dx + size.width - 40,
               position.dy + (size.height - 24) / 2,
             ),
             icon: Icons.chevron_right_rounded,
             iconSize: 24,
           ),
         ],
       );
}
