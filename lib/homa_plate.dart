import 'package:flutter/material.dart';
import 'package:iran_plate/iran_plate.dart';
import 'package:plate_core/plate_core.dart';

import 'app_utils.dart';

/// Everything about how the app's plate looks lives here.
abstract final class HomaPlate {
  static final PlateSpec spec = IranPlates.civil;

  /// The blue I.R. IRAN strip, recoloured gold to match the app.
  static const PlateCountry country = PlateCountry(
    code: 'ir',
    captionLines: ['I.R.', 'IRAN'],
    panelColor: AppTheme.gold,
    panelTextColor: Colors.black,
    flagAspectRatio: 7 / 4,
    flag: SvgPlateAsset('assets/flags/Flag_of_Iran.svg', package: 'iran_plate'),
  );

  /// Faint sample shown in empty slots.
  static const List<String?> hints = ['12', 'ب', '345', '67'];

  /// Width ÷ height of the civil plate.
  static const double aspect = 520 / 110;

  static const Duration _step = Duration(milliseconds: 30);
  static final Map<PlatePartId, Duration> _inDelays = PlateStagger.sequence(spec, step: _step);
  static final Map<PlatePartId, Duration> _outDelays = PlateStagger.sequence(spec, step: _step, reverse: true);

  /// How long a plate takes to animate out; wait this long before removing it.
  static final Duration leaveTime =
      plateCueLength(const PlateAnimationStyle(), PlatePartId.allOf(spec), _outDelays);

  /// A controller holding [text] (stored as e.g. «۱۲ ب ۳۴۵ ۶۷»); read it back with `.text()`.
  static PlateController controllerFor(String? text) {
    final c = (text == null || text.trim().isEmpty) ? PlateController(spec: spec) : PlateController.fromText(spec, text);
    c.hints.value = hints;
    return c;
  }
}

/// Editable plate for forms. Set [shown] to false to animate it out.
class HomaPlateField extends StatelessWidget {
  const HomaPlateField({super.key, required this.controller, this.shown = true});

  final PlateController controller;
  final bool shown;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Padding(
          padding: EdgeInsets.only(bottom: 8, right: 4),
          child: Row(children: [
            Icon(Icons.directions_car, color: AppTheme.gold, size: 20),
            SizedBox(width: 8),
            Text('شماره پلاک *', style: TextStyle(color: AppTheme.textGrey)),
          ]),
        ),
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: AppTheme.backgroundBlack,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppTheme.gold),
          ),
          child: AspectRatio(
            aspectRatio: HomaPlate.aspect,
            child: _AnimatedPlate(controller: controller, mode: PlateMode.input, shown: shown),
          ),
        ),
      ],
    );
  }
}

/// Read-only plate for lists. Set [shown] to false to animate it out.
class HomaPlateView extends StatefulWidget {
  const HomaPlateView({super.key, required this.text, this.width = 200, this.shown = true});

  final String? text;
  final double width;
  final bool shown;

  @override
  State<HomaPlateView> createState() => _HomaPlateViewState();
}

class _HomaPlateViewState extends State<HomaPlateView> {
  late PlateController _controller = HomaPlate.controllerFor(widget.text);

  @override
  void didUpdateWidget(HomaPlateView old) {
    super.didUpdateWidget(old);
    if (old.text != widget.text) {
      _controller.dispose();
      _controller = HomaPlate.controllerFor(widget.text);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: widget.width,
      height: widget.width / HomaPlate.aspect,
      child: IgnorePointer(
        child: _AnimatedPlate(controller: _controller, mode: PlateMode.display, shown: widget.shown),
      ),
    );
  }
}

/// The plate itself: builds itself up part by part when it appears, and takes
/// itself apart when [shown] turns false.
class _AnimatedPlate extends StatefulWidget {
  const _AnimatedPlate({required this.controller, required this.mode, required this.shown});

  final PlateController controller;
  final PlateMode mode;
  final bool shown;

  @override
  State<_AnimatedPlate> createState() => _AnimatedPlateState();
}

class _AnimatedPlateState extends State<_AnimatedPlate> {
  final _animation = PlateAnimationController();

  @override
  void initState() {
    super.initState();
    _cue();
  }

  @override
  void didUpdateWidget(_AnimatedPlate old) {
    super.didUpdateWidget(old);
    if (old.shown != widget.shown) _cue();
  }

  void _cue() => widget.shown
      ? _animation.comeInAll(delays: HomaPlate._inDelays)
      : _animation.goOutAll(delays: HomaPlate._outDelays);

  @override
  void dispose() {
    _animation.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PlateCanvas(
      spec: HomaPlate.spec,
      country: HomaPlate.country,
      mode: widget.mode,
      controller: widget.controller,
      animation: _animation,
      onChooseCharacter: (alphabet) => showDialog<String>(
        context: context,
        builder: (_) => _LetterPicker(alphabet: alphabet),
      ),
    );
  }
}

/// Gold letter picker, opened when the letter slot is tapped on a phone.
class _LetterPicker extends StatelessWidget {
  const _LetterPicker({required this.alphabet});

  final PlateAlphabet alphabet;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppTheme.cardBlack,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: AppTheme.gold),
      ),
      title: const Text('حرف پلاک', textAlign: TextAlign.center, style: TextStyle(color: AppTheme.gold, fontWeight: FontWeight.bold)),
      content: SizedBox(
        width: 320,
        child: Wrap(
          alignment: WrapAlignment.center,
          spacing: 8,
          runSpacing: 8,
          textDirection: TextDirection.rtl,
          children: [
            for (final ch in alphabet.characters)
              InkWell(
                borderRadius: BorderRadius.circular(10),
                onTap: () => Navigator.pop(context, ch),
                child: Container(
                  width: 48,
                  height: 48,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: AppTheme.backgroundBlack,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppTheme.gold.withValues(alpha: 0.5)),
                  ),
                  child: Text(alphabet.render(ch), style: const TextStyle(color: AppTheme.textWhite, fontSize: 20, fontWeight: FontWeight.bold)),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
