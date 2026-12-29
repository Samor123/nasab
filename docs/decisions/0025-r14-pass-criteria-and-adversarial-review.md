# 0025 — R14 pass criteria and independent adversarial review

## 0. Purpose
This document is the written pass criteria for R14 (independent adversarial review of the whole engine), authored **before** any review work began, per R14's acceptance requirement ("معيار المرور مكتوب قبل البدء").

## 1. Pass criteria (merger criteria) — written before review

R14 passes only if **all** of the following hold:

### 1.1 No open blocker
- No open issue in the engine (kinship resolution, layout, perspective, claims, portal R02) that causes a wrong label, a fabricated relation, an accepted haram union, a non-deterministic result, or a crash on any synthetic family within the declared search limits.
- Every previously recorded blocker (N33 4GB device, N34 usability, D01–D06 second device, API 24–25 icons, non-ASCII path) is either resolved or explicitly documented as a qualified limitation in `qa/checks.md` and `qa/checklist.json` with evidence; none is silently dropped.

### 1.2 Independent reviewers, separate families
- Two independent review passes are performed on **different** complex synthetic families, authored independently (no shared data, no shared expected answers until merge).
- Reviewer A family and Reviewer B family are both multi-generational, include cross-cousin marriage, foster/breastfeeding links, claims (declared/underReview), duplicate suspicions, and a 10 000-person performance fixture (already in N33).
- Neither reviewer sees the other's report until both are complete; the merged report is the union.

### 1.3 Written pass criteria before start
- This document exists and is committed before any review test code is written. (Satisfied: committed at start of R14 attempt.)

### 1.4 Every acceptance case passed with evidence
- All 52 items in `qa/checklist.json` are either `passed` (with evidence pointer) or explicitly `blocked`/`not_applicable` with a documented reason. No item remains `not_run` without a reason.
- `qa/checks.md` scenarios K01–K09, U01–U06, D01–D06, P01–P02, W01–W03 each have an evidence pointer (test ID / command / result) or a documented blocker.

### 1.5 Fix all blockers and re-verify
- Any blocker found during review is fixed within R14 scope (or, if it requires a device/human, documented and not silently dropped), and the full suite (`flutter analyze` + `flutter test` + `flutter build apk --debug`) is re-run green on a clean checkout.

### 1.6 Owner eye gate on phone
- Owner runs the app on their phone against three original test cases (base, affinity, unknown) plus new cases from the review. (Blocked in this environment: no phone device reachable via adb. Documented as a qualified limitation; emulator smoke used where possible.)

## 2. Reviewer A family (independent, complex)

Author: Reviewer A. Seed: `R14-REVIEWER-A-20261229`. Family shape:
- 4 generations, 18 persons.
- Cross-cousin marriage (paternal uncle's daughter) producing a child who carries both `son`/`daughter` and a distant-cousin blood relation.
- Foster link (does NOT create lineage or mahram).
- Breastfeeding link (creates mahram, no lineage).
- A declared claim "خال" before the mother is recorded, then confirmed.
- A conflicting claim (brother with different mothers) left `underReview`.
- Duplicate suspicion between two same-named persons, NOT auto-merged.
- A merge that would create a haram union → must be rejected by R02.

## 3. Reviewer B family (independent, complex)

Author: Reviewer B. Seed: `R14-REVIEWER-B-20261229`. Family shape:
- 5 generations, 22 persons.
- Maternal aunt's son marriage (double cousin).
- Step-parent (father's wife, no biological link).
- An irrevocably-divorced union (historical label retained, not on present card).
- A claim retracted (`needsConfirmation`) then re-confirmed.
- A 10 000-person performance fixture (reuses N33 generator, seed 20261228).
- A person with unknown sex (must remain `null`, no inference from name).

## 4. Invariants the review must check (both reviewers)

For every person P and center C in the family:
1. `resolve(C, P)` is deterministic under any permutation of persons/links/unions/claims.
2. No code in `KinshipResolution.meanings` is fabricated: every proven meaning has at least one evidence; `undetermined`/`searchIncomplete` never coexist with a proven meaning.
3. Counting is by relation, not by code: `provenRelationCount` equals the number of distinct (code, evidence) pairs, never inflated by shared ancestors.
4. Labeling matches the golden table (0022) literally for every code present.
5. No accepted union violates R02 (portal).
6. Layout: no overlapping cards; edges do not enter cards; repeated occurrences share one `OccurrenceRegistry`.
7. Perspective: tap-to-center yields labels from the new center only; no stale label survives even one frame; stale results from an older request are discarded.
8. Search honesty: when limits are exceeded, `isComplete=false` and `additionalRelationCount=null` with `hasAdditionalRelations=true`; never `undetermined` for a proven relation.
9. Claims: declared claims never create persons or links; underReview claims never add a proven meaning; retracted claims become `needsConfirmation`.

## 5. Reviewer procedure (each reviewer, independently)

1. Author the family in `test/support/r14_reviewer_{a,b}_family.dart` using existing builders (no copy of the other reviewer's data).
2. Write expected meanings in a separate file `test/support/r14_reviewer_{a,b}_expected.dart` BEFORE running any engine call.
3. Run a property test: for every (center, target) pair, assert the engine's meanings equal the expected set (order-insensitive) AND the labels match the golden table.
4. Run a determinism test: permute inputs 3 ways, assert identical results.
5. Run a portal test: attempt every haram combination from R02 §4, assert rejection with an Arabic message naming the cause.
6. Run a layout test: no overlaps, edges outside cards.
7. Run a perspective test: tap sequence ends on last center, no stale labels.
8. Record findings in `docs/decisions/0026-r14-reviewer-{a,b}-report.md`.

## 6. Merge and fix

- Merge both reports. Any blocker found by either reviewer is a blocker.
- Fix within R14 scope. Re-run full suite.
- Re-run both reviewers' families after fixes (regression).

## 7. Owner eye gate (blocked in this environment)

- No phone device reachable via adb. Document as qualified limitation. Emulator smoke (already performed in N16/N17/N18/N19/N20/N21/N22/N33) is the substitute evidence, clearly labeled as emulator, not phone.

## 8. Checklist update

- Update `qa/checklist.json`: for each of the 52 items, set status to `passed` with evidence pointer where the review provides evidence; set `blocked` with reason where a device/human is required; never leave `not_run` without a reason.
- Update `qa/checks.md` scenario list with evidence pointers.

## 9. Definition of done for R14

R14 is "✅ مكتمل" when:
- This criteria document committed.
- Both reviewer families + expected answers committed.
- Both reviewer reports committed.
- Full suite green on clean checkout (analyze + test + build).
- qa/checklist.json and qa/checks.md updated with evidence/blocked reasons.
- Plan.md row R14 updated with evidence and commit IDs.
- Any remaining device/human blocker documented, not silently dropped.