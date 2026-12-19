import 'package:flutter/widgets.dart';

import '../logic/activity_log.dart';

/// Nom d'un écran ou d'une fenêtre d'après le premier widget de l'appli qu'il contient : une
/// classe dont le nom finit par Screen, Dialog, Sheet ou Page. Rend null quand il n'y en a pas.
String? screenNameOf(Element pRoot) {
  String? rName;
  var vDepth = 0;
  void walk(Element pElement) {
    if (rName != null || vDepth > 12) {
      return;
    }
    final vType = pElement.widget.runtimeType.toString().replaceFirst(RegExp(r'^_+'), '');
    if (RegExp(r'^[A-Z]\w*(Screen|Dialog|Sheet|Page)$').hasMatch(vType) &&
        !const {
          'AlertDialog',
          'SimpleDialog',
          'Dialog',
          'BottomSheet',
          'DisplayFeatureSubScreen',
        }.contains(vType)) {
      rName = vType;

      return;
    }
    vDepth++;
    pElement.visitChildElements(walk);
    vDepth--;
  }

  pRoot.visitChildElements(walk);

  return rName;
}

/// Note dans le journal chaque écran ou fenêtre qui s'ouvre et se ferme, avec le temps passé
/// dessus, pour savoir ce que l'utilisateur faisait juste avant un problème. Seul le nom de la
/// classe est écrit : jamais le contenu de l'écran.
class TraceObserver extends NavigatorObserver {
  TraceObserver({DateTime Function()? clock}) : _clock = clock ?? DateTime.now;

  final DateTime Function() _clock;
  // Partagé : l'appli recrée son observateur à chaque changement de réglage
  static final _opened = <Route<dynamic>, ({String name, DateTime at})>{};

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    final vAt = _clock();
    // Le contenu de la route n'existe qu'après la première image
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final vContext = route is ModalRoute ? route.subtreeContext : null;
      final vName =
          (vContext == null ? null : screenNameOf(vContext as Element)) ??
          (route is PopupRoute ? 'fenêtre' : 'écran');
      _opened[route] = (name: vName, at: vAt);
      noteActivity('ecrans', 'Ouvert : $vName');
    });
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) => _closed(route);

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) => _closed(route);

  void _closed(Route<dynamic> pRoute) {
    final vOpen = _opened.remove(pRoute);
    if (vOpen != null) {
      noteActivity(
        'ecrans',
        'Fermé : ${vOpen.name} après ${_clock().difference(vOpen.at).inSeconds} s',
      );
    }
  }
}

/// Note quand l'appli passe au premier plan ou en arrière-plan.
class LifecycleTrace with WidgetsBindingObserver {
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    noteActivity('ecrans', 'Appli : ${state.name}');
  }
}
