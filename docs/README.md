# SoC Refactor Docs

This directory contains the current RTL contract, functional evidence,
verification gates, and supporting architecture records.

Start here:
- `docs/RELEASE_BASELINE.md` (single-source-of-truth baseline release tracker & open risks)
- `docs/product_config_matrix.md` (compile-time macro classification & product feature matrix)
- `docs/target_architecture.md`
- `docs/address_map.md`
- `docs/functional_completeness_plan.md`
- `docs/functional_evidence_registry.md`
- `docs/repo_layout.md`
- `docs/vplan.md`
- `docs/coverage_plan.md`
- `docs/signoff_criteria.md`
- `docs/commercial_coverage_report.md` (77-module Pure-RTL Tier-A + 41/41 functional coverage closure)
- `docs/frontend_signoff_checklist.md` (Gate A–F frontend signoff tracker)
- `docs/frontend_verification_gap_review.md` (commercial SoC gap review)
- `docs/qemu_reference_model.md` (verified custom `mips32-soc-ref` QEMU model identity and closure evidence)

Module contracts are under `docs/block_specs/`. Temporary execution logs are
under `docs/tmp/`, and historical architecture, session notes, and superseded
closure/fix plans (`rtl_linux_differential_fix_plan*.md`, etc.) are under
`docs/archive/`; neither `docs/tmp/` nor `docs/archive/` is signoff authority.
