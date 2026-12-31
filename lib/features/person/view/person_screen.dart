import 'package:material_ui/material_ui.dart';

import '../../../application/family/person_profile.dart';
import '../../../domain/family/family_tree.dart';
import '../../../domain/family/partial_date.dart';
import '../../../domain/family/person.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/design/app_design.dart';
import '../../../shared/formatters/partial_date_label.dart';
import '../../../shared/widgets/person_avatar.dart';
import '../state/person_controller.dart';
import '../widgets/person_breastfeeding_section.dart';
import '../widgets/person_merge_section.dart';
import '../widgets/person_union_section.dart';

/// Person profile and partial-date editor for one pinned person identity.
///
/// The sheet never resolves people by display name and never redirects an edit
/// when the pinned person or tree disappears. Saving validates the display
/// name, partial birth/death dates (calendar, precision, approximation and
/// retained raw wording) and definite date contradictions, then reports one
/// immutable tree revision to [onTreeChanged]. Sex stays unknown unless the
/// user explicitly selects it; it is never inferred from the name. The photo
/// control only offers a synthetic placeholder, never a real family photo.
class PersonProfileScreen extends StatefulWidget {
  const PersonProfileScreen({
    super.key,
    required this.initialTree,
    required this.personId,
    required this.readLatestTree,
    required this.onTreeChanged,
    this.onClose,
  });

  /// Tree snapshot when the profile was opened.
  final FamilyTree initialTree;

  /// Pinned person identity being edited.
  final PersonId personId;

  /// Reads the current stored tree before each save. Returning `null` rejects
  /// the edit with `treeMismatch` instead of redirecting it.
  final FamilyTree? Function() readLatestTree;

  /// Called with each accepted immutable edit so the app can persist it.
  final ValueChanged<FamilyTree> onTreeChanged;

  /// Optional explicit close callback for hosts outside a modal route.
  final VoidCallback? onClose;

  @override
  State<PersonProfileScreen> createState() => _PersonProfileScreenState();
}

class _PersonProfileScreenState extends State<PersonProfileScreen> {
  late PersonProfileController _controller;

  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _birthYearController = TextEditingController();
  final TextEditingController _birthMonthController = TextEditingController();
  final TextEditingController _birthDayController = TextEditingController();
  final TextEditingController _birthRawController = TextEditingController();
  final TextEditingController _deathYearController = TextEditingController();
  final TextEditingController _deathMonthController = TextEditingController();
  final TextEditingController _deathDayController = TextEditingController();
  final TextEditingController _deathRawController = TextEditingController();
  final TextEditingController _birthPlaceController = TextEditingController();
  final TextEditingController _deathPlaceController = TextEditingController();
  final TextEditingController _occupationController = TextEditingController();
  final TextEditingController _educationController = TextEditingController();
  final TextEditingController _residenceController = TextEditingController();
  final TextEditingController _bioController = TextEditingController();
  final TextEditingController _notesController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _controller = PersonProfileController(
      tree: widget.initialTree,
      personId: widget.personId,
    );
    _controller.addListener(_onControllerChanged);
    _syncTextControllers();
  }

  @override
  void didUpdateWidget(covariant PersonProfileScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialTree.id != widget.initialTree.id ||
        oldWidget.personId != widget.personId) {
      _controller.removeListener(_onControllerChanged);
      _controller.dispose();
      _controller = PersonProfileController(
        tree: widget.initialTree,
        personId: widget.personId,
      );
      _controller.addListener(_onControllerChanged);
      _syncTextControllers();
    }
  }

  void _onControllerChanged() {
    if (mounted) {
      setState(() {});
    }
  }

  void _syncTextControllers() {
    final PersonProfileDraft draft = _controller.draft;
    _nameController.text = draft.displayName;
    _birthYearController.text = draft.birthDate.year;
    _birthMonthController.text = draft.birthDate.month;
    _birthDayController.text = draft.birthDate.day;
    _birthRawController.text = draft.birthDate.rawValue;
    _deathYearController.text = draft.deathDate.year;
    _deathMonthController.text = draft.deathDate.month;
    _deathDayController.text = draft.deathDate.day;
    _deathRawController.text = draft.deathDate.rawValue;
    _birthPlaceController.text = draft.birthPlace;
    _deathPlaceController.text = draft.deathPlace;
    _occupationController.text = draft.occupation;
    _educationController.text = draft.education;
    _residenceController.text = draft.residence;
    _bioController.text = draft.bio;
    _notesController.text = draft.notes;
  }

  @override
  void dispose() {
    _controller.removeListener(_onControllerChanged);
    _controller.dispose();
    _nameController.dispose();
    _birthYearController.dispose();
    _birthMonthController.dispose();
    _birthDayController.dispose();
    _birthRawController.dispose();
    _deathYearController.dispose();
    _deathMonthController.dispose();
    _deathDayController.dispose();
    _deathRawController.dispose();
    _birthPlaceController.dispose();
    _deathPlaceController.dispose();
    _occupationController.dispose();
    _educationController.dispose();
    _residenceController.dispose();
    _bioController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  void _close() {
    if (widget.onClose != null) {
      widget.onClose!();
      return;
    }
    Navigator.of(context).maybePop();
  }

  void _save() {
    final PersonProfileSaveResult result = _controller.save(
      latestTree: widget.readLatestTree(),
    );
    if (result is PersonProfileSaved) {
      widget.onTreeChanged(result.tree);
    }
  }

  void _delete() {
    final FamilyTree? latest = widget.readLatestTree();
    if (latest == null || !latest.hasPerson(widget.personId)) {
      return;
    }
    final FamilyTreeChange change = latest.tryRemovePerson(widget.personId);
    if (change is FamilyTreeChanged) {
      widget.onTreeChanged(change.tree);
      _close();
    }
  }

  String _problemLabel(AppLocalizations l10n, PersonProfileProblem problem) {
    return switch (problem.code) {
      PersonProfileProblemCode.treeMismatch => l10n.personErrorTreeMismatch,
      PersonProfileProblemCode.personMissing => l10n.personErrorPersonMissing,
      PersonProfileProblemCode.nameRequired => l10n.personErrorNameRequired,
      PersonProfileProblemCode.birthRawRequired =>
        l10n.personErrorBirthRawRequired,
      PersonProfileProblemCode.birthYearRequired =>
        l10n.personErrorBirthYearRequired,
      PersonProfileProblemCode.birthYearInvalid =>
        l10n.personErrorBirthYearInvalid,
      PersonProfileProblemCode.birthMonthRequired =>
        l10n.personErrorBirthMonthRequired,
      PersonProfileProblemCode.birthMonthInvalid =>
        l10n.personErrorBirthMonthInvalid,
      PersonProfileProblemCode.birthDayRequired =>
        l10n.personErrorBirthDayRequired,
      PersonProfileProblemCode.birthDayInvalid =>
        l10n.personErrorBirthDayInvalid,
      PersonProfileProblemCode.deathRawRequired =>
        l10n.personErrorDeathRawRequired,
      PersonProfileProblemCode.deathYearRequired =>
        l10n.personErrorDeathYearRequired,
      PersonProfileProblemCode.deathYearInvalid =>
        l10n.personErrorDeathYearInvalid,
      PersonProfileProblemCode.deathMonthRequired =>
        l10n.personErrorDeathMonthRequired,
      PersonProfileProblemCode.deathMonthInvalid =>
        l10n.personErrorDeathMonthInvalid,
      PersonProfileProblemCode.deathDayRequired =>
        l10n.personErrorDeathDayRequired,
      PersonProfileProblemCode.deathDayInvalid =>
        l10n.personErrorDeathDayInvalid,
      PersonProfileProblemCode.deathBeforeBirth =>
        l10n.personErrorDeathBeforeBirth,
      PersonProfileProblemCode.parentSexMismatch =>
        l10n.addErrorParentSexMismatch,
      PersonProfileProblemCode.forbiddenUnion => l10n.addErrorForbiddenUnion,
      PersonProfileProblemCode.rejected => l10n.personErrorRejected,
    };
  }

  Widget _sectionTitle(BuildContext context, String text, {Key? key}) {
    final ThemeData theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(
        text,
        key: key,
        style: theme.textTheme.titleSmall?.copyWith(
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  Widget _dateEditor({
    required BuildContext context,
    required AppLocalizations l10n,
    required String prefix,
    required String title,
    required PersonDateDraft draft,
    required TextEditingController yearController,
    required TextEditingController monthController,
    required TextEditingController dayController,
    required TextEditingController rawController,
    required ValueChanged<PersonDateDraft> onChanged,
  }) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;
    final Widget yearField = TextField(
      key: ValueKey<String>('person-profile-$prefix-year-field'),
      controller: yearController,
      keyboardType: TextInputType.number,
      onChanged: (String value) => onChanged(draft.copyWith(year: value)),
      decoration: InputDecoration(
        isDense: true,
        labelText: l10n.personProfileYearLabel,
      ),
    );
    final Widget monthField = TextField(
      key: ValueKey<String>('person-profile-$prefix-month-field'),
      controller: monthController,
      keyboardType: TextInputType.number,
      onChanged: (String value) => onChanged(draft.copyWith(month: value)),
      decoration: InputDecoration(
        isDense: true,
        labelText: l10n.personProfileMonthLabel,
      ),
    );
    final Widget dayField = TextField(
      key: ValueKey<String>('person-profile-$prefix-day-field'),
      controller: dayController,
      keyboardType: TextInputType.number,
      onChanged: (String value) => onChanged(draft.copyWith(day: value)),
      decoration: InputDecoration(
        isDense: true,
        labelText: l10n.personProfileDayLabel,
      ),
    );

    return AppCard(
      key: ValueKey<String>('person-profile-$prefix-section'),
      index: prefix == 'birth' ? 1 : 2,
      margin: const EdgeInsets.only(bottom: 12),
      radius: 20,
      showDeco: false,
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          _sectionTitle(context, title),
          SwitchListTile(
            key: ValueKey<String>('person-profile-$prefix-none'),
            contentPadding: EdgeInsets.zero,
            dense: true,
            visualDensity: VisualDensity.compact,
            title: Text(l10n.personProfileDateNone),
            value: !draft.hasDate,
            onChanged: (bool none) => onChanged(draft.copyWith(hasDate: !none)),
          ),
          if (draft.hasDate) ...<Widget>[
            const SizedBox(height: 4),
            Text(
              l10n.personProfileCalendarLabel,
              style: theme.textTheme.labelLarge?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 4),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: <Widget>[
                ChoiceChip(
                  key: ValueKey<String>(
                    'person-profile-$prefix-calendar-gregorian',
                  ),
                  label: Text(l10n.personProfileCalendarGregorian),
                  selected: draft.calendar == CalendarSystem.gregorian,
                  onSelected: (_) => onChanged(
                    draft.copyWith(calendar: CalendarSystem.gregorian),
                  ),
                ),
                ChoiceChip(
                  key: ValueKey<String>(
                    'person-profile-$prefix-calendar-hijri',
                  ),
                  label: Text(l10n.personProfileCalendarHijri),
                  selected: draft.calendar == CalendarSystem.hijri,
                  onSelected: (_) =>
                      onChanged(draft.copyWith(calendar: CalendarSystem.hijri)),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: <Widget>[
                ChoiceChip(
                  key: ValueKey<String>(
                    'person-profile-$prefix-precision-year',
                  ),
                  label: Text(l10n.personProfilePrecisionYear),
                  selected: draft.precision == DatePrecision.year,
                  onSelected: (_) =>
                      onChanged(draft.copyWith(precision: DatePrecision.year)),
                ),
                ChoiceChip(
                  key: ValueKey<String>(
                    'person-profile-$prefix-precision-month',
                  ),
                  label: Text(l10n.personProfilePrecisionMonth),
                  selected: draft.precision == DatePrecision.month,
                  onSelected: (_) =>
                      onChanged(draft.copyWith(precision: DatePrecision.month)),
                ),
                ChoiceChip(
                  key: ValueKey<String>('person-profile-$prefix-precision-day'),
                  label: Text(l10n.personProfilePrecisionDay),
                  selected: draft.precision == DatePrecision.day,
                  onSelected: (_) =>
                      onChanged(draft.copyWith(precision: DatePrecision.day)),
                ),
              ],
            ),
            const SizedBox(height: 8),
            yearField,
            if (draft.precision != DatePrecision.year) ...<Widget>[
              const SizedBox(height: 8),
              monthField,
            ],
            if (draft.precision == DatePrecision.day) ...<Widget>[
              const SizedBox(height: 8),
              dayField,
            ],
            SwitchListTile(
              key: ValueKey<String>('person-profile-$prefix-approximate'),
              contentPadding: EdgeInsets.zero,
              dense: true,
              visualDensity: VisualDensity.compact,
              title: Text(l10n.personProfileApproximate),
              value: draft.isApproximate,
              onChanged: (bool approximate) =>
                  onChanged(draft.copyWith(isApproximate: approximate)),
            ),
            if (draft.isApproximate)
              TextField(
                key: ValueKey<String>('person-profile-$prefix-raw-field'),
                controller: rawController,
                onChanged: (String value) =>
                    onChanged(draft.copyWith(rawValue: value)),
                decoration: InputDecoration(
                  isDense: true,
                  labelText: l10n.personProfileApproximateRawLabel,
                  hintText: l10n.personProfileApproximateRawHint,
                ),
              ),
          ],
        ],
      ),
    );
  }

  Widget _textField({
    required String keyName,
    required TextEditingController controller,
    required String label,
    required ValueChanged<String> onChanged,
    int maxLines = 1,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: TextField(
        key: ValueKey<String>(keyName),
        controller: controller,
        minLines: 1,
        maxLines: maxLines,
        onChanged: onChanged,
        decoration: InputDecoration(isDense: true, labelText: label),
      ),
    );
  }

  Widget _summaryCard({
    required BuildContext context,
    required AppLocalizations l10n,
  }) {
    final ThemeData theme = Theme.of(context);
    final AppDesignColors colors = AppDesignColors.of(context);
    final Person? person = _controller.lastSaved?.person ?? _controller.person;
    final List<String> lines = <String>[];
    if (person != null) {
      final PartialDateLabelFormatter formatter = PartialDateLabelFormatter(
        l10n,
      );
      String sexLabel(PersonSex sex) => switch (sex) {
        PersonSex.male => l10n.personProfileSexMale,
        PersonSex.female => l10n.personProfileSexFemale,
      };
      String lifeLabel(PersonLifeStatus status) => switch (status) {
        PersonLifeStatus.unknown => l10n.personProfileLifeUnknown,
        PersonLifeStatus.alive => l10n.personProfileLifeAlive,
        PersonLifeStatus.deceased => l10n.personProfileLifeDeceased,
      };
      if (person.sex != null) {
        lines.add(l10n.personProfileSexValue(sexLabel(person.sex!)));
      }
      lines.add(
        l10n.personProfileLifeStatusValue(lifeLabel(person.lifeStatus)),
      );
      if (person.birthDate != null) {
        lines.add(
          l10n.personProfileBirthValue(formatter.format(person.birthDate!)),
        );
      }
      if (person.deathDate != null) {
        lines.add(
          l10n.personProfileDeathValue(formatter.format(person.deathDate!)),
        );
      }
      void addOptional(String? value, String Function(String) format) {
        if (value != null) {
          lines.add(format(value));
        }
      }

      addOptional(person.birthPlace, l10n.personProfileBirthPlaceValue);
      addOptional(person.deathPlace, l10n.personProfileDeathPlaceValue);
      addOptional(person.occupation, l10n.personProfileOccupationValue);
      addOptional(person.education, l10n.personProfileEducationValue);
      addOptional(person.residence, l10n.personProfileResidenceValue);
      addOptional(person.bio, l10n.personProfileBioValue);
      addOptional(person.notes, l10n.personProfileNotesValue);
      if (person.photoRef != null) {
        lines.add(
          l10n.personProfilePhotoValue(l10n.personProfilePhotoSynthetic),
        );
      }
    }
    return AppCard(
      key: const ValueKey<String>('person-profile-summary'),
      index: 0,
      margin: const EdgeInsets.only(bottom: 12),
      radius: 20,
      showDeco: false,
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(
            l10n.personProfileSummaryTitle,
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
              color: colors.ink,
            ),
          ),
          const SizedBox(height: 4),
          if (lines.isEmpty)
            Text(
              l10n.personProfileSummaryEmpty,
              key: const ValueKey<String>('person-profile-summary-empty'),
              style: theme.textTheme.bodyMedium?.copyWith(color: colors.slate),
            )
          else
            for (int index = 0; index < lines.length; index++)
              Padding(
                padding: const EdgeInsets.only(bottom: 2),
                child: Text(
                  lines[index],
                  key: ValueKey<String>('person-profile-summary-line-$index'),
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: colors.ink,
                  ),
                ),
              ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;
    final AppDesignColors design = AppDesignColors.of(context);
    final PersonProfileDraft draft = _controller.draft;
    final PersonProfileValidation validation = _controller.validation;
    final List<PersonProfileProblem> problems = <PersonProfileProblem>{
      ...validation.problems,
      ..._controller.lastProblems,
    }.toList(growable: false);
    final List<String> problemLines = <String>[
      for (final PersonProfileProblem problem in problems)
        _problemLabel(l10n, problem),
    ];
    final String titleName = draft.displayName.trim().isEmpty
        ? (_controller.person?.displayName ?? _controller.personId.value)
        : draft.displayName;
    final Person preview = Person(
      id: _controller.personId,
      displayName: draft.displayName.trim().isEmpty
          ? _controller.personId.value
          : draft.displayName,
      photoRef: draft.photoRef.trim().isEmpty ? null : draft.photoRef,
    );
    final bool saved = _controller.lastSaved != null;

    final Widget sexField = Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(
            l10n.personProfileSexLabel,
            style: theme.textTheme.labelLarge?.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 4),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: <Widget>[
              ChoiceChip(
                key: const ValueKey<String>('person-profile-sex-unknown'),
                label: Text(l10n.personProfileSexUnknown),
                selected: draft.sex == null,
                onSelected: (_) => _controller.setSex(null),
              ),
              ChoiceChip(
                key: const ValueKey<String>('person-profile-sex-male'),
                label: Text(l10n.personProfileSexMale),
                selected: draft.sex == PersonSex.male,
                onSelected: (_) => _controller.setSex(PersonSex.male),
              ),
              ChoiceChip(
                key: const ValueKey<String>('person-profile-sex-female'),
                label: Text(l10n.personProfileSexFemale),
                selected: draft.sex == PersonSex.female,
                onSelected: (_) => _controller.setSex(PersonSex.female),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            l10n.personProfileSexNote,
            key: const ValueKey<String>('person-profile-sex-note'),
            style: theme.textTheme.bodySmall?.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );

    final Widget lifeStatusField = Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(
            l10n.personProfileLifeStatusLabel,
            style: theme.textTheme.labelLarge?.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 4),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: <Widget>[
              for (final (PersonLifeStatus status, String keyName, String label)
                  in <(PersonLifeStatus, String, String)>[
                    (
                      PersonLifeStatus.unknown,
                      'unknown',
                      l10n.personProfileLifeUnknown,
                    ),
                    (
                      PersonLifeStatus.alive,
                      'alive',
                      l10n.personProfileLifeAlive,
                    ),
                    (
                      PersonLifeStatus.deceased,
                      'deceased',
                      l10n.personProfileLifeDeceased,
                    ),
                  ])
                ChoiceChip(
                  key: ValueKey<String>('person-profile-life-$keyName'),
                  label: Text(label),
                  selected: draft.lifeStatus == status,
                  onSelected: (_) => _controller.setLifeStatus(status),
                ),
            ],
          ),
        ],
      ),
    );

    final Widget photoSection = AppCard(
      key: const ValueKey<String>('person-profile-photo-section'),
      index: 3,
      margin: const EdgeInsets.only(bottom: 12),
      radius: 20,
      showDeco: false,
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          _sectionTitle(context, l10n.personProfilePhotoSection),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: PersonAvatar(
              key: const ValueKey<String>('person-profile-avatar'),
              person: preview,
              size: 56,
            ),
          ),
          const SizedBox(height: 8),
          FilledButton.tonal(
            key: const ValueKey<String>('person-profile-photo-set'),
            onPressed: () => _controller.setPhotoRef('synthetic-photo'),
            style: FilledButton.styleFrom(minimumSize: const Size(0, 48)),
            child: Text(
              l10n.personProfilePhotoSynthetic,
              textAlign: TextAlign.center,
            ),
          ),
          if (draft.photoRef.trim().isNotEmpty) ...<Widget>[
            const SizedBox(height: 4),
            TextButton(
              key: const ValueKey<String>('person-profile-photo-remove'),
              onPressed: () => _controller.setPhotoRef(''),
              style: TextButton.styleFrom(minimumSize: const Size(0, 48)),
              child: Text(
                l10n.personProfilePhotoRemove,
                textAlign: TextAlign.center,
              ),
            ),
          ],
          const SizedBox(height: 6),
          Text(
            l10n.personProfilePhotoNote,
            style: theme.textTheme.bodySmall?.copyWith(color: design.slate),
          ),
        ],
      ),
    );

    final Widget problemsCard = problemLines.isEmpty
        ? const SizedBox.shrink()
        : AppCard(
            key: const ValueKey<String>('person-profile-problems'),
            index: 4,
            margin: const EdgeInsets.only(bottom: 12),
            radius: 20,
            showDeco: false,
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Text(
                  l10n.personProfileProblemsTitle,
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: design.ink,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                for (int index = 0; index < problemLines.length; index++)
                  Text(
                    problemLines[index],
                    key: ValueKey<String>('person-profile-problem-$index'),
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: design.ink,
                    ),
                  ),
              ],
            ),
          );

    final Widget savedBanner = !saved
        ? const SizedBox.shrink()
        : AppCard(
            key: const ValueKey<String>('person-profile-saved'),
            index: 5,
            margin: const EdgeInsets.only(bottom: 12),
            radius: 20,
            showDeco: false,
            padding: const EdgeInsets.all(12),
            child: Text(
              l10n.personProfileSavedBanner,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: design.ink,
                fontWeight: FontWeight.w700,
              ),
            ),
          );

    return AppSheetSurface(
      child: Material(
        key: const ValueKey<String>('person-profile-sheet'),
        color: Colors.transparent,
        child: SafeArea(
          child: Padding(
            padding: EdgeInsets.only(
              bottom: MediaQuery.viewInsetsOf(context).bottom,
            ),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: Text(
                          l10n.personProfileTitle(titleName),
                          key: const ValueKey<String>('person-profile-title'),
                          style: theme.textTheme.headlineSmall,
                        ),
                      ),
                      IconButton(
                        key: const ValueKey<String>('person-profile-close'),
                        tooltip: l10n.personProfileClose,
                        onPressed: _close,
                        constraints: const BoxConstraints.tightFor(
                          width: 48,
                          height: 48,
                        ),
                        icon: const Icon(Icons.close_rounded),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    l10n.personProfileSubtitle,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    l10n.peopleIdLabel(_controller.personId.value),
                    key: const ValueKey<String>('person-profile-id'),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 12),
                  _sectionTitle(
                    context,
                    l10n.personProfileDetailsSection,
                    key: const ValueKey<String>(
                      'person-profile-details-section',
                    ),
                  ),
                  _textField(
                    keyName: 'person-profile-name-field',
                    controller: _nameController,
                    label: l10n.personProfileNameLabel,
                    onChanged: _controller.setDisplayName,
                  ),
                  sexField,
                  lifeStatusField,
                  _sectionTitle(
                    context,
                    l10n.personProfileDatesSection,
                    key: const ValueKey<String>('person-profile-dates-section'),
                  ),
                  _dateEditor(
                    context: context,
                    l10n: l10n,
                    prefix: 'birth',
                    title: l10n.personProfileBirthSection,
                    draft: draft.birthDate,
                    yearController: _birthYearController,
                    monthController: _birthMonthController,
                    dayController: _birthDayController,
                    rawController: _birthRawController,
                    onChanged: _controller.setBirthDate,
                  ),
                  _dateEditor(
                    context: context,
                    l10n: l10n,
                    prefix: 'death',
                    title: l10n.personProfileDeathSection,
                    draft: draft.deathDate,
                    yearController: _deathYearController,
                    monthController: _deathMonthController,
                    dayController: _deathDayController,
                    rawController: _deathRawController,
                    onChanged: _controller.setDeathDate,
                  ),
                  _textField(
                    keyName: 'person-profile-birth-place-field',
                    controller: _birthPlaceController,
                    label: l10n.personProfileBirthPlaceLabel,
                    onChanged: _controller.setBirthPlace,
                  ),
                  _textField(
                    keyName: 'person-profile-death-place-field',
                    controller: _deathPlaceController,
                    label: l10n.personProfileDeathPlaceLabel,
                    onChanged: _controller.setDeathPlace,
                  ),
                  _sectionTitle(
                    context,
                    l10n.personProfileOtherSection,
                    key: const ValueKey<String>('person-profile-other-section'),
                  ),
                  _textField(
                    keyName: 'person-profile-occupation-field',
                    controller: _occupationController,
                    label: l10n.personProfileOccupationLabel,
                    onChanged: _controller.setOccupation,
                  ),
                  _textField(
                    keyName: 'person-profile-education-field',
                    controller: _educationController,
                    label: l10n.personProfileEducationLabel,
                    onChanged: _controller.setEducation,
                  ),
                  _textField(
                    keyName: 'person-profile-residence-field',
                    controller: _residenceController,
                    label: l10n.personProfileResidenceLabel,
                    onChanged: _controller.setResidence,
                  ),
                  _textField(
                    keyName: 'person-profile-bio-field',
                    controller: _bioController,
                    label: l10n.personProfileBioLabel,
                    onChanged: _controller.setBio,
                    maxLines: 3,
                  ),
                  _textField(
                    keyName: 'person-profile-notes-field',
                    controller: _notesController,
                    label: l10n.personProfileNotesLabel,
                    onChanged: _controller.setNotes,
                    maxLines: 3,
                  ),
                  const SizedBox(height: 8),
                  PersonUnionSection(
                    tree: widget.readLatestTree() ?? widget.initialTree,
                    personId: widget.personId,
                    onTreeChanged: (FamilyTree tree) {
                      widget.onTreeChanged(tree);
                      if (mounted) {
                        setState(() {});
                      }
                    },
                  ),
                  const SizedBox(height: 8),
                  PersonBreastfeedingSection(
                    tree: widget.readLatestTree() ?? widget.initialTree,
                    personId: widget.personId,
                    onTreeChanged: (FamilyTree tree) {
                      widget.onTreeChanged(tree);
                      if (mounted) {
                        setState(() {});
                      }
                    },
                  ),
                  const SizedBox(height: 8),
                  PersonMergeSection(
                    tree: widget.readLatestTree() ?? widget.initialTree,
                    personId: widget.personId,
                    onTreeChanged: (FamilyTree tree) {
                      widget.onTreeChanged(tree);
                      if (mounted) {
                        setState(() {});
                      }
                    },
                  ),
                  photoSection,
                  _summaryCard(context: context, l10n: l10n),
                  problemsCard,
                  savedBanner,
                  FilledButton.icon(
                    key: const ValueKey<String>('person-profile-save'),
                    onPressed: _save,
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(0, 48),
                      tapTargetSize: MaterialTapTargetSize.padded,
                    ),
                    icon: const Icon(Icons.save_rounded),
                    label: Text(l10n.personProfileSave),
                  ),
                  const SizedBox(height: 8),
                  TextButton.icon(
                    key: const ValueKey<String>('person-profile-delete'),
                    onPressed: _delete,
                    style: TextButton.styleFrom(
                      minimumSize: const Size(0, 48),
                      tapTargetSize: MaterialTapTargetSize.padded,
                      foregroundColor: colors.error,
                    ),
                    icon: const Icon(Icons.delete_outline_rounded),
                    label: const Text('Delete person'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
