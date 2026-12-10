import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Medidas para que la app se vea bien en una ventana ancha (web o
/// tablet). En el móvil no cambia nada.
///
/// El fondo y la barra de arriba siguen ocupando todo el ancho; solo el
/// contenido se queda centrado con un ancho máximo.
abstract final class Responsive {
  /// Ancho máximo del contenido de cada pantalla, márgenes incluidos.
  static const contentMaxWidth = 760.0;

  /// Ancho máximo de la barra de navegación de abajo.
  static const navMaxWidth = 560.0;

  /// [base] con el margen lateral que haga falta para centrar el contenido
  /// en [contentMaxWidth]. Para el `padding` de las listas: así la lista
  /// sigue ocupando todo el ancho y se puede hacer scroll desde cualquier
  /// punto de la ventana.
  static EdgeInsets padding(BuildContext context, EdgeInsets base) {
    final width = MediaQuery.sizeOf(context).width;
    final extra = math.max(0.0, (width - contentMaxWidth) / 2);
    return base.copyWith(left: base.left + extra, right: base.right + extra);
  }
}

/// Centra [child] arriba con un ancho máximo de
/// [Responsive.contentMaxWidth]. Para los cuerpos de pantalla que no son
/// una lista (pestañas, columnas…).
class ResponsiveBody extends StatelessWidget {
  const ResponsiveBody({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: Responsive.contentMaxWidth),
        child: child,
      ),
    );
  }
}

/// Centra en horizontal una barra fija de abajo (`bottomNavigationBar`) y
/// limita su ancho a [maxWidth]. Solo ocupa la altura de [child].
class ResponsiveBar extends StatelessWidget {
  const ResponsiveBar({
    super.key,
    required this.child,
    this.maxWidth = Responsive.contentMaxWidth,
  });

  final Widget child;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    return Center(
      heightFactor: 1,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: child,
      ),
    );
  }
}

/// Como `FloatingActionButtonLocation.endFloat`, pero en una ventana ancha
/// el botón se queda junto al borde derecho del contenido y no en la
/// esquina de la ventana.
class ContentEndFabLocation extends FloatingActionButtonLocation {
  const ContentEndFabLocation();

  @override
  Offset getOffset(ScaffoldPrelayoutGeometry scaffoldGeometry) {
    final offset = FloatingActionButtonLocation.endFloat.getOffset(
      scaffoldGeometry,
    );
    final extra = math.max(
      0.0,
      (scaffoldGeometry.scaffoldSize.width - Responsive.contentMaxWidth) / 2,
    );
    return Offset(offset.dx - extra, offset.dy);
  }
}
