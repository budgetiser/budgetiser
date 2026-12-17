import 'package:budgetiser/core/database/models/selectable.dart';
import 'package:material_ui/material_ui.dart';

class SelectableIcon extends StatelessWidget {
  /// Colored icon of a [selectable]
  const SelectableIcon(
    this.selectable, {
    this.size = 26.0,
    super.key,
  });
  final Selectable selectable;
  final double? size;

  @override
  Widget build(BuildContext context) {
    return Icon(
      selectable.icon,
      color: selectable.color,
      size: size,
      semanticLabel: '${selectable.runtimeType} ${selectable.name}',
    );
  }
}
