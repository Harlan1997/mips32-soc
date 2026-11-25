#!/usr/bin/env python3
"""Negative and positive tests for the Linux differential contract checker."""

import json
import subprocess
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
CHECKER = ROOT / "scripts/validate_linux_differential.py"


def run(*args):
    return subprocess.run(["python3", str(CHECKER), *args],
                          text=True, capture_output=True)


def manifest_args():
    return [
        "--set", "git_commit=test",
        "--set", "git_dirty_status_hash=dirty",
        "--set", "entropy_mode=deterministic",
        "--set", "entropy_seed_id=seed-a",
        "--set", "entropy_seed_width=256",
        "--set", "entropy_contract_version=uhi-rng-v1",
        "--set", "qemu_machine=mips32-soc-ref",
        "--set", "rtl_defines=SOC_MMU_ENABLE=1",
        "--set", "linux_cmdline=console=null",
        "--set", "retire_bound=3",
        "--set", "cycle_bound=100",
        "--set", "timeout_bound=2s",
        "--set", "terminal_condition=record_bound",
        "--set", "qemu_sha256=qemu",
        "--set", "qemu_plugin_sha256=plugin",
        "--set", "rtl_simulator_sha256=sim",
        "--set", "rtl_source_identity_sha256=rtl",
        "--set", "kernel_sha256=kernel",
        "--set", "dtb_sha256=dtb",
        "--set", "bootrom_sha256=bootrom",
        "--set", "ddr_image_sha256=ddr",
        "--set", "root_image_sha256=unused",
    ]


def record(sequence):
    return {
        "retire_seq": sequence, "schema": "00010000", "pc": "80000000",
        "instr": "00000000", "next_pc": "80000004", "gpr_we": 0,
        "gpr_addr": 0, "gpr_data": "00000000", "cp0_we": 0, "cp0_addr": 0,
        "cp0_sel": 0, "cp0_data": "00000000", "fpr_state": "0" * 256,
        "fcsr_state": "00000000", "mem_valid": 0, "mem_read": 0,
        "mem_write": 0, "mem_addr": "00000000", "mem_wdata": "00000000",
        "mem_be": "f", "mem_rdata": "xxxxxxxx", "except": 0,
        "except_code": 0, "bd": 0, "eret": 0,
    }


def main():
    with tempfile.TemporaryDirectory() as directory:
        root = Path(directory)
        manifest = root / "manifest.json"
        result = run("create", "--output", str(manifest), *manifest_args())
        assert result.returncode == 0, result.stderr
        assert run("validate-manifest", str(manifest)).returncode == 0

        valid = root / "valid.jsonl"
        valid.write_text("\n".join(json.dumps(record(i)) for i in range(3)) + "\n")
        assert run("validate-trace", str(valid), "--max-records", "3",
                   "--exact-records", "3").returncode == 0

        for name, records in {
            "reordered": [record(0), record(2)],
            "duplicate": [record(0), record(0)],
            "missing": [dict(record(0), **{"pc": "bad"})],
        }.items():
            fixture = root / f"{name}.jsonl"
            fixture.write_text("\n".join(json.dumps(item) for item in records) + "\n")
            assert run("validate-trace", str(fixture), "--max-records", "3").returncode != 0

        malformed = root / "malformed.jsonl"
        malformed.write_text("{\n")
        assert run("validate-trace", str(malformed), "--max-records", "3").returncode != 0

        # Full-closure manifest positive & negative tests
        full_args = [
            *manifest_args(),
            "--set", "trace_schema=00020000",
            "--set", "rtl_sim_seed=1",
            "--set", "rtl_records=1042",
            "--set", "rtl_produced=1042",
            "--set", "qemu_records=1000",
            "--set", "compared_records=1000",
            "--set", "rtl_unpaired_records=42",
            "--set", "qemu_unpaired_records=0",
            "--set", "rtl_alignment_summary=first_pc_prefix:23,rtl_sync_exception_redirect:19",
            "--set", "qemu_alignment_summary=none",
            "--set", "irq_schedule_entries=10",
            "--set", "irq_schedule_released=10",
            "--set", "cp0_ti_pending_schedule_entries=9",
            "--set", "cp0_ti_pending_schedule_consumed=9",
            "--set", "cp0_count_schedule_entries=50",
            "--set", "cp0_count_schedule_consumed=50",
            "--set", "cp0_random_schedule_entries=5",
            "--set", "cp0_random_schedule_consumed=5",
            "--set", "uart_apb_schedule_entries=100",
            "--set", "uart_apb_schedule_consumed=100",
            "--set", "cp0_count_seq_resync_max_lag=0",
            "--set", "qemu_stream_state_resync_drops=0",
            "--set", "qemu_stream_event_resync_drops=0",
            "--set", "marker_recovered=0",
            "--set", "rtl_terminal_stop_complete=1",
            "--set", "rtl_marker_validation_pass=1",
            "--set", "qemu_marker_validation_pass=1",
        ]
        # Replace terminal_condition=record_bound with terminal_marker
        full_args = [
            ("terminal_condition=terminal_marker" if a == "terminal_condition=record_bound" else a)
            for a in full_args
        ]
        full_manifest = root / "full_manifest.json"
        res_full = run("create", "--output", str(full_manifest), *full_args)
        assert res_full.returncode == 0, res_full.stderr
        assert run("validate-manifest", str(full_manifest)).returncode == 0

        # Negative cases: marker_recovered=1, rtl_produced mismatch, stream drop, incomplete nonblocking defines
        base_full = json.loads(full_manifest.read_text(encoding="utf-8"))
        for bad_name, overrides in (
            ("marker_recovered", {"marker_recovered": "1"}),
            ("rtl_produced_mismatch", {"rtl_produced": "1041"}),
            ("stream_state_drop", {"qemu_stream_state_resync_drops": "1"}),
            ("count_resync_lag", {"cp0_count_seq_resync_max_lag": "1"}),
            ("missing_nb_defines", {"rtl_vcs_extra_args": "+define+SOC_L1_NONBLOCKING_ENABLE=1"}),
        ):
            bad_path = root / f"bad_{bad_name}.json"
            bad_obj = dict(base_full, **overrides)
            bad_path.write_text(json.dumps(bad_obj, indent=2) + "\n", encoding="utf-8")
            assert run("validate-manifest", str(bad_path)).returncode != 0, f"expected fail for {bad_name}"

        # Nonblocking with all 7 required AGENTS.md defines must pass
        nb_ok = dict(base_full, rtl_vcs_extra_args=(
            "+define+SOC_L1_NONBLOCKING_ENABLE=1 +define+SOC_CPU_NONBLOCKING_ENABLE=1 "
            "+define+SOC_ROB_FIFO_ENABLE=1 +define+SOC_L1_NONBLOCKING_DDR_ENABLE=1 "
            "+define+TB_L1_NONBLOCKING +define+TB_LINUX_DIFF_UART_TIMING=1 +define+SOC_FAST_SIM"
        ))
        nb_ok_path = root / "nb_ok.json"
        nb_ok_path.write_text(json.dumps(nb_ok, indent=2) + "\n", encoding="utf-8")
        assert run("validate-manifest", str(nb_ok_path)).returncode == 0

        # Marker validator must accept both concurrent YIELD/EXEC orderings and reject fatal logs
        marker_validator = ROOT / "scripts/validate_qemu_linux_terminal.py"
        prefix = "\n".join([
            "MIPS32_SOC_LINUX_BOOT_SUCCESS",
            "MIPS32_SOC_LINUX_GPIO_SUCCESS",
            "MIPS32_SOC_LINUX_MPROTECT_FAULT_SUCCESS",
            "MIPS32_SOC_LINUX_MPROTECT_SUCCESS",
            "MIPS32_SOC_LINUX_BRK_SUCCESS",
            "MIPS32_SOC_LINUX_SLEEP_SUCCESS",
            "MIPS32_SOC_LINUX_MMAP_SUCCESS",
        ])
        suffix = "\n".join([
            "MIPS32_SOC_LINUX_WAIT_STATUS_SUCCESS",
            "MIPS32_SOC_LINUX_FORK_WAIT_SUCCESS",
            "MIPS32_SOC_LINUX_TERMINAL",
        ])
        for order_name, middle in (
            ("yield_first", "MIPS32_SOC_LINUX_YIELD_SUCCESS\nMIPS32_SOC_LINUX_EXEC_SUCCESS"),
            ("exec_first", "MIPS32_SOC_LINUX_EXEC_SUCCESS\nMIPS32_SOC_LINUX_YIELD_SUCCESS"),
        ):
            log_p = root / f"{order_name}.log"
            log_p.write_text(f"{prefix}\n{middle}\n{suffix}\n", encoding="utf-8")
            r = subprocess.run(
                ["python3", str(marker_validator), "--text-log", str(log_p), "--name", order_name],
                text=True, capture_output=True,
            )
            assert r.returncode == 0, r.stderr
        bad_fatal = root / "bad_fatal.log"
        bad_fatal.write_text(
            f"{prefix}\nMIPS32_SOC_LINUX_YIELD_SUCCESS\nKernel panic - not syncing\n"
            f"MIPS32_SOC_LINUX_EXEC_SUCCESS\n{suffix}\n",
            encoding="utf-8",
        )
        assert subprocess.run(
            ["python3", str(marker_validator), "--text-log", str(bad_fatal)],
            text=True, capture_output=True,
        ).returncode != 0
    print("validate_linux_differential tests: PASS")


if __name__ == "__main__":
    main()
