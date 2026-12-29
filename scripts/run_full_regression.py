#!/usr/bin/env python3
"""
Industry-standard compile-once-per-config full-chip regression orchestrator.

Key properties:
  - Compiles each hardware configuration bucket ("config") EXACTLY ONCE into
    <run_root>/<config>/simv, then runs every selected test/seed/firmware via
    runtime plusargs (+UVM_TESTNAME, +ntb_random_seed, +FW_HEX, +BOOT_ROM_HEX).
  - Isolates VCS compile, simulation, and URG invocations via
    scripts/run_eda_cgroup.sh to prevent host OOM on constrained VMs.
  - Defaults to serial execution (--jobs 1); supports --jobs N to run multiple
    simulations concurrently AFTER a config bucket finishes compiling.
  - Passes -no_save to every ./simv run to prevent VCS ASLR re-execution.
  - Assigns a unique -cm_name per invocation so VDB coverage never collides.
  - Produces summary.json, junit.xml, dashboard.md, and failed_tests.txt with
    exact one-line reproduction commands.
"""

from __future__ import annotations

import argparse
import concurrent.futures
import datetime
import glob
import json
import os
import re
import shlex
import subprocess
import sys
import time
import xml.etree.ElementTree as ET
from pathlib import Path
from typing import Any

ROOT_DIR = Path(__file__).resolve().parents[1]
DEFAULT_MANIFEST = ROOT_DIR / "tb/regression/regression_manifest.json"
EDA_RUNNER = ROOT_DIR / "scripts/run_eda_cgroup.sh"

VCS_FATAL_RE = re.compile(r"^(Error:|Error-\[|Fatal:|Fatal-\[)", re.MULTILINE)
UVM_ERR_LINE_RE = re.compile(r"^UVM_(ERROR|FATAL)\s+(@|/)", re.MULTILINE)
UVM_ERR_CNT_RE = re.compile(r"UVM_ERROR\s*:\s*(\d+)")
UVM_FAT_CNT_RE = re.compile(r"UVM_FATAL\s*:\s*(\d+)")


def shell_preamble() -> str:
    return (
        "set -euo pipefail\n"
        "export MODULES_PAGER=cat PAGER=cat TERM=dumb\n"
        "if [ -f /etc/profile.d/modules.sh ]; then\n"
        "  source /etc/profile.d/modules.sh\n"
        "  if [ -d /tool/module ]; then module use /tool/module; fi\n"
        "  module load vcs\n"
        "fi\n"
    )


def git_info() -> tuple[str, str]:
    try:
        sha = subprocess.check_output(
            ["git", "-C", str(ROOT_DIR), "rev-parse", "--short", "HEAD"],
            text=True,
            stderr=subprocess.DEVNULL,
        ).strip()
        branch = subprocess.check_output(
            ["git", "-C", str(ROOT_DIR), "branch", "--show-current"],
            text=True,
            stderr=subprocess.DEVNULL,
        ).strip() or "detached"
        return branch, sha
    except Exception:
        return "unknown", "unknown"


def expand_sources(patterns: list[str]) -> list[str]:
    out: list[str] = []
    seen: set[str] = set()
    for pat in patterns:
        abs_pat = str(ROOT_DIR / pat)
        matches = sorted(glob.glob(abs_pat)) if any(ch in pat for ch in "*?[") else [abs_pat]
        if not matches:
            raise FileNotFoundError(f"Source pattern matched no files: {pat}")
        for m in matches:
            if m not in seen:
                seen.add(m)
                out.append(m)
    return out


def wrap_eda(cmd: list[str], use_cgroup: bool) -> list[str]:
    if use_cgroup and EDA_RUNNER.exists() and os.access(EDA_RUNNER, os.X_OK):
        return [str(EDA_RUNNER), *cmd]
    return cmd


def run_bash_cmd(
    cmd: list[str],
    cwd: Path,
    log_path: Path | None = None,
    timeout_s: int | None = None,
    load_vcs: bool = True,
) -> tuple[int, float, bool]:
    cmd_str = " ".join(shlex.quote(c) for c in cmd)
    script = (shell_preamble() if load_vcs else "set -euo pipefail\n") + f"cd {shlex.quote(str(cwd))}\nexec {cmd_str}\n"
    t0 = time.monotonic()
    timed_out = False
    try:
        if log_path is not None:
            log_path.parent.mkdir(parents=True, exist_ok=True)
            with log_path.open("w", encoding="utf-8", errors="replace") as lf:
                proc = subprocess.run(
                    ["/bin/bash", "-c", script],
                    stdout=lf,
                    stderr=subprocess.STDOUT,
                    timeout=timeout_s,
                    check=False,
                )
            rc = proc.returncode
        else:
            proc = subprocess.run(
                ["/bin/bash", "-c", script],
                timeout=timeout_s,
                check=False,
            )
            rc = proc.returncode
    except subprocess.TimeoutExpired:
        rc = 124
        timed_out = True
        if log_path is not None:
            with log_path.open("a", encoding="utf-8") as lf:
                lf.write(f"\n[REGRESSION_TIMEOUT] exceeded {timeout_s}s\n")
    return rc, time.monotonic() - t0, timed_out


def expand_test_instances(
    manifest: dict[str, Any],
    suite_name: str,
    cfg_filter: set[str] | None,
    test_filter: set[str] | None,
    tag_filter: set[str] | None,
    rerun_ids: set[str] | None,
    seed_override: int | None,
    stress_seeds: list[int] | None,
    ral_seeds: list[int] | None,
) -> dict[str, list[dict[str, Any]]]:
    suite = manifest["suites"][suite_name]
    suite_tags = set(suite.get("tags", []))
    seed_groups: dict[str, list[int]] = {k: list(v) for k, v in suite.get("seed_groups", {}).items()}
    if stress_seeds is not None:
        seed_groups["stress"] = stress_seeds
    if ral_seeds is not None:
        seed_groups["ral"] = ral_seeds

    selected: dict[str, list[dict[str, Any]]] = {}
    for cfg_name, cfg in manifest["configs"].items():
        if cfg_filter and cfg_name not in cfg_filter:
            continue
        cases: list[dict[str, Any]] = []
        for t in cfg["tests"]:
            tags = set(t.get("tags", []))
            if rerun_ids is None:
                if not tag_filter and not (tags & suite_tags):
                    continue
                if tag_filter and not (tags & tag_filter):
                    continue
                if test_filter and t["id"] not in test_filter and t.get("uvm_test") not in test_filter:
                    continue
            sg = t.get("seed_group")
            if seed_override is not None:
                seeds = [seed_override]
            elif sg:
                seeds = seed_groups.get(sg, [1])
            else:
                seeds = t.get("seeds", [1])
            for seed in seeds:
                case_id = f"{t['id']}_s{seed}" if len(seeds) > 1 or sg else t["id"]
                if rerun_ids is not None and f"{cfg_name}:{case_id}" not in rerun_ids and case_id not in rerun_ids:
                    continue
                item = dict(t)
                item["case_id"] = case_id
                item["seed"] = seed
                cases.append(item)
        if cases:
            selected[cfg_name] = cases
    return selected


def ensure_firmware(fw_name: str, manifest: dict[str, Any], dry_run: bool) -> Path:
    fw_root = ROOT_DIR / manifest["defaults"]["fw_root"]
    specials = manifest.get("firmware_builds", {})
    if fw_name in specials:
        spec = specials[fw_name]
        if spec.get("type") == "custom_bootrom":
            out_dir = ROOT_DIR / spec["out_dir"]
            out_hex = ROOT_DIR / spec["out_hex"]
            if out_hex.exists():
                return out_hex
            if dry_run:
                return out_hex
            out_dir.mkdir(parents=True, exist_ok=True)
            cross = os.environ.get("CROSS_COMPILE", "mips64-linux-gnu-")
            cc = f"{cross}gcc"
            objcopy = f"{cross}objcopy"
            elf = out_dir / "boot_rom.elf"
            bin_f = out_dir / "boot_rom.bin"
            cmd_compile = [
                cc, "-mabi=32", "-mips32", "-EL", "-O2", "-ffreestanding", "-nostdlib",
                "-G", "0", "-mno-abicalls", "-fno-pic",
                "-T", str(ROOT_DIR / spec["ld_script"]),
                *(str(ROOT_DIR / s) for s in spec["sources"]),
                "-o", str(elf),
            ]
            rc, _, _ = run_bash_cmd(cmd_compile, ROOT_DIR, log_path=out_dir / "build.log", load_vcs=False)
            if rc != 0:
                raise RuntimeError(f"Failed to compile custom bootrom {fw_name} (see {out_dir / 'build.log'})")
            rc, _, _ = run_bash_cmd([objcopy, "-O", "binary", str(elf), str(bin_f)], ROOT_DIR, load_vcs=False)
            if rc != 0:
                raise RuntimeError(f"Failed objcopy for custom bootrom {fw_name}")
            rc, _, _ = run_bash_cmd(
                ["python3", str(ROOT_DIR / "tb/soc_test/fw/common/elf2hex.py"), str(bin_f), str(out_hex)],
                ROOT_DIR,
                load_vcs=False,
            )
            if rc != 0:
                raise RuntimeError(f"Failed elf2hex for custom bootrom {fw_name}")
            return out_hex
        src_name = spec["src_name"]
        out_dir = ROOT_DIR / spec["out_dir"]
    else:
        src_name = fw_name
        out_dir = fw_root / fw_name

    hex_path = out_dir / "firmware.hex"
    if hex_path.exists():
        return hex_path
    if dry_run:
        return hex_path
    out_dir.mkdir(parents=True, exist_ok=True)
    rc, _, _ = run_bash_cmd(
        ["make", "-C", str(ROOT_DIR / "tb/soc_test/fw"), f"FW_NAME={src_name}", f"OUT_DIR={out_dir}", "FW_BASE=firmware", "all"],
        ROOT_DIR,
        log_path=out_dir / "build.log",
        load_vcs=False,
    )
    if rc != 0 or not hex_path.exists():
        raise RuntimeError(f"Failed to build firmware '{fw_name}' (see {out_dir / 'build.log'})")
    return hex_path


def evaluate_log(log_path: Path, sim_rc: int, timed_out: bool, case: dict[str, Any]) -> tuple[bool, str]:
    if timed_out:
        return False, "TIMEOUT"
    if sim_rc != 0:
        return False, f"EXIT_{sim_rc}"
    txt = log_path.read_text(encoding="utf-8", errors="replace") if log_path.exists() else ""

    if VCS_FATAL_RE.search(txt):
        return False, "VCS_ERROR"
    if UVM_ERR_LINE_RE.search(txt):
        return False, "UVM_ERROR_LINE"

    for pat in case.get("fail_patterns", []):
        if re.search(pat, txt):
            return False, f"FAIL_PATTERN({pat})"

    mode = case["check"]
    if mode == "uvm":
        em = UVM_ERR_CNT_RE.findall(txt)
        fm = UVM_FAT_CNT_RE.findall(txt)
        if not em or not fm:
            return False, "MISSING_UVM_SUMMARY"
        if int(em[-1]) != 0 or int(fm[-1]) != 0:
            return False, f"UVM_COUNTS(err={em[-1]},fatal={fm[-1]})"
        return True, "PASS"

    if mode == "fw":
        if "REGRESSION_TEST_FAILED" in txt or "SoC Simulation Timeout" in txt:
            return False, "FW_FAIL_OR_WATCHDOG"
        em = UVM_ERR_CNT_RE.findall(txt)
        fm = UVM_FAT_CNT_RE.findall(txt)
        if (em and int(em[-1]) != 0) or (fm and int(fm[-1]) != 0):
            return False, "UVM_COUNTS_NONZERO"
        if "REGRESSION_TEST_SUCCESS" not in txt:
            return False, "MISSING_FW_PASS"
        return True, "PASS"

    if mode == "markers":
        if "REGRESSION_TEST_FAILED" in txt or "SoC Simulation Timeout" in txt:
            return False, "FW_FAIL_OR_WATCHDOG"
        for pat in case.get("pass_patterns", []):
            if pat not in txt:
                return False, f"MISSING_MARKER({pat})"
        return True, "PASS"

    return False, f"UNKNOWN_CHECK({mode})"


def build_compile_cmd(
    cfg_name: str,
    cfg: dict[str, Any],
    cfg_dir: Path,
    vdb_path: Path,
    enable_cov: bool,
    cov_metrics: str,
    vcs_jobs: int,
    use_cgroup: bool,
) -> list[str]:
    cmd = ["vcs", f"-j{vcs_jobs}", "-full64", "-sverilog", "-timescale=1ns/1ps"]
    cmd.extend(cfg.get("extra_vcs_args", []))
    for d in cfg.get("defines", []):
        cmd.append(f"+define+{d}")
    for inc in cfg.get("incdirs", []):
        cmd.append(f"+incdir+{ROOT_DIR / inc}")
    if enable_cov and cfg.get("cov_hier"):
        c_metrics = cfg.get("cov_metrics", cov_metrics)
        cmd.extend(["-cm", c_metrics, "-cm_dir", str(vdb_path), "-cm_hier", str(ROOT_DIR / cfg["cov_hier"])])
    if cfg.get("filelist"):
        cmd.extend(["-f", str(ROOT_DIR / cfg["filelist"])])
    cmd.extend(expand_sources(cfg.get("sources", [])))
    cmd.extend([
        f"-Mdir={cfg_dir / 'csrc'}",
        "-o", str(cfg_dir / "simv"),
        "-l", str(cfg_dir / "compile.log"),
    ])
    return wrap_eda(cmd, use_cgroup)


def write_junit(path: Path, results: list[dict[str, Any]], suite_name: str) -> None:
    root = ET.Element("testsuites", name=f"mips32_soc_{suite_name}")
    by_cfg: dict[str, list[dict[str, Any]]] = {}
    for r in results:
        by_cfg.setdefault(r["config"], []).append(r)
    for cfg_name, items in by_cfg.items():
        fails = sum(1 for i in items if i["status"] == "FAIL")
        tot_t = sum(i["duration_s"] for i in items)
        ts = ET.SubElement(
            root,
            "testsuite",
            name=cfg_name,
            tests=str(len(items)),
            failures=str(fails),
            time=f"{tot_t:.2f}",
        )
        for i in items:
            tc = ET.SubElement(
                ts,
                "testcase",
                classname=cfg_name,
                name=i["case_id"],
                time=f"{i['duration_s']:.2f}",
            )
            if i["status"] == "FAIL":
                fail = ET.SubElement(tc, "failure", message=i["reason"])
                fail.text = f"Log: {i['log']}\nRepro: {i['repro']}"
            elif i["status"] == "SKIP":
                ET.SubElement(tc, "skipped", message=i["reason"])
    ET.indent(root, space="  ")
    ET.ElementTree(root).write(path, encoding="utf-8", xml_declaration=True)


def write_dashboard(path: Path, summary: dict[str, Any]) -> None:
    lines = [
        f"# Full-Chip Regression Dashboard (`{summary['suite']}`)",
        "",
        f"- **Branch / Commit**: `{summary['branch']}` @ `{summary['commit']}`",
        f"- **Timestamp (UTC)**: `{summary['timestamp_utc']}`",
        f"- **Coverage Enabled**: `{summary['enable_cov']}`",
        f"- **Compile Buckets**: `{len(summary['configs'])}` (compile-once per config)",
        f"- **Tests**: **{summary['passed']}/{summary['total']} PASS**, **{summary['failed']} FAIL**, {summary['skipped']} SKIP",
        f"- **Total Wall Time**: `{summary['total_duration_s']:.1f}s`",
        "",
        "## Compile Buckets",
        "",
        "| Config Bucket | Compile | Compile (s) | Tests | Passed | Failed | Coverage Report |",
        "|---|---|---:|---:|---:|---:|---|",
    ]
    for c in summary["configs"]:
        cov_s = f"`{c['cov_report']}`" if c.get("cov_report") else "--"
        lines.append(
            f"| `{c['name']}` | **{c['compile_status']}** | {c['compile_duration_s']:.1f} | "
            f"{c['total']} | {c['passed']} | {c['failed']} | {cov_s} |"
        )
    failed = [r for r in summary["results"] if r["status"] == "FAIL"]
    if failed:
        lines.extend([
            "",
            "## Failures & Reproduction Commands",
            "",
            "| Config | Case | Seed | Reason | Log | Repro |",
            "|---|---|---:|---|---|---|",
        ])
        for r in failed:
            lines.append(
                f"| `{r['config']}` | `{r['case_id']}` | {r['seed']} | `{r['reason']}` | "
                f"`{r['log']}` | `{r['repro']}` |"
            )
    path.write_text("\n".join(lines) + "\n", encoding="utf-8")


def main() -> int:
    ap = argparse.ArgumentParser(description="Compile-once-per-config full-chip regression runner")
    ap.add_argument("--manifest", type=Path, default=DEFAULT_MANIFEST)
    ap.add_argument("--suite", default="full", help="Suite name from manifest (smoke|pr|full|nightly)")
    ap.add_argument("--run-root", type=Path, default=None)
    ap.add_argument("--config", action="append", default=None, help="Filter to specific compile config bucket(s)")
    ap.add_argument("--test", action="append", default=None, help="Filter to specific test id(s) or UVM test name(s)")
    ap.add_argument("--tag", action="append", default=None, help="Filter to test tag(s)")
    ap.add_argument("--rerun-failed", type=Path, default=None, help="Path to failed_tests.txt or summary.json")
    ap.add_argument("--seed", type=int, default=None, help="Override seed for all selected tests")
    ap.add_argument("--stress-seeds", default=None, help="Space-separated stress seeds override")
    ap.add_argument("--ral-seeds", default=None, help="Space-separated RAL bit-bash seeds override")
    ap.add_argument("--cov", dest="cov", action="store_true", default=True, help="Enable VCS coverage collection (default)")
    ap.add_argument("--no-cov", dest="cov", action="store_false", help="Disable coverage collection for fast sanity")
    ap.add_argument("--reuse-compile", action="store_true", help="Reuse existing simv if already built")
    ap.add_argument("--jobs", type=int, default=1, help="Parallel simulation jobs within a compiled bucket (default: 1)")
    ap.add_argument("--vcs-jobs", type=int, default=1, help="VCS parallel codegen jobs -jN (default: 1)")
    ap.add_argument("--no-cgroup", action="store_true", help="Disable scripts/run_eda_cgroup.sh wrapper")
    ap.add_argument("--fail-fast", action="store_true", help="Stop immediately on first failed test")
    ap.add_argument("--dry-run", action="store_true", help="Print compile buckets and test plan without running VCS")
    ap.add_argument("--list", action="store_true", help="List available suites, configs, and test counts")
    args = ap.parse_args()

    manifest = json.loads(args.manifest.read_text(encoding="utf-8"))
    if args.suite not in manifest["suites"]:
        print(f"ERROR: unknown suite '{args.suite}'. Available: {', '.join(manifest['suites'])}", file=sys.stderr)
        return 2

    if args.list:
        print("Suites:", ", ".join(manifest["suites"].keys()))
        print("Configs:")
        for cname, cfg in manifest["configs"].items():
            print(f"  - {cname}: {len(cfg['tests'])} test definitions ({cfg['description']})")
        return 0

    rerun_ids: set[str] | None = None
    if args.rerun_failed:
        raw = args.rerun_failed.read_text(encoding="utf-8").strip()
        if args.rerun_failed.suffix == ".json":
            data = json.loads(raw)
            rerun_ids = {f"{r['config']}:{r['case_id']}" for r in data.get("results", []) if r.get("status") == "FAIL"}
        else:
            rerun_ids = {ln.strip() for ln in raw.splitlines() if ln.strip() and not ln.startswith("#")}
        if not rerun_ids:
            print("No failed tests found to rerun.")
            return 0

    stress_seeds = [int(x) for x in args.stress_seeds.split()] if args.stress_seeds else None
    ral_seeds = [int(x) for x in args.ral_seeds.split()] if args.ral_seeds else None
    cfg_filter = set(args.config) if args.config else None
    test_filter = set(args.test) if args.test else None
    tag_filter = set(args.tag) if args.tag else None

    selected = expand_test_instances(
        manifest, args.suite, cfg_filter, test_filter, tag_filter,
        rerun_ids, args.seed, stress_seeds, ral_seeds,
    )
    if not selected:
        print("ERROR: filters matched 0 tests.", file=sys.stderr)
        return 2

    run_root = (args.run_root or (ROOT_DIR / "build/regression" / args.suite)).resolve()
    run_root.mkdir(parents=True, exist_ok=True)
    cov_metrics = manifest["defaults"]["cov_metrics"]
    default_timeout = int(manifest["defaults"]["timeout_s"])
    use_cgroup = not args.no_cgroup

    total_cases = sum(len(v) for v in selected.values())
    print(f"=== Full-Chip Regression: suite={args.suite} buckets={len(selected)} cases={total_cases} cov={int(args.cov)} jobs={args.jobs} ===")
    for cname, cases in selected.items():
        print(f"  [{cname}] 1 compile -> {len(cases)} case(s)")

    if args.dry_run:
        for cname, cases in selected.items():
            cfg = manifest["configs"][cname]
            vdb_path = run_root / cname / "simv.vdb"
            cmd = build_compile_cmd(cname, cfg, run_root / cname, vdb_path, args.cov, cov_metrics, args.vcs_jobs, use_cgroup)
            print(f"\n[DRY_RUN COMPILE] {cname}: {' '.join(shlex.quote(x) for x in cmd[:12])} ...")
            for c in cases:
                print(f"  [DRY_RUN RUN] {cname}:{c['case_id']} seed={c['seed']} fw={c.get('fw') or c.get('bootrom') or cfg.get('default_fw', '-')}")
        return 0

    t_all = time.monotonic()
    cfg_summaries: list[dict[str, Any]] = []
    all_results: list[dict[str, Any]] = []
    stop_all = False

    # Pre-build required firmwares / custom bootroms
    needed_fws: set[str] = set()
    for cname, cases in selected.items():
        cfg = manifest["configs"][cname]
        for c in cases:
            if c.get("bootrom"):
                needed_fws.add(c["bootrom"])
            elif c.get("fw"):
                needed_fws.add(c["fw"])
            elif cfg.get("default_fw"):
                needed_fws.add(cfg["default_fw"])

    fw_paths: dict[str, Path] = {}
    for fw in sorted(needed_fws):
        print(f"[FW] Ensuring firmware artifact: {fw}")
        fw_paths[fw] = ensure_firmware(fw, manifest, dry_run=False)

    for cname, cases in selected.items():
        if stop_all:
            break
        cfg = manifest["configs"][cname]
        cfg_dir = run_root / cname
        logs_dir = cfg_dir / "logs"
        vdb_path = cfg_dir / "simv.vdb"
        simv_path = cfg_dir / "simv"
        logs_dir.mkdir(parents=True, exist_ok=True)

        # 1. Compile ONCE per hardware configuration bucket
        if args.reuse_compile and simv_path.exists():
            compile_status, compile_dur = "REUSED", 0.0
            print(f"\n=== [{cname}] Reusing compiled simv: {simv_path} ===")
        else:
            if args.cov and vdb_path.exists():
                subprocess.run(["rm", "-rf", str(vdb_path)], check=True)
            print(f"\n=== [{cname}] Compiling ONCE for {len(cases)} case(s) (cov={int(args.cov)}) ===")
            comp_cmd = build_compile_cmd(cname, cfg, cfg_dir, vdb_path, args.cov, cov_metrics, args.vcs_jobs, use_cgroup)
            rc, compile_dur, timed_out = run_bash_cmd(
                comp_cmd, ROOT_DIR, log_path=cfg_dir / "compile.log", timeout_s=600, load_vcs=True
            )
            if rc != 0:
                compile_status = "TIMEOUT" if timed_out else "FAIL"
                print(f"  -> COMPILE {compile_status} ({compile_dur:.1f}s) see {cfg_dir / 'compile.log'}")
                for c in cases:
                    all_results.append({
                        "config": cname,
                        "case_id": c["case_id"],
                        "seed": c["seed"],
                        "status": "FAIL",
                        "reason": f"COMPILE_{compile_status}",
                        "duration_s": 0.0,
                        "log": str(cfg_dir / "compile.log"),
                        "repro": f"python3 scripts/run_full_regression.py --suite {args.suite} --config {cname} --test {c['id']}",
                    })
                cfg_summaries.append({
                    "name": cname,
                    "compile_status": compile_status,
                    "compile_duration_s": compile_dur,
                    "total": len(cases),
                    "passed": 0,
                    "failed": len(cases),
                    "cov_report": "",
                })
                if args.fail_fast:
                    stop_all = True
                continue
            compile_status = "PASS"
            print(f"  -> COMPILE PASS ({compile_dur:.1f}s)")

        # 2. Execute all cases against the single compiled simv
        def run_one(idx: int, c: dict[str, Any]) -> dict[str, Any]:
            case_id = c["case_id"]
            seed = c["seed"]
            log_file = logs_dir / f"{idx:03d}_{case_id}.log"
            sim_cmd = [str(simv_path), "-no_save"]
            if c.get("uvm_test"):
                sim_cmd.extend([f"+UVM_TESTNAME={c['uvm_test']}", "+UVM_VERBOSITY=UVM_LOW", f"+ntb_random_seed={seed}"])
            if c.get("bootrom"):
                sim_cmd.append(f"+BOOT_ROM_HEX={fw_paths[c['bootrom']]}")
            else:
                fw_key = c.get("fw") or cfg.get("default_fw")
                if fw_key:
                    sim_cmd.append(f"+FW_HEX={fw_paths[fw_key]}")
            flash = c.get("flash_image") or cfg.get("default_flash_image")
            if flash:
                sim_cmd.append(f"+FLASH_IMAGE={ROOT_DIR / flash}")
            sim_cmd.extend(c.get("extra_sim_args", []))
            if args.cov and cfg.get("cov_hier"):
                c_metrics = cfg.get("cov_metrics", cov_metrics)
                cm_name = re.sub(r"[^A-Za-z0-9_]", "_", f"{idx:03d}_{case_id}")
                sim_cmd.extend(["-cm", c_metrics, "-cm_dir", str(vdb_path), "-cm_name", cm_name])
            sim_cmd.extend(["-l", str(log_file)])

            timeout_s = int(c.get("timeout_s", default_timeout))
            wrapped = wrap_eda(sim_cmd, use_cgroup)
            rc, dur, timed_out = run_bash_cmd(wrapped, cfg_dir, log_path=None, timeout_s=timeout_s, load_vcs=True)
            ok, reason = evaluate_log(log_file, rc, timed_out, c)
            repro = (
                f"python3 scripts/run_full_regression.py --suite {args.suite} --config {cname} "
                f"--test {c['id']} --seed {seed} --reuse-compile --run-root {run_root}"
            )
            return {
                "config": cname,
                "case_id": case_id,
                "seed": seed,
                "status": "PASS" if ok else "FAIL",
                "reason": reason,
                "duration_s": round(dur, 2),
                "log": str(log_file),
                "repro": repro,
            }

        cfg_results: list[dict[str, Any]] = []
        if args.jobs <= 1:
            for idx, c in enumerate(cases, 1):
                res = run_one(idx, c)
                cfg_results.append(res)
                print(f"  [{idx:02d}/{len(cases):02d}] {cname}:{res['case_id']} seed={res['seed']} -> {res['status']} ({res['duration_s']:.1f}s) {'' if res['status'] == 'PASS' else res['reason']}")
                if res["status"] == "FAIL" and args.fail_fast:
                    stop_all = True
                    break
        else:
            with concurrent.futures.ThreadPoolExecutor(max_workers=args.jobs) as ex:
                futs = [ex.submit(run_one, idx, c) for idx, c in enumerate(cases, 1)]
                for fut in concurrent.futures.as_completed(futs):
                    res = fut.result()
                    cfg_results.append(res)
                    print(f"  [{len(cfg_results):02d}/{len(cases):02d}] {cname}:{res['case_id']} seed={res['seed']} -> {res['status']} ({res['duration_s']:.1f}s) {'' if res['status'] == 'PASS' else res['reason']}")

        cfg_results.sort(key=lambda r: r["case_id"])
        all_results.extend(cfg_results)

        # 3. Generate per-config URG coverage report if enabled
        cov_report = ""
        if args.cov and cfg.get("cov_hier") and vdb_path.exists():
            c_metrics = cfg.get("cov_metrics", cov_metrics)
            rep_dir = cfg_dir / "urgReport"
            urg_cmd = wrap_eda(["urg", "-full64", "-lca", "-dir", str(vdb_path), "-metric", c_metrics, "-format", "text", "-report", str(rep_dir)], use_cgroup)
            urc, _, _ = run_bash_cmd(urg_cmd, cfg_dir, log_path=cfg_dir / "urg.log", timeout_s=300, load_vcs=True)
            if urc == 0 and (rep_dir / "dashboard.txt").exists():
                cov_report = str(rep_dir)

        c_pass = sum(1 for r in cfg_results if r["status"] == "PASS")
        c_fail = sum(1 for r in cfg_results if r["status"] == "FAIL")
        cfg_summaries.append({
            "name": cname,
            "compile_status": compile_status,
            "compile_duration_s": round(compile_dur, 2),
            "total": len(cfg_results),
            "passed": c_pass,
            "failed": c_fail,
            "cov_report": cov_report,
        })

    branch, sha = git_info()
    passed = sum(1 for r in all_results if r["status"] == "PASS")
    failed = sum(1 for r in all_results if r["status"] == "FAIL")
    skipped = sum(1 for r in all_results if r["status"] == "SKIP")
    summary = {
        "schema": "mips32_soc_regression_summary_v1",
        "suite": args.suite,
        "branch": branch,
        "commit": sha,
        "timestamp_utc": datetime.datetime.now(datetime.timezone.utc).isoformat(),
        "enable_cov": args.cov,
        "total": len(all_results),
        "passed": passed,
        "failed": failed,
        "skipped": skipped,
        "total_duration_s": round(time.monotonic() - t_all, 2),
        "configs": cfg_summaries,
        "results": all_results,
    }

    (run_root / "summary.json").write_text(json.dumps(summary, indent=2) + "\n", encoding="utf-8")
    write_junit(run_root / "junit.xml", all_results, args.suite)
    write_dashboard(run_root / "dashboard.md", summary)
    failed_lines = [f"{r['config']}:{r['case_id']}" for r in all_results if r["status"] == "FAIL"]
    (run_root / "failed_tests.txt").write_text("\n".join(failed_lines) + ("\n" if failed_lines else ""), encoding="utf-8")

    print("\n" + (run_root / "dashboard.md").read_text(encoding="utf-8"))
    print(f"Artifacts: summary.json, junit.xml, dashboard.md, failed_tests.txt -> {run_root}")
    return 0 if failed == 0 else 1


if __name__ == "__main__":
    raise SystemExit(main())
