/// Independent F7 oracle accepted before implementation.
///
/// These expectations are deliberately plain data. They are written from the
/// binding F7 specification in `docs/decisions/0030-f7-composed-path-labels.md`
/// and must not be edited after implementation to match the code.
class F7OracleStep {
  const F7OracleStep.parent(this.role)
    : kind = 'parent',
      sex = null,
      siblingKind = null;

  const F7OracleStep.child(this.sex)
    : kind = 'child',
      role = null,
      siblingKind = null;

  const F7OracleStep.spouse(this.sex)
    : kind = 'spouse',
      role = null,
      siblingKind = null;

  const F7OracleStep.sibling(this.sex, this.siblingKind)
    : kind = 'sibling',
      role = null;

  final String kind;

  /// `father` or `mother` for a parent step.
  final String? role;

  /// `male`, `female` or `null` when unknown.
  final String? sex;

  /// `full`, `paternal`, `maternal` or `unspecified`.
  final String? siblingKind;
}

class F7PhraseOracle {
  const F7PhraseOracle({
    required this.id,
    required this.steps,
    required this.arabic,
    required this.english,
  });

  final String id;
  final List<F7OracleStep> steps;
  final String arabic;
  final String english;
}

/// Composed-path label oracle for Arabic and English.
///
/// Covers every gender in the first, middle and last position; father, mother,
/// grandfather, grandmother, son, daughter, brother and sister; explicit
/// unknown-sex wording; paths through a father and a daughter; and both
/// directions of the same family tie recomputed instead of reversing text.
const List<F7PhraseOracle> f7ComposedPathPhraseOracle = <F7PhraseOracle>[
  F7PhraseOracle(
    id: 'reference_father',
    steps: <F7OracleStep>[
      F7OracleStep.spouse('female'),
      F7OracleStep.sibling('female', 'full'),
      F7OracleStep.spouse('male'),
      F7OracleStep.parent('father'),
    ],
    arabic: 'والد زوج أخت زوجتي',
    english: 'father of husband of sister of my wife',
  ),
  F7PhraseOracle(
    id: 'reference_mother',
    steps: <F7OracleStep>[
      F7OracleStep.spouse('female'),
      F7OracleStep.sibling('female', 'full'),
      F7OracleStep.spouse('male'),
      F7OracleStep.parent('mother'),
    ],
    arabic: 'والدة زوج أخت زوجتي',
    english: 'mother of husband of sister of my wife',
  ),
  F7PhraseOracle(
    id: 'reference_paternal_grandfather',
    steps: <F7OracleStep>[
      F7OracleStep.spouse('female'),
      F7OracleStep.sibling('female', 'full'),
      F7OracleStep.spouse('male'),
      F7OracleStep.parent('father'),
      F7OracleStep.parent('father'),
    ],
    arabic: 'والد والد زوج أخت زوجتي',
    english: 'father of father of husband of sister of my wife',
  ),
  F7PhraseOracle(
    id: 'reference_son_of_sister',
    steps: <F7OracleStep>[
      F7OracleStep.spouse('female'),
      F7OracleStep.sibling('female', 'full'),
      F7OracleStep.child('male'),
    ],
    arabic: 'ابن أخت زوجتي',
    english: 'son of sister of my wife',
  ),
  F7PhraseOracle(
    id: 'reference_daughter_of_sister',
    steps: <F7OracleStep>[
      F7OracleStep.spouse('female'),
      F7OracleStep.sibling('female', 'full'),
      F7OracleStep.child('female'),
    ],
    arabic: 'ابنة أخت زوجتي',
    english: 'daughter of sister of my wife',
  ),
  F7PhraseOracle(
    id: 'reference_son_through_owner_without_mother',
    steps: <F7OracleStep>[
      F7OracleStep.spouse('female'),
      F7OracleStep.sibling('female', 'full'),
      F7OracleStep.spouse('male'),
      F7OracleStep.child('male'),
    ],
    arabic: 'ابن زوج أخت زوجتي',
    english: 'son of husband of sister of my wife',
  ),
  // First-step gender and role coverage.
  F7PhraseOracle(
    id: 'first_father_then_wife',
    steps: <F7OracleStep>[
      F7OracleStep.parent('father'),
      F7OracleStep.spouse('female'),
    ],
    arabic: 'زوجة أبي',
    english: 'wife of my father',
  ),
  F7PhraseOracle(
    id: 'first_mother_then_husband',
    steps: <F7OracleStep>[
      F7OracleStep.parent('mother'),
      F7OracleStep.spouse('male'),
    ],
    arabic: 'زوج أمي',
    english: 'husband of my mother',
  ),
  F7PhraseOracle(
    id: 'first_father_grandfather',
    steps: <F7OracleStep>[
      F7OracleStep.parent('father'),
      F7OracleStep.parent('father'),
    ],
    arabic: 'والد أبي',
    english: 'father of my father',
  ),
  F7PhraseOracle(
    id: 'first_mother_grandmother',
    steps: <F7OracleStep>[
      F7OracleStep.parent('mother'),
      F7OracleStep.parent('mother'),
    ],
    arabic: 'والدة أمي',
    english: 'mother of my mother',
  ),
  F7PhraseOracle(
    id: 'first_father_then_son',
    steps: <F7OracleStep>[
      F7OracleStep.parent('father'),
      F7OracleStep.child('male'),
    ],
    arabic: 'ابن أبي',
    english: 'son of my father',
  ),
  F7PhraseOracle(
    id: 'first_mother_then_daughter',
    steps: <F7OracleStep>[
      F7OracleStep.parent('mother'),
      F7OracleStep.child('female'),
    ],
    arabic: 'ابنة أمي',
    english: 'daughter of my mother',
  ),
  F7PhraseOracle(
    id: 'first_son_then_wife',
    steps: <F7OracleStep>[
      F7OracleStep.child('male'),
      F7OracleStep.spouse('female'),
    ],
    arabic: 'زوجة ابني',
    english: 'wife of my son',
  ),
  F7PhraseOracle(
    id: 'first_daughter_then_husband',
    steps: <F7OracleStep>[
      F7OracleStep.child('female'),
      F7OracleStep.spouse('male'),
    ],
    arabic: 'زوج ابنتي',
    english: 'husband of my daughter',
  ),
  F7PhraseOracle(
    id: 'first_unknown_child_then_wife',
    steps: <F7OracleStep>[
      F7OracleStep.child(null),
      F7OracleStep.spouse('female'),
    ],
    arabic: 'زوجة ابني أو ابنتي',
    english: 'wife of my son or daughter',
  ),
  F7PhraseOracle(
    id: 'first_brother_then_son',
    steps: <F7OracleStep>[
      F7OracleStep.sibling('male', 'full'),
      F7OracleStep.child('male'),
    ],
    arabic: 'ابن أخي',
    english: 'son of my brother',
  ),
  F7PhraseOracle(
    id: 'first_sister_then_daughter',
    steps: <F7OracleStep>[
      F7OracleStep.sibling('female', 'full'),
      F7OracleStep.child('female'),
    ],
    arabic: 'ابنة أختي',
    english: 'daughter of my sister',
  ),
  F7PhraseOracle(
    id: 'first_unknown_sibling_then_son',
    steps: <F7OracleStep>[
      F7OracleStep.sibling(null, 'unspecified'),
      F7OracleStep.child('male'),
    ],
    arabic: 'ابن أخي أو أختي',
    english: 'son of my brother or sister',
  ),
  F7PhraseOracle(
    id: 'first_wife_then_father',
    steps: <F7OracleStep>[
      F7OracleStep.spouse('female'),
      F7OracleStep.parent('father'),
    ],
    arabic: 'والد زوجتي',
    english: 'father of my wife',
  ),
  F7PhraseOracle(
    id: 'first_husband_then_mother',
    steps: <F7OracleStep>[
      F7OracleStep.spouse('male'),
      F7OracleStep.parent('mother'),
    ],
    arabic: 'والدة زوجي',
    english: 'mother of my husband',
  ),
  F7PhraseOracle(
    id: 'first_unknown_spouse_then_father',
    steps: <F7OracleStep>[
      F7OracleStep.spouse(null),
      F7OracleStep.parent('father'),
    ],
    arabic: 'والد زوجي أو زوجتي',
    english: 'father of my husband or wife',
  ),
  // Middle-step gender and role coverage.
  F7PhraseOracle(
    id: 'middle_brother_through_wife',
    steps: <F7OracleStep>[
      F7OracleStep.spouse('female'),
      F7OracleStep.sibling('male', 'full'),
      F7OracleStep.child('male'),
    ],
    arabic: 'ابن أخي زوجتي',
    english: 'son of brother of my wife',
  ),
  F7PhraseOracle(
    id: 'middle_unknown_sibling_through_wife',
    steps: <F7OracleStep>[
      F7OracleStep.spouse('female'),
      F7OracleStep.sibling(null, 'unspecified'),
      F7OracleStep.child('male'),
    ],
    arabic: 'ابن أخ أو أخت زوجتي',
    english: 'son of brother or sister of my wife',
  ),
  F7PhraseOracle(
    id: 'middle_unknown_spouse',
    steps: <F7OracleStep>[
      F7OracleStep.spouse('female'),
      F7OracleStep.sibling('female', 'full'),
      F7OracleStep.spouse(null),
      F7OracleStep.parent('father'),
    ],
    arabic: 'والد زوج أو زوجة أخت زوجتي',
    english: 'father of husband or wife of sister of my wife',
  ),
  F7PhraseOracle(
    id: 'middle_son_through_wife',
    steps: <F7OracleStep>[
      F7OracleStep.spouse('female'),
      F7OracleStep.child('male'),
      F7OracleStep.spouse('female'),
    ],
    arabic: 'زوجة ابن زوجتي',
    english: 'wife of son of my wife',
  ),
  F7PhraseOracle(
    id: 'middle_daughter_through_wife',
    steps: <F7OracleStep>[
      F7OracleStep.spouse('female'),
      F7OracleStep.child('female'),
      F7OracleStep.spouse('male'),
    ],
    arabic: 'زوج ابنة زوجتي',
    english: 'husband of daughter of my wife',
  ),
  F7PhraseOracle(
    id: 'middle_unknown_child_through_wife',
    steps: <F7OracleStep>[
      F7OracleStep.spouse('female'),
      F7OracleStep.child(null),
      F7OracleStep.spouse('female'),
    ],
    arabic: 'زوجة ابن أو ابنة زوجتي',
    english: 'wife of son or daughter of my wife',
  ),
  F7PhraseOracle(
    id: 'middle_father_through_wife',
    steps: <F7OracleStep>[
      F7OracleStep.spouse('female'),
      F7OracleStep.parent('father'),
      F7OracleStep.parent('father'),
    ],
    arabic: 'والد والد زوجتي',
    english: 'father of father of my wife',
  ),
  F7PhraseOracle(
    id: 'middle_mother_through_husband',
    steps: <F7OracleStep>[
      F7OracleStep.spouse('male'),
      F7OracleStep.parent('mother'),
      F7OracleStep.parent('mother'),
    ],
    arabic: 'والدة والدة زوجي',
    english: 'mother of mother of my husband',
  ),
  // Last-step gender and role coverage.
  F7PhraseOracle(
    id: 'last_unknown_child',
    steps: <F7OracleStep>[
      F7OracleStep.spouse('female'),
      F7OracleStep.sibling('female', 'full'),
      F7OracleStep.child(null),
    ],
    arabic: 'ابن أو ابنة أخت زوجتي',
    english: 'son or daughter of sister of my wife',
  ),
  F7PhraseOracle(
    id: 'last_husband_of_sister',
    steps: <F7OracleStep>[
      F7OracleStep.spouse('female'),
      F7OracleStep.sibling('female', 'full'),
      F7OracleStep.spouse('male'),
    ],
    arabic: 'زوج أخت زوجتي',
    english: 'husband of sister of my wife',
  ),
  F7PhraseOracle(
    id: 'last_wife_of_brother',
    steps: <F7OracleStep>[
      F7OracleStep.spouse('male'),
      F7OracleStep.sibling('male', 'full'),
      F7OracleStep.spouse('female'),
    ],
    arabic: 'زوجة أخي زوجي',
    english: 'wife of brother of my husband',
  ),
  F7PhraseOracle(
    id: 'last_unknown_spouse',
    steps: <F7OracleStep>[
      F7OracleStep.spouse('female'),
      F7OracleStep.sibling('female', 'full'),
      F7OracleStep.spouse(null),
    ],
    arabic: 'زوج أو زوجة أخت زوجتي',
    english: 'husband or wife of sister of my wife',
  ),
  F7PhraseOracle(
    id: 'last_brother',
    steps: <F7OracleStep>[
      F7OracleStep.spouse('female'),
      F7OracleStep.sibling('male', 'full'),
    ],
    arabic: 'أخو زوجتي',
    english: 'brother of my wife',
  ),
  F7PhraseOracle(
    id: 'last_sister',
    steps: <F7OracleStep>[
      F7OracleStep.spouse('male'),
      F7OracleStep.sibling('female', 'full'),
    ],
    arabic: 'أخت زوجي',
    english: 'sister of my husband',
  ),
  F7PhraseOracle(
    id: 'last_unknown_sibling',
    steps: <F7OracleStep>[
      F7OracleStep.spouse('female'),
      F7OracleStep.sibling(null, 'unspecified'),
    ],
    arabic: 'أخ أو أخت زوجتي',
    english: 'brother or sister of my wife',
  ),
  // Path through a father and a daughter, and through a mother and a son.
  F7PhraseOracle(
    id: 'path_through_father_and_daughter',
    steps: <F7OracleStep>[
      F7OracleStep.spouse('female'),
      F7OracleStep.sibling('female', 'full'),
      F7OracleStep.spouse('male'),
      F7OracleStep.parent('father'),
      F7OracleStep.child('female'),
    ],
    arabic: 'ابنة والد زوج أخت زوجتي',
    english: 'daughter of father of husband of sister of my wife',
  ),
  F7PhraseOracle(
    id: 'path_through_mother_and_son',
    steps: <F7OracleStep>[
      F7OracleStep.spouse('female'),
      F7OracleStep.sibling('female', 'full'),
      F7OracleStep.spouse('male'),
      F7OracleStep.parent('mother'),
      F7OracleStep.child('male'),
    ],
    arabic: 'ابن والدة زوج أخت زوجتي',
    english: 'son of mother of husband of sister of my wife',
  ),
  // Same family tie in both directions, recomputed rather than reversed.
  F7PhraseOracle(
    id: 'direction_wife_father',
    steps: <F7OracleStep>[
      F7OracleStep.spouse('female'),
      F7OracleStep.parent('father'),
    ],
    arabic: 'والد زوجتي',
    english: 'father of my wife',
  ),
  F7PhraseOracle(
    id: 'direction_daughter_husband',
    steps: <F7OracleStep>[
      F7OracleStep.child('female'),
      F7OracleStep.spouse('male'),
    ],
    arabic: 'زوج ابنتي',
    english: 'husband of my daughter',
  ),
];

/// Pairs that returned `undetermined` before F7 and have a confirmed route in
/// the F7 graph (confirmed biological lineage and current explicit unions).
/// These migrate to `composed_path`; all other previously undetermined pairs
/// stay `undetermined`.
class F7MigrationOracle {
  const F7MigrationOracle({
    required this.treeId,
    required this.centerId,
    required this.targetId,
  });

  final String treeId;
  final String centerId;
  final String targetId;
}

const List<F7MigrationOracle> f7MigrationOracle = <F7MigrationOracle>[
  F7MigrationOracle(treeId: 'base', centerId: 'p1', targetId: 'p2'),
  F7MigrationOracle(treeId: 'base', centerId: 'p2', targetId: 'p1'),
  F7MigrationOracle(treeId: 'affinity', centerId: 'p3', targetId: 'p7'),
  F7MigrationOracle(treeId: 'affinity', centerId: 'p7', targetId: 'p3'),
  F7MigrationOracle(treeId: 'affinity', centerId: 'p4', targetId: 'p6'),
  F7MigrationOracle(treeId: 'affinity', centerId: 'p6', targetId: 'p4'),
  F7MigrationOracle(treeId: 'affinity', centerId: 'p6', targetId: 'p7'),
  F7MigrationOracle(treeId: 'affinity', centerId: 'p7', targetId: 'p6'),
];

/// Test-local synthetic-tree expectations that also moved from `undetermined`
/// to `composed_path` under the same connected-pair migration rule. These are
/// deltas inside existing unit tests, not new rows in `qa/family.json`.
const List<String> f7TestLocalMigrationScenarios = <String>[
  'affinity_kinship_test: endedHudaOnly p4->p5 via the remaining current marriage chain',
  'affinity_kinship_test: affinity p4->p6 via current unions and parent links',
  'affinity_kinship_test: determinism/isolation affinity p4->p6',
  'extended_kinship_test: base p1->p2 via shared child without inferring marriage',
  'extended_kinship_test: B01 h1<->h2 via confirmed half-sibling child path',
  'kinship_engine_test: base p1->p2 co-parents via shared child',
  'lineage_rules_test: father<->mother co-parents via shared child',
  'resolution_kinship_test: endedHuda p4->p5 and endedNada p3->p5 via remaining current route',
  'sibling_rules_test: genF<->genM via fullM and paternalBrother<->maternalBrother via x',
];

/// Disconnected pairs in the synthetic fixtures that must stay undetermined.
const List<F7MigrationOracle> f7StillUndeterminedOracle = <F7MigrationOracle>[
  F7MigrationOracle(treeId: 'unknown', centerId: 'p1', targetId: 'p4'),
  F7MigrationOracle(treeId: 'unknown', centerId: 'p2', targetId: 'p4'),
  F7MigrationOracle(treeId: 'unknown', centerId: 'p3', targetId: 'p4'),
  F7MigrationOracle(treeId: 'unknown', centerId: 'p4', targetId: 'p1'),
  F7MigrationOracle(treeId: 'unknown', centerId: 'p4', targetId: 'p2'),
  F7MigrationOracle(treeId: 'unknown', centerId: 'p4', targetId: 'p3'),
];
