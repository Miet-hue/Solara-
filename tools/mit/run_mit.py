#!/usr/bin/env python3
"""MIT: deterministic headless QA runner for SOLARA's Godot test suites."""
from __future__ import annotations
import argparse
import codecs
import json
import os
import re
import selectors
import subprocess
import sys
import time
from datetime import datetime, timezone
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
TESTS = [
    ("mit_auditor", "tests/mit_auditor_test.gd", 90),
    ("input_settings", "tests/input_settings_test.gd", 120),
    ("character_animation", "tests/character_animation_test.gd", 60),
    ("character_asset_import", "tests/character_asset_import_test.gd", 90),
    ("tool_models", "tests/tool_models_test.gd", 60),
    ("character_tools_integration", "tests/character_tools_test.gd", 120),
    ("camera_modes", "tests/camera_modes_test.gd", 60),
    ("hotbar_hud", "tests/hotbar_hud_test.gd", 90),
    ("mobile_controls", "tests/mobile_controls_test.gd", 90),
    ("world_distribution", "tests/world_distribution_test.gd", 90),
    ("character_selection", "tests/character_selection_test.gd", 90),
    ("terrain_vegetation_physics", "tests/terrain_vegetation_physics_test.gd", 240),
    ("performance_profile", "tests/performance_profile_test.gd", 60),
    ("build", "tests/build_test.gd", 360),
    ("loot", "tests/loot_test.gd", 360),
    ("backpack", "tests/backpack_test.gd", 120),
    ("mining", "tests/mining_test.gd", 180),
    ("survival", "tests/survival_test.gd", 420),
]


def run_process(name: str, command: list[str], log_path: Path, timeout: int) -> dict:
    """Run one suite with live output, heartbeat and a hard per-suite timeout."""
    started = time.monotonic()
    print(f"MIT: INICIANDO {name} (limite={timeout}s)", flush=True)
    output_parts: list[str] = []
    decoder = codecs.getincrementaldecoder("utf-8")("replace")
    last_activity = started
    timed_out = False
    log_path.parent.mkdir(parents=True, exist_ok=True)
    try:
        with log_path.open("w", encoding="utf-8") as log:
            process = subprocess.Popen(command, cwd=ROOT, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, bufsize=0)
            assert process.stdout is not None
            selector = selectors.DefaultSelector()
            selector.register(process.stdout, selectors.EVENT_READ)
            deadline = started + timeout
            while True:
                now = time.monotonic()
                if now >= deadline:
                    timed_out = True
                    process.kill()
                    break
                events = selector.select(timeout=min(5.0, max(0.1, deadline - now)))
                if events:
                    chunk = os.read(process.stdout.fileno(), 8192)
                    if chunk:
                        text = decoder.decode(chunk)
                        output_parts.append(text)
                        log.write(text)
                        log.flush()
                        sys.stdout.write(text)
                        sys.stdout.flush()
                        last_activity = time.monotonic()
                    elif process.poll() is not None:
                        break
                elif process.poll() is not None:
                    break
                elif time.monotonic() - last_activity >= 30:
                    print(f"MIT: AINDA EXECUTANDO {name} — {int(time.monotonic() - started)}s sem nova saída", flush=True)
                    last_activity = time.monotonic()
            tail = decoder.decode(b"", final=True)
            if tail:
                output_parts.append(tail)
                log.write(tail)
                sys.stdout.write(tail)
                sys.stdout.flush()
            if timed_out:
                process.wait(timeout=10)
                log.write(f"\nMIT: TIMEOUT após {timeout}s\n")
            else:
                process.wait(timeout=10)
            selector.close()
        output = "".join(output_parts)
        passed_checks = len(re.findall(r"\bPASS\b", output))
        failed_checks = len(re.findall(r"\bFAIL\b", output))
        script_error = bool(re.search(r"(SCRIPT ERROR|Parse Error|ERROR: Failed loading resource)", output))
        passed = not timed_out and process.returncode == 0 and failed_checks == 0 and not script_error
        status = "passed" if passed else ("timeout" if timed_out else "failed")
        result = {"name": name, "status": status, "exit_code": None if timed_out else process.returncode,
                  "duration_seconds": round(time.monotonic() - started, 2),
                  "passed_checks": passed_checks, "failed_checks": failed_checks,
                  "log": str(log_path.relative_to(ROOT)), "tail": output[-4000:]}
        print(f"MIT: {status.upper()} {name} — {result['duration_seconds']}s", flush=True)
        return result
    except Exception as exc:
        message = f"MIT: ERRO NO EXECUTOR {name}: {type(exc).__name__}: {exc}"
        with log_path.open("a", encoding="utf-8") as log:
            log.write("\n" + message + "\n")
        print(message, flush=True)
        return {"name": name, "status": "failed", "exit_code": 1,
                "duration_seconds": round(time.monotonic() - started, 2),
                "passed_checks": 0, "failed_checks": 1,
                "log": str(log_path.relative_to(ROOT)), "tail": message}

def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--godot", default=os.environ.get("GODOT_BIN", "godot"))
    parser.add_argument("--output-dir", default="build/mit")
    parser.add_argument("--skip-multiplayer", action="store_true")
    args = parser.parse_args()
    output_dir = (ROOT / args.output_dir).resolve()
    output_dir.mkdir(parents=True, exist_ok=True)
    godot = args.godot
    results: list[dict] = []

    required = ["project.godot", "scenes/main.tscn", "scripts/world.gd",
                "scripts/mit_auditor.gd", "tests/build_test.gd",
                "tests/loot_test.gd", "tests/survival_test.gd"]
    missing = [item for item in required if not (ROOT / item).is_file()]
    results.append({"name": "repository_integrity", "status": "passed" if not missing else "failed",
                    "exit_code": 0 if not missing else 1, "duration_seconds": 0,
                    "passed_checks": len(required) - len(missing), "failed_checks": len(missing),
                    "missing_files": missing})

    results.append(run_process(
        "godot_project_validation",
        [godot, "--headless", "--path", str(ROOT), "--editor", "--quit"],
        output_dir / "project-validation.log", 180))

    for index, (name, script, timeout) in enumerate(TESTS, start=1):
        print(f"MIT: SUÍTE {index}/{len(TESTS)} — {name}", flush=True)
        results.append(run_process(
            name, [godot, "--headless", "--path", str(ROOT), "--fixed-fps", "60", "-s", script],
            output_dir / f"{name}.log", timeout))

    if not args.skip_multiplayer:
        host_log = output_dir / "multiplayer-host.log"
        client_log = output_dir / "multiplayer-client.log"
        host_command = [godot, "--headless", "--path", str(ROOT), "--fixed-fps", "60", "-s", "tests/mp_host.gd"]
        client_command = [godot, "--headless", "--path", str(ROOT), "--fixed-fps", "60", "-s", "tests/mp_client.gd"]
        started = time.monotonic()
        host = subprocess.Popen(host_command, cwd=ROOT, text=True, stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
        time.sleep(1.5)
        client_result = run_process("multiplayer_client", client_command, client_log, 180)
        try:
            host_output, _ = host.communicate(timeout=90)
        except subprocess.TimeoutExpired:
            host.kill()
            host_output, _ = host.communicate()
            host_output += "\nMIT: HOST TIMEOUT\n"
        host_output = host_output or ""
        host_log.write_text(host_output, encoding="utf-8")
        host_failed = host.returncode != 0 or bool(re.search(r"\bFAIL\b|SCRIPT ERROR|Parse Error", host_output))
        results.append({"name": "multiplayer_host", "status": "failed" if host_failed else "passed",
                        "exit_code": host.returncode, "duration_seconds": round(time.monotonic() - started, 2),
                        "passed_checks": len(re.findall(r"\bPASS\b", host_output)),
                        "failed_checks": len(re.findall(r"\bFAIL\b", host_output)),
                        "log": str(host_log.relative_to(ROOT)), "tail": host_output[-4000:]})
        results.append(client_result)

    passed_suites = sum(1 for item in results if item["status"] == "passed")
    total_suites = len(results)
    score = round(100 * passed_suites / max(1, total_suites))
    verdict = "APROVADO" if passed_suites == total_suites else (
        "APROVADO COM RESSALVAS" if score >= 75 else "REPROVADO")
    report = {"project": "SOLARA", "auditor": "MIT", "schema_version": 1,
              "generated_at": datetime.now(timezone.utc).isoformat(),
              "commit": os.environ.get("GITHUB_SHA", "local"),
              "score": score, "passed_suites": passed_suites, "total_suites": total_suites,
              "verdict": verdict,
              "visual_review": "Não automatizada no runner headless. No jogo, F10 abre o painel, F9 executa auditoria e F8 salva uma captura PNG em user://mit/evidence/.",
              "results": results}
    (output_dir / "mit-report.json").write_text(json.dumps(report, indent=2, ensure_ascii=False), encoding="utf-8")
    lines = ["# MIT — Relatório de auditoria SOLARA", "",
             f"- **Resultado:** {verdict}", f"- **Nota:** {score}/100",
             f"- **Suítes aprovadas:** {passed_suites}/{total_suites}",
             f"- **Commit:** {report['commit']}", f"- **Gerado em:** {report['generated_at']}", "",
             "## Resultados", "", "| Suíte | Status | Exit code | Checks OK | Falhas |",
             "|---|---:|---:|---:|---:|"]
    for item in results:
        lines.append(f"| {item['name']} | {item['status']} | {item.get('exit_code')} | "
                     f"{item.get('passed_checks', 0)} | {item.get('failed_checks', 0)} |")
    lines += ["", "## Evidências", "",
              "Logs individuais anexados neste artefato. A inspeção visual exige capturas reais e revisão humana."]
    (output_dir / "mit-report.md").write_text("\n".join(lines) + "\n", encoding="utf-8")
    print(f"MIT: {verdict} — {passed_suites}/{total_suites} suítes — {score}/100")
    for item in results:
        print(f"  {item['status'].upper():8} {item['name']} (exit={item.get('exit_code')})")
    print(f"Relatório: {output_dir / 'mit-report.md'}")
    # Surface why a suite failed directly in the CI log (the full logs are
    # only available inside the uploaded artifact).
    for item in results:
        if item["status"] == "passed":
            continue
        print(f"\n--- {item['name']}: últimas linhas do log ({item['status']}) ---")
        tail = item.get("tail") or ""
        if item.get("missing_files"):
            tail = "arquivos ausentes: " + ", ".join(item["missing_files"])
        print("\n".join(tail.strip().splitlines()[-40:]))
    return 0 if passed_suites == total_suites else 1


if __name__ == "__main__":
    sys.exit(main())
