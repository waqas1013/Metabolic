import 'package:flutter/material.dart';
import 'package:metabolic/models/exercise_form_row.dart';
import 'package:metabolic/theme/app_theme.dart';
import 'package:metabolic/utils/exercise_catalog.dart';

class ExerciseInputCard extends StatefulWidget {
  final int index;
  final ExerciseFormRow row;
  final VoidCallback onRemove;
  final List<String> suggestions;

  const ExerciseInputCard({
    super.key,
    required this.index,
    required this.row,
    required this.onRemove,
    required this.suggestions,
  });

  @override
  State<ExerciseInputCard> createState() => _ExerciseInputCardState();
}

class _ExerciseInputCardState extends State<ExerciseInputCard> {
  late final FocusNode _nameFocusNode;
  late final FocusNode _weightFocusNode;
  late final FocusNode _setsFocusNode;
  late final FocusNode _repsFocusNode;
  late final FocusNode _durationFocusNode;
  late ExerciseInputMode _lastDetectedMode;

  @override
  void initState() {
    super.initState();
    _nameFocusNode = FocusNode();
    _weightFocusNode = FocusNode();
    _setsFocusNode = FocusNode();
    _repsFocusNode = FocusNode();
    _durationFocusNode = FocusNode();
    _lastDetectedMode = widget.row.detectedMode;
    widget.row.nameController.addListener(_onNameChanged);
  }

  @override
  void didUpdateWidget(covariant ExerciseInputCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.row.nameController != widget.row.nameController) {
      oldWidget.row.nameController.removeListener(_onNameChanged);
      widget.row.nameController.addListener(_onNameChanged);
      _lastDetectedMode = widget.row.detectedMode;
    }
  }

  @override
  void dispose() {
    widget.row.nameController.removeListener(_onNameChanged);
    _nameFocusNode.dispose();
    _weightFocusNode.dispose();
    _setsFocusNode.dispose();
    _repsFocusNode.dispose();
    _durationFocusNode.dispose();
    super.dispose();
  }

  void _onNameChanged() {
    final newDetected = widget.row.detectedMode;
    if (newDetected != _lastDetectedMode) {
      final prev = _lastDetectedMode;
      _lastDetectedMode = newDetected;

      if (newDetected == ExerciseInputMode.weighted ||
          newDetected == ExerciseInputMode.weightedDuration ||
          newDetected == ExerciseInputMode.cardioDuration) {
        widget.row.forceWeighted = false;
      } else if (prev == ExerciseInputMode.weighted ||
          prev == ExerciseInputMode.weightedDuration) {
        final enteredWeight = double.tryParse(
              widget.row.weightController.text.trim().replaceAll(',', '.'),
            ) ??
            0;
        if (enteredWeight <= 0) {
          widget.row.weightController.clear();
          widget.row.forceWeighted = false;
        } else {
          widget.row.forceWeighted = true;
        }
      }

      if (mounted) setState(() {});
    }
  }

  void _focusAfterName(ExerciseInputMode mode) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      switch (mode) {
        case ExerciseInputMode.weighted:
        case ExerciseInputMode.weightedDuration:
        case ExerciseInputMode.cardioDuration:
          _weightFocusNode.requestFocus();
          break;
        case ExerciseInputMode.bodyweight:
        case ExerciseInputMode.timedHold:
          _setsFocusNode.requestFocus();
          break;
      }
    });
  }

  void _enableWeightedMode() {
    setState(() {
      widget.row.forceWeighted = true;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _weightFocusNode.requestFocus();
    });
  }

  void _revertToBodyweightMode() {
    setState(() {
      widget.row.weightController.clear();
      widget.row.forceWeighted = false;
    });
  }

  Widget _fieldLabel(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4, left: 2),
      child: Text(
        text,
        style: const TextStyle(
          color: AppTheme.textMuted,
          fontSize: 10,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.4,
        ),
      ),
    );
  }

  InputDecoration _compactBoxDecoration(String hint) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(color: AppTheme.textMuted, fontSize: 12),
      filled: true,
      fillColor: AppTheme.surfaceLight.withValues(alpha: 0.55),
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(vertical: 9, horizontal: 8),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: AppTheme.primary, width: 1.2),
      ),
    );
  }

  Widget _buildWeightInput({required bool canRevertToBw, required VoidCallback onNext}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _fieldLabel('WEIGHT'),
        Row(
          children: [
            if (canRevertToBw) ...[
              Tooltip(
                message: 'Switch back to Bodyweight',
                child: GestureDetector(
                  onTap: _revertToBodyweightMode,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
                    decoration: BoxDecoration(
                      color: AppTheme.surfaceLight,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: AppTheme.border),
                    ),
                    child: const Text(
                      'BW',
                      style: TextStyle(
                        color: AppTheme.textSecondary,
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 4),
            ],
            Expanded(
              child: TextField(
                controller: widget.row.weightController,
                focusNode: _weightFocusNode,
                textAlign: TextAlign.center,
                textInputAction: TextInputAction.next,
                onSubmitted: (_) => onNext(),
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                style: const TextStyle(
                  color: AppTheme.textPrimary,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
                decoration: _compactBoxDecoration('0'),
              ),
            ),
            const SizedBox(width: 4),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 5),
              decoration: BoxDecoration(
                color: AppTheme.surfaceLight,
                borderRadius: BorderRadius.circular(8),
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  value: ExerciseCatalog.sanitizeWeightedUnit(widget.row.unit),
                  dropdownColor: AppTheme.surface,
                  style: const TextStyle(
                    color: AppTheme.textPrimary,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                  icon: const Icon(
                    Icons.arrow_drop_down,
                    color: AppTheme.textMuted,
                    size: 14,
                  ),
                  isDense: true,
                  items: const [
                    DropdownMenuItem(value: 'kg', child: Text('kg')),
                    DropdownMenuItem(value: 'lbs', child: Text('lbs')),
                  ],
                  onChanged: (v) {
                    setState(() {
                      widget.row.unit = ExerciseCatalog.sanitizeWeightedUnit(v ?? 'kg');
                    });
                  },
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildBodyweightBadge() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _fieldLabel('LOAD'),
        Tooltip(
          message: 'Bodyweight selected — tap to add extra weight',
          child: GestureDetector(
            onTap: _enableWeightedMode,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              decoration: BoxDecoration(
                color: AppTheme.primary.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: AppTheme.primary.withValues(alpha: 0.4),
                ),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'BW',
                    style: TextStyle(
                      color: AppTheme.primary,
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  SizedBox(width: 3),
                  Icon(Icons.add, color: AppTheme.primary, size: 13),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSetsInput({required VoidCallback onNext}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _fieldLabel('SETS'),
        TextField(
          controller: widget.row.setsController,
          focusNode: _setsFocusNode,
          textAlign: TextAlign.center,
          textInputAction: TextInputAction.next,
          onSubmitted: (_) => onNext(),
          keyboardType: TextInputType.number,
          style: const TextStyle(
            color: AppTheme.textPrimary,
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
          decoration: _compactBoxDecoration('3'),
        ),
      ],
    );
  }

  Widget _buildRepsInput() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _fieldLabel('REPS'),
        TextField(
          controller: widget.row.repsController,
          focusNode: _repsFocusNode,
          textAlign: TextAlign.center,
          keyboardType: TextInputType.number,
          style: const TextStyle(
            color: AppTheme.textPrimary,
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
          decoration: _compactBoxDecoration('10'),
        ),
      ],
    );
  }

  Widget _buildDurationInput({required String label, required String hint}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _fieldLabel(label),
        TextField(
          controller: widget.row.durationController,
          focusNode: _durationFocusNode,
          textAlign: TextAlign.center,
          keyboardType: TextInputType.number,
          style: const TextStyle(
            color: AppTheme.textPrimary,
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
          decoration: _compactBoxDecoration(hint),
        ),
      ],
    );
  }

  Widget _buildBottomMetrics(ExerciseInputMode effectiveMode, bool canRevertToBw) {
    if (effectiveMode == ExerciseInputMode.cardioDuration) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _fieldLabel('INCLINE'),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: widget.row.weightController,
                        focusNode: _weightFocusNode,
                        textAlign: TextAlign.center,
                        textInputAction: TextInputAction.next,
                        onSubmitted: (_) => _durationFocusNode.requestFocus(),
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        style: const TextStyle(
                          color: AppTheme.textPrimary,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                        decoration: _compactBoxDecoration('5'),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 9),
                      decoration: BoxDecoration(
                        color: AppTheme.secondary.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: AppTheme.secondary.withValues(alpha: 0.35),
                        ),
                      ),
                      child: const Text(
                        '%',
                        style: TextStyle(
                          color: AppTheme.secondary,
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _fieldLabel('DURATION'),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: widget.row.durationController,
                        focusNode: _durationFocusNode,
                        textAlign: TextAlign.center,
                        keyboardType: TextInputType.number,
                        style: const TextStyle(
                          color: AppTheme.textPrimary,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                        decoration: _compactBoxDecoration('20'),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 9),
                      decoration: BoxDecoration(
                        color: AppTheme.surfaceLight,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Text(
                        'min',
                        style: TextStyle(
                          color: AppTheme.textSecondary,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      );
    }

    final isTimed = effectiveMode == ExerciseInputMode.weightedDuration ||
        effectiveMode == ExerciseInputMode.timedHold;
    final isBodyweight = effectiveMode == ExerciseInputMode.bodyweight ||
        effectiveMode == ExerciseInputMode.timedHold;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        if (isBodyweight)
          _buildBodyweightBadge()
        else
          Expanded(
            flex: 5,
            child: _buildWeightInput(
              canRevertToBw: canRevertToBw,
              onNext: () => _setsFocusNode.requestFocus(),
            ),
          ),
        const SizedBox(width: 10),
        Expanded(
          flex: 3,
          child: _buildSetsInput(
            onNext: () => isTimed
                ? _durationFocusNode.requestFocus()
                : _repsFocusNode.requestFocus(),
          ),
        ),
        const Padding(
          padding: EdgeInsets.only(left: 5, right: 5, bottom: 9),
          child: Text(
            '×',
            style: TextStyle(
              color: AppTheme.textMuted,
              fontSize: 14,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        Expanded(
          flex: 3,
          child: isTimed
              ? _buildDurationInput(label: 'SEC', hint: '45')
              : _buildRepsInput(),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final detectedMode = widget.row.detectedMode;
    final effectiveMode = widget.row.effectiveMode;
    final canRevertToBw =
        (detectedMode == ExerciseInputMode.bodyweight ||
            detectedMode == ExerciseInputMode.timedHold) &&
        widget.row.forceWeighted;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.14),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top Row: Index Badge + Full-width Exercise Name Autocomplete + Remove button
          Row(
            children: [
              Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  gradient: AppTheme.primaryGradient,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Center(
                  child: Text(
                    '${widget.index + 1}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: 11,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    return RawAutocomplete<String>(
                      textEditingController: widget.row.nameController,
                      focusNode: _nameFocusNode,
                      optionsBuilder: (TextEditingValue textEditingValue) {
                        final query = textEditingValue.text.trim().toLowerCase();
                        if (query.isEmpty) {
                          return const Iterable<String>.empty();
                        }
                        return widget.suggestions.where(
                          (option) => option.toLowerCase().contains(query),
                        );
                      },
                      onSelected: (String selection) {
                        final mode = ExerciseCatalog.classify(selection);
                        if (mode != ExerciseInputMode.weighted &&
                            mode != ExerciseInputMode.weightedDuration) {
                          widget.row.weightController.clear();
                          widget.row.forceWeighted = false;
                        }
                        _lastDetectedMode = mode;
                        setState(() {});
                        _focusAfterName(mode);
                      },
                      fieldViewBuilder: (
                        BuildContext context,
                        TextEditingController controller,
                        FocusNode focusNode,
                        VoidCallback onFieldSubmitted,
                      ) {
                        return TextField(
                          controller: controller,
                          focusNode: focusNode,
                          textInputAction: TextInputAction.next,
                          onSubmitted: (_) {
                            onFieldSubmitted();
                            _focusAfterName(widget.row.effectiveMode);
                          },
                          style: const TextStyle(
                            color: AppTheme.textPrimary,
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                          decoration: const InputDecoration(
                            hintText: 'Exercise name...',
                            hintStyle: TextStyle(color: AppTheme.textMuted),
                            filled: false,
                            border: InputBorder.none,
                            enabledBorder: InputBorder.none,
                            focusedBorder: InputBorder.none,
                            isDense: true,
                            contentPadding: EdgeInsets.symmetric(vertical: 6),
                          ),
                        );
                      },
                      optionsViewBuilder: (context, onSelected, options) {
                        return Align(
                          alignment: Alignment.topLeft,
                          child: Material(
                            color: Colors.transparent,
                            child: Container(
                              width: constraints.maxWidth,
                              constraints: const BoxConstraints(maxHeight: 200),
                              margin: const EdgeInsets.only(top: 4),
                              decoration: BoxDecoration(
                                color: AppTheme.surface,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: AppTheme.border),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.28),
                                    blurRadius: 14,
                                    offset: const Offset(0, 6),
                                  ),
                                ],
                              ),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(12),
                                child: ListView.builder(
                                  padding: EdgeInsets.zero,
                                  shrinkWrap: true,
                                  itemCount: options.length,
                                  itemBuilder: (BuildContext context, int idx) {
                                    final option = options.elementAt(idx);
                                    final optMode = ExerciseCatalog.classify(option);
                                    final tag = switch (optMode) {
                                      ExerciseInputMode.bodyweight => 'BW',
                                      ExerciseInputMode.timedHold => 'BW · Sec',
                                      ExerciseInputMode.weightedDuration => 'Wt · Sec',
                                      ExerciseInputMode.cardioDuration => 'Incl · Min',
                                      ExerciseInputMode.weighted => null,
                                    };
                                    return InkWell(
                                      onTap: () => onSelected(option),
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 12,
                                          vertical: 10,
                                        ),
                                        decoration: BoxDecoration(
                                          border: Border(
                                            bottom: BorderSide(
                                              color: idx < options.length - 1
                                                  ? AppTheme.border.withValues(alpha: 0.5)
                                                  : Colors.transparent,
                                            ),
                                          ),
                                        ),
                                        child: Row(
                                          children: [
                                            Expanded(
                                              child: Text(
                                                option,
                                                style: const TextStyle(
                                                  color: AppTheme.textPrimary,
                                                  fontSize: 13,
                                                ),
                                              ),
                                            ),
                                            if (tag != null) ...[
                                              const SizedBox(width: 8),
                                              Container(
                                                padding: const EdgeInsets.symmetric(
                                                  horizontal: 6,
                                                  vertical: 2,
                                                ),
                                                decoration: BoxDecoration(
                                                  color: AppTheme.primary.withValues(alpha: 0.16),
                                                  borderRadius: BorderRadius.circular(6),
                                                ),
                                                child: Text(
                                                  tag,
                                                  style: const TextStyle(
                                                    color: AppTheme.primary,
                                                    fontSize: 10,
                                                    fontWeight: FontWeight.w700,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ],
                                        ),
                                      ),
                                    );
                                  },
                                ),
                              ),
                            ),
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
              const SizedBox(width: 8),
              GestureDetector(
                onTap: widget.onRemove,
                child: Container(
                  width: 24,
                  height: 24,
                  decoration: BoxDecoration(
                    color: AppTheme.error.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(Icons.close, color: AppTheme.error, size: 14),
                ),
              ),
            ],
          ),

          const SizedBox(height: 8),
          Divider(color: AppTheme.border.withValues(alpha: 0.5), height: 1),
          const SizedBox(height: 10),

          // Bottom Row: Clean labeled fields adapted to exercise mode
          _buildBottomMetrics(effectiveMode, canRevertToBw),
        ],
      ),
    );
  }
}
