import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'tokens.dart';

enum FormaSymbol {
  home,
  workouts,
  nutrition,
  progress,
  profile,
  back,
  previous,
  next,
  search,
  filter,
  clear,
  play,
  pause,
  plus,
  minus,
  more,
  favorite,
  edit,
  library,
  list,
  moon,
  trash,
  reorder,
  water,
  calendar,
  microphone,
  photo,
  camera,
  expand,
  collapse,
  compose,
  history,
  arrowUp,
  arrowDown,
  down,
  stop,
  hourglass,
  checklist,
  info,
  radar,
  trophy,
  body,
  scale,
  settings,
  target,
  sparkle,
  check,
  clipboard,
  sound,
  vibration,
  bell,
}

class FormaIcon extends StatelessWidget {
  const FormaIcon(
    this.symbol, {
    this.filled = false,
    this.color,
    this.size = 22,
    super.key,
  });
  final FormaSymbol symbol;
  final bool filled;
  final Color? color;
  final double size;

  String get asset {
    if (symbol == FormaSymbol.favorite && filled) {
      return 'assets/icons/bold/heart.svg';
    }
    const navbar = {
      FormaSymbol.home: 'home_angle',
      FormaSymbol.workouts: 'dumbbell_large',
      FormaSymbol.nutrition: 'chef_hat_minimalistic',
      FormaSymbol.progress: 'pie_chart_2',
    };
    if (navbar.containsKey(symbol)) {
      return 'assets/icons/navbar/${filled ? 'bold' : 'linear'}/${navbar[symbol]}.svg';
    }
    const linear = {
      FormaSymbol.microphone: 'microphone_2',
      FormaSymbol.photo: 'gallery_add',
      FormaSymbol.camera: 'camera_minimalistic',
      FormaSymbol.expand: 'full_screen',
      FormaSymbol.collapse: 'quit_full_screen',
      FormaSymbol.compose: 'pen_new_square',
      FormaSymbol.history: 'history',
      FormaSymbol.arrowUp: 'arrow_up',
      FormaSymbol.arrowDown: 'arrow_down',
      FormaSymbol.down: 'alt_arrow_down',
      FormaSymbol.stop: 'stop',
      FormaSymbol.hourglass: 'hourglass_line',
      FormaSymbol.checklist: 'checklist_minimalistic',
      FormaSymbol.info: 'info_circle',
      FormaSymbol.radar: 'radar',
      FormaSymbol.trophy: 'cup_star',
      FormaSymbol.body: 'body',
      FormaSymbol.scale: 'scale',
      FormaSymbol.settings: 'tuning_2',
      FormaSymbol.target: 'target',
      FormaSymbol.sparkle: 'stars_minimalistic',
      FormaSymbol.check: 'check_circle',
      FormaSymbol.clipboard: 'copy',
      FormaSymbol.sound: 'soundwave',
      FormaSymbol.vibration: 'smartphone_vibration',
      FormaSymbol.bell: 'bell',
      FormaSymbol.water: 'waterdrops',
      FormaSymbol.calendar: 'calendar',
      FormaSymbol.trash: 'trash_bin_minimalistic',
      FormaSymbol.reorder: 'reorder',
      FormaSymbol.edit: 'pen',
      FormaSymbol.library: 'folder',
      FormaSymbol.list: 'list',
      FormaSymbol.moon: 'moon',
      FormaSymbol.plus: 'add_circle',
      FormaSymbol.minus: 'minus_circle',
      FormaSymbol.more: 'menu_dots',
      FormaSymbol.favorite: 'heart',
      FormaSymbol.profile: 'user_rounded',
      FormaSymbol.search: 'magnifer',
      FormaSymbol.filter: 'filter',
      FormaSymbol.clear: 'close_circle',
      FormaSymbol.play: 'play_circle',
      FormaSymbol.pause: 'pause_circle',
      FormaSymbol.back: 'arrow_left',
      FormaSymbol.previous: 'alt_arrow_left',
      FormaSymbol.next: 'alt_arrow_right',
    };
    return 'assets/icons/linear/${linear[symbol]}.svg';
  }

  @override
  Widget build(BuildContext context) => SvgPicture.asset(
    asset,
    width: size,
    height: size,
    excludeFromSemantics: true,
    colorFilter: ColorFilter.mode(
      color ?? FormaPalette.of(context).secondary,
      BlendMode.srcIn,
    ),
  );
}
