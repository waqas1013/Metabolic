import 'dart:math' as math;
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
  late final FocusNode _repsFocusNode;
  late ExerciseInputMode _lastDetectedMode;

  @override
  void initState() {
    super.initState();
    _nameFocusNode = FocusNode();
    _weightFocusNode = FocusNode();
    _repsFocusNode = FocusNode();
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
    _repsFocusNode.dispose();
    super.dispose();
  }

  void _onNameChanged() {
    final newDetected = widget.row.detectedMode;
    if (newDetected != _lastDetectedMode) {
      final prev = _lastDetectedMode;
      _lastDetectedMode = newDetected;

      // Reset weighted override when switching categories cleanly
      if (newDetected == ExerciseInputMode.weighted ||
          newDetected == ExerciseInputMode.cardioDuration) {
        widget.row.forceWeighted = false;
      } else if (prev == ExerciseInputMode.weighted) {
        // Switched from weighted (or empty) to bodyweight/timed:
        // preserve weight ONLY if user already typed a non-zero weight manually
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

  InputDecoration _compactBoxDecoration(String hint) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(color: AppTheme.textMuted, fontSize: 12),
      filled: true,
      fillColor: AppTheme.surfaceLight.withValues(alpha: 0.55),
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: AppTheme.primary, width: 1.2),
      ),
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

    final String repsHint = switch (effectiveMode) {
      ExerciseInputMode.cardioDuration => 'Mins',
      ExerciseInputMode.timedHold => 'Sec',
      _ => 'Reps',
    };

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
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
      child: Row(
        children: [
          // Row number badge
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
          const SizedBox(width: 8),

          // Exercise Name with RawAutocomplete (zero listener leaks, no cursor jumps)
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final dropdownWidth = math.max(constraints.maxWidth, 230.0);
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
                    if (mode == ExerciseInputMode.cardioDuration) {
                      widget.row.weightController.clear();
                      widget.row.forceWeighted = false;
                      _lastDetectedMode = mode;
                      setState(() {});
                      WidgetsBinding.instance.addPostFrameCallback((_) {
                        if (mounted) _weightFocusNode.requestFocus();
                      });
                    } else if (mode != ExerciseInputMode.weighted) {
                      widget.row.weightController.clear();
                      widget.row.forceWeighted = false;
                      _lastDetectedMode = mode;
                      setState(() {});
                      WidgetsBinding.instance.addPostFrameCallback((_) {
                        if (mounted) _repsFocusNode.requestFocus();
                      });
                    } else {
                      WidgetsBinding.instance.addPostFrameCallback((_) {
                        if (mounted) _weightFocusNode.requestFocus();
                      });
                    }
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
                        final mode = widget.row.effectiveMode;
                        if (mode == ExerciseInputMode.weighted ||
                            mode == ExerciseInputMode.cardioDuration) {
                          _weightFocusNode.requestFocus();
                        } else {
                          _repsFocusNode.requestFocus();
                        }
                      },
                      style: const TextStyle(
                        color: AppTheme.textPrimary,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                      decoration: const InputDecoration(
                        hintText: 'Exercise',
                        hintStyle: TextStyle(color: AppTheme.textMuted),
                        filled: false,
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        isDense: true,
                        contentPadding: EdgeInsets.symmetric(vertical: 8),
                      ),
                    );
                  },
                  optionsViewBuilder: (context, onSelected, options) {
                    return Align(
                      alignment: Alignment.topLeft,
                      child: Material(
                        color: Colors.transparent,
                        child: Container(
                          width: dropdownWidth,
                          constraints: const BoxConstraints(maxHeight: 200),
                          margin: const EdgeInsets.only(top: 4),
                          decoration: BoxDecoration(
                            color: AppTheme.surface,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: AppTheme.border),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.25),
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

          const SizedBox(width: 6),

          // Adaptive Middle Controls:
          // - Bodyweight / Timed Hold: sleek "BW +" pill (tap to add external weight if desired)
          // - Cardio Duration (Incline Treadmill Walk): sleek "Min" badge (no weight)
          // - Weighted: Weight input + kg/lbs dropdown (plus tiny BW revert if overridden)
          if (effectiveMode == ExerciseInputMode.bodyweight ||
              effectiveMode == ExerciseInputMode.timedHold) ...[
            Tooltip(
              message: 'Bodyweight selected — tap to add extra weight',
              child: GestureDetector(
                onTap: _enableWeightedMode,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                  decoration: BoxDecoration(
                    color: AppTheme.primary.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(8),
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
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      SizedBox(width: 2),
                      Icon(Icons.add, color: AppTheme.primary, size: 12),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(width: 6),
          ] else if (effectiveMode == ExerciseInputMode.cardioDuration) ...[
            SizedBox(
              width: 48,
              child: TextField(
                controller: widget.row.weightController,
                focusNode: _weightFocusNode,
                textAlign: TextAlign.center,
                textInputAction: TextInputAction.next,
                onSubmitted: (_) => _repsFocusNode.requestFocus(),
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                style: const TextStyle(
                  color: AppTheme.textPrimary,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
                decoration: _compactBoxDecoration('Incl'),
              ),
            ),
            const SizedBox(width: 4),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
              decoration: BoxDecoration(
                color: AppTheme.secondary.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: AppTheme.secondary.withValues(alpha: 0.35),
                ),
              ),
              child: const Text(
                '%',
                style: TextStyle(
                  color: AppTheme.secondary,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            const SizedBox(width: 6),
          ] else ...[
            if (canRevertToBw) ...[
              Tooltip(
                message: 'Switch back to Bodyweight',
                child: GestureDetector(
                  onTap: _revertToBodyweightMode,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 6),
                    decoration: BoxDecoration(
                      color: AppTheme.surfaceLight,
                      borderRadius: BorderRadius.circular(6),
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
            SizedBox(
              width: 50,
              child: TextField(
                controller: widget.row.weightController,
                focusNode: _weightFocusNode,
                textAlign: TextAlign.center,
                textInputAction: TextInputAction.next,
                onSubmitted: (_) => _repsFocusNode.requestFocus(),
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                style: const TextStyle(
                  color: AppTheme.textPrimary,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
                decoration: _compactBoxDecoration('Wt'),
              ),
            ),
            const SizedBox(width: 4),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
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
            const SizedBox(width: 6),
          ],

          // Reps / Sec / Mins field
          SizedBox(
            width: effectiveMode == ExerciseInputMode.weighted ? 46 : 56,
            child: TextField(
              controller: widget.row.repsController,
              focusNode: _repsFocusNode,
              textAlign: TextAlign.center,
              keyboardType: TextInputType.number,
              style: const TextStyle(
                color: AppTheme.textPrimary,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
              decoration: _compactBoxDecoration(repsHint),
            ),
          ),
          const SizedBox(width: 6),

          // Remove button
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
    );
  }
}
