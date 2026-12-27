# VetAware AI — Implementation Plan and Traceability

| Field | Value |
|---|---|
| Document | `docs/engineering/04-implementation-plan-and-traceability.md` |
| Branch | `repair/complete-fix` from `801da88` |
| Inputs | SRS v2.0 (FR/DATA/SEC catalogue), `02-feature-inventory-and-requirements.md`, `03-bug-register.md` (VA-001…VA-029) |
| Rule | No defect closes without its regression test; no screen ships a dead control or a fabricated value. |

---

## 1. Principles

1. **Honesty over completeness.** Removing a fake vet card beats building booking. Every
   phase must leave the app truthful, even if smaller.
2. **Model before UI.** Species/gender/weight/vaccination data lands (model + form + rules)
   before detail/Home/Check consume it, so no new mock literals are introduced.
3. **One navigation model.** Single shell, clean auth stacks, ID-addressed detail.
4. **Clinical boundary.** Check collects and summarises for a vet visit; it never
   diagnoses, triages by unreviewed rules, or recommends treatment (SRS FR-CHECK-003…005).
5. **Owner-operable Firebase.** All deploy steps run under the owner's Gmail against
   `vetaware-ai-a4`; generated config is never committed (`05-…`).

## 2. Key design decisions (make once, record here)

| # | Decision | Recommendation | Affects |
|---|---|---|---|
| D-1 | Age range | **0–100** (match rules; covers parrots/tortoises). Update form hint/validator/tests. | VA-025 |
| D-2 | Vaccination records storage | Embedded list `vaccinations: [{type, date, nextDue?, notes}]` on the pet document (small N, single read, rules-validatable). Revisit subcollection only if history grows. Derive `isVaccinated` from records; keep the bool field written for backward compat during transition. | VA-009, VA-021, VA-022 |
| D-3 | Legacy pets (no species/gender/weight) | Nullable fields; UI shows "Not recorded"; edit form prompts to fill. No data migration script. | VA-008, VA-021 |
| D-4 | Pet detail addressing | Route carries pet ID; detail loads/streams from repository. Keeps Hero + edit-refresh correct and fixes deep links. | VA-011, VA-012, VA-016 |
| D-5 | Logout and search preference | Explicit logout clears in-memory **and** persisted last-search for that UID. | VA-014 |
| D-6 | Social login, vet card, notifications bell | **Remove** in repair; re-add only with real providers/data. | VA-005, VA-006 |
| D-7 | Learn content | Bundled local catalogue (Dart/JSON) with real article copy + category filter; no view counts. CMS stays PROPOSED. | VA-007 |
| D-8 | Password reset | Promote FR-AUTH-006 into repair (Firebase `sendPasswordResetEmail` + UI entry). Email verification stays PROPOSED. | §3 Phase 2 |

## 3. Phased plan

Phases are ordered so each is independently shippable and testable. Defect IDs in brackets.

### Phase 0 — Guardrails (½ day)
- Add `repair/complete-fix` to CI triggers [VA-026]; confirm CI green at baseline.
- Repo hygiene: remove backup folder, `flutter_01.png`, stray `android/.../main.dart`,
  unused `cupertino_icons` [VA-023]; fix app labels [VA-024].
- Add test fakes/seams needed later (fake auth state, fake pet stream) without behaviour
  change. Existing 12 tests must stay green.

### Phase 1 — Navigation and session integrity
- Single-shell navigation: remove `BottomNavBar` route-replacement fallback; pushed
  screens return to shell + select tab [VA-012]; pet switcher implemented or removed [VA-010].
- Login success clears stack [VA-013]; logout awaits, clears preferences, handles failure
  [VA-014]; root auth-state gate + non-throwing repository signed-out state [VA-015].
- ID-addressed pet detail + `onUnknownRoute` [VA-016]; Hero tags by pet ID [VA-011].

### Phase 2 — Auth completeness
- Remove social buttons [VA-006]; password-reset flow [D-8]; correct stale auth comments.
- Profile tiles wired: My Pets → tab, Personal Information → edit display name,
  Help & Support → real page; Notifications removed or real preferences page [VA-007, profile half].

### Phase 3 — Pet model completeness
- Extend `Pet` (species, gender, weightKg, vaccinations) + `fromMap` legacy defaults
  [VA-021]; form inputs + validation mirroring rules incl. lengths [VA-020] and age D-1
  [VA-025]; vaccination editor in form, derived vaccinated state [VA-022].
- Firestore rules: validate new fields, reject malformed vaccination entries; rules
  emulator tests (owner deploy step in `05-…`).
- Friendly error mapping everywhere raw `$error` is shown [VA-029].

### Phase 4 — Truthful Home and Detail
- Home: real greeting/avatar/stats from one consolidated pet stream; remove vet card,
  bell, See-all [VA-004, VA-005].
- Detail: real gender/weight/species, vaccination card from records with empty state,
  lifestyle removed or data-driven [VA-008, VA-009]; edit refreshes in place (streamed
  detail from Phase 1).

### Phase 5 — Real Check flow (non-clinical)
- Stateful intake over user's pets: pet → symptoms → duration → optional photo → summary
  ("prepare for your vet visit") with red-flag escalation copy; empty state; working
  back/Close/progress [VA-001, VA-002]. No diagnosis/scoring/treatment text anywhere.

### Phase 6 — Learn content
- Local article catalogue, category filtering, article detail pages; remove invented
  metrics [VA-007, learn half].

### Phase 7 — Layout, docs, release
- Overflow fixes + small-screen/large-text tests [VA-017, VA-018, VA-019].
- `AppButton`/`AppTextField` fixed-and-adopted or deleted [VA-003].
- README rewrite + stale-comment sweep [VA-027]; hosting block in `firebase.json`
  [VA-028]; owner deploys rules + hosting per `05-…`; final verification (§5).

## 4. Traceability matrix (FR/AC)

Acceptance criteria: **AC-1** no dead controls · **AC-2** no fabricated data ·
**AC-3** model completeness · **AC-4** navigation integrity · **AC-5** layout robustness ·
**AC-6** clinical safety · **AC-7** security/config hygiene (defined in `02-…` §2).

| SRS requirement | Status at baseline | Defects | Phase | AC | Verification |
|---|---|---|---|---|---|
| FR-BOOT-001…004 | CURRENT | VA-015 | 1 | AC-4 | Existing tests + auth-gate test |
| FR-AUTH-001…005 | CURRENT | VA-006, VA-013, VA-014 | 1–2 | AC-1, AC-4 | Auth validation tests + stack/logout tests |
| FR-AUTH-006 (reset) | PROPOSED → promoted (D-8) | — | 2 | AC-1 | Widget test: reset email requested, confirmation shown |
| FR-AUTH-007 (verification) | PROPOSED, stays | — | — | — | Policy decision only |
| FR-NAV-001…003 | CURRENT | VA-012 | 1 | AC-4 | Navigation tests (single shell) |
| FR-NAV-004 (open detail) | CURRENT, edge-broken | VA-011, VA-016 | 1 | AC-4 | Duplicate-name + deep-link tests |
| FR-NAV-005 (back) | CURRENT, edge-broken | VA-012, VA-013 | 1 | AC-4 | Back-stack tests |
| FR-HOME-001…002 | CURRENT | VA-005 | 4 | AC-1 | Home widget test |
| FR-HOME-003 (sourced previews) | CURRENT, violated | VA-004, VA-005 | 4 | AC-2 | Fake-data Home test (no constants) |
| FR-PET-001…009 | CURRENT | VA-021, VA-022, VA-029 | 3 | AC-3 | Model/form/repository tests |
| FR-FORM-001…007 | CURRENT | VA-020, VA-025 | 3 | AC-3 | Validator boundary tests |
| FR-SEARCH-001…004 | CURRENT | VA-014 (clearing) | 1 | AC-4, AC-7 | Preference tests incl. logout |
| FR-IMG-001…005 | CURRENT | — (reuse in Check) | 5 | AC-6 | Existing photo tests + Check photo test |
| FR-CHECK-001 | PARTIAL | VA-001, VA-002 | 5 | AC-1, AC-2, AC-6 | Check flow tests (§5) |
| FR-CHECK-002…005 | PROPOSED (safety gate) | VA-002 | 5 (intake only) | AC-6 | Copy review: no diagnosis/triage claims |
| FR-LEARN-001 | PARTIAL | VA-007 | 6 | AC-1, AC-2 | Filter + article tests |
| FR-LEARN-002…003 | PROPOSED, stays | — | — | — | Local catalogue carries author/review fields if shown |
| FR-PROFILE-001…002 | CURRENT | VA-007, VA-014 | 1–2 | AC-1, AC-4 | Profile tile + logout tests |
| FR-VAX-001…002 | PROPOSED → implemented (D-2) | VA-009, VA-021, VA-022 | 3–4 | AC-2, AC-3 | Record CRUD + derived-state tests |
| FR-MED/REM/APT/HIST/SHARE/CMS | PROPOSED, stay | VA-005 (fake APT removed) | 4 | AC-2 | Assert absence of fake provider/booking UI |
| DATA-001…004 | CURRENT | VA-021 | 3 | AC-3, AC-7 | Model + rules tests |
| SEC-001…007 | CURRENT | VA-025, VA-028 | 3, 7 | AC-7 | Rules emulator tests; deploy checklist `05-…` |
| SEC-008 | PROPOSED, stays | — | — | — | No sharing feature ships |
| (Non-FR) hygiene/labels/CI/docs | — | VA-003, VA-023, VA-024, VA-026, VA-027 | 0, 7 | AC-7 | Grep gates + CI run on branch |
| (Non-FR) layout | SRS §3.11 usability | VA-017, VA-018, VA-019 | 7 | AC-5 | 320 px / 1.3× text tests |
| (Non-FR) error copy | SRS §3.6 | VA-029 | 3 | AC-7 | Sentinel-error test |

Every VA defect appears in exactly one phase row above; every CURRENT/PARTIAL SRS
requirement is either already satisfied (and protected by existing tests) or traced to a
phase. PROPOSED items are explicitly stayed or promoted — none is silently half-built.

## 5. Verification plan

Per phase, before merge:
1. `flutter analyze` clean; `flutter test` all green (existing 12 + new regression tests
   named in `03-…` for every defect closed in the phase).
2. Grep gates: no `onPressed: () {}` / `onTap: () {}` in `lib/`; no mock literals
   (`Haseeb`, `4.2 kg`, `Rabies Vaccine` dates, `2.1k`) outside test fixtures.
3. Manual smoke on web + Android against `vetaware-ai-a4` with a throwaway account:
   sign up → add pet (with photo, species, vaccination) → search → detail → edit →
   Check flow → Learn article → logout → login → data intact; second account sees none
   of the first account's pets.
4. Rules emulator tests for SEC-001…004 + new-field validation; owner deploys rules and
   hosting (`05-…` §6 checklist) and confirms the hosted URL + deep-link refresh.
5. Layout pass at 320×568 and 1.3× text scale on welcome/login/home/detail/check.

## 6. Risks and open questions

| Risk / question | Mitigation / owner decision needed |
|---|---|
| Vaccination list inside pet document vs subcollection (D-2) | Embedded list now; document the trigger to revisit (history size, querying by due date). |
| Existing production pets lack new fields | Nullable + "Not recorded" (D-3); no migration. |
| Check summary wording drifting into advice | Copy review against FR-CHECK-005; escalation-only language. |
| Rules change locking out old app versions | New fields optional in rules during transition; tighten after release. |
| Owner Gmail access to `vetaware-ai-a4` | Verify before Phase 7 deploy (`05-…` §2); nothing deploys without it. |
| Age decision D-1 not yet approved | Confirm 0–100 before Phase 3; otherwise flip form+rules together. |
