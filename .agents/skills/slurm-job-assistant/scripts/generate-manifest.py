#!/usr/bin/env python3
"""
generate-manifest.py — monta um execution-manifest.md a partir de evidencias.

Somente leitura:
  - nao executa sbatch, srun, scancel, scontrol update nem sacctmgr;
  - consulta opcionalmente `scontrol show job` e `sacct` (read-only);
  - grava apenas o arquivo de manifesto solicitado.

Uso:
  generate-manifest.py --job-id 12345 [--job-dir jobs/exp] [--out ARQUIVO]

Codigos:
  0 = manifesto gerado
  2 = dados insuficientes ou arquivo de saida ja existe
  64 = erro de uso
"""

from __future__ import annotations

import argparse
import json
import os
import re
import shutil
import subprocess
import sys
from datetime import datetime
from pathlib import Path

NOT_MEASURED = "NÃO MEDIDO"
NOT_VERIFIED = "NÃO VERIFICADO"


def run_readonly(cmd: list[str]) -> str:
    """Executa um comando de leitura. Retorna '' se ausente ou falhar."""
    if not cmd or shutil.which(cmd[0]) is None:
        return ""
    try:
        proc = subprocess.run(cmd, capture_output=True, text=True, timeout=20, check=False)
    except (OSError, subprocess.SubprocessError):
        return ""
    return proc.stdout or ""


def parse_sbatch(path: Path) -> dict[str, str]:
    data: dict[str, str] = {}
    if not path.is_file():
        return data
    text = path.read_text(encoding="utf-8", errors="replace")
    for raw in text.splitlines():
        match = re.match(r"^#SBATCH\s+(.+?)\s*$", raw)
        if not match:
            continue
        rest = match.group(1).strip()
        pair = re.match(r"^--([A-Za-z0-9-]+)(?:=|\s+)(.*)$", rest)
        if not pair:
            continue
        data[pair.group(1)] = pair.group(2).strip().strip("\"'")
    return data


def parse_kv(text: str) -> dict[str, str]:
    out: dict[str, str] = {}
    for line in text.splitlines():
        line = line.strip()
        if not line or line.startswith("#") or "=" not in line:
            continue
        key, value = line.split("=", 1)
        key = key.strip()
        if key:
            out[key] = value.strip()
    return out


def parse_sacct(text: str) -> list[dict[str, str]]:
    lines = [line for line in text.splitlines() if line.strip()]
    if not lines:
        return []
    header = [part.strip() for part in lines[0].split("|")]
    rows: list[dict[str, str]] = []
    for line in lines[1:]:
        parts = line.split("|")
        if len(parts) < 2:
            continue
        row = {}
        for index, part in enumerate(parts):
            name = header[index] if index < len(header) else f"col{index}"
            row[name] = part.strip()
        rows.append(row)
    return rows


def pick_row(rows: list[dict[str, str]], job_id: str) -> dict[str, str]:
    for row in rows:
        if row.get("JobID", "") == job_id:
            return row
    prefix = job_id + "."
    for row in rows:
        if row.get("JobID", "").startswith(prefix):
            return row
    return rows[0] if rows else {}


def parse_scontrol(text: str) -> dict[str, str]:
    out: dict[str, str] = {}
    for match in re.finditer(r"([A-Za-z][A-Za-z0-9_]*)=(\"[^\"]*\"|\S+)", text):
        key = match.group(1)
        value = match.group(2).strip('"')
        out.setdefault(key, value)
    return out


def md(value: object) -> str:
    text = str(value) if value not in (None, "") else "—"
    return text.replace("|", "\\|").replace("\n", " ")


def row(*cells: object) -> str:
    return "| " + " | ".join(md(cell) for cell in cells) + " |"


def build_markdown(
    job_id: str,
    sbatch: dict[str, str],
    meta: dict[str, str],
    control: dict[str, str],
    acct: dict[str, str],
    sources: list[str],
) -> str:
    job_name = (
        acct.get("JobName")
        or control.get("JobName")
        or meta.get("job_name")
        or sbatch.get("job-name")
        or job_id
    )
    state = acct.get("State") or control.get("JobState") or meta.get("state") or NOT_VERIFIED
    exit_code = acct.get("ExitCode") or control.get("ExitCode") or NOT_MEASURED
    elapsed = acct.get("Elapsed") or control.get("RunTime") or NOT_MEASURED
    max_rss = acct.get("MaxRSS") or NOT_MEASURED
    alloc_cpus = acct.get("AllocCPUS") or NOT_MEASURED
    node_list = acct.get("NodeList") or control.get("NodeList") or meta.get("node") or NOT_VERIFIED

    predicted_mem = sbatch.get("mem") or sbatch.get("mem-per-cpu") or "—"

    lines: list[str] = []
    lines.append(f"# Manifesto de execução — {job_name}")
    lines.append("")
    lines.append(f"> Gerado por `generate-manifest.py` em {datetime.now().isoformat(timespec='seconds')}.")
    lines.append("> Regra: **previsto** e **medido** são colunas diferentes; campo sem medição fica `NÃO MEDIDO`.")
    lines.append("")
    lines.append("## 1. Identificação da execução")
    lines.append("")
    lines.append(row("Campo", "Valor"))
    lines.append(row("---", "---"))
    lines.append(row("JobID", job_id))
    lines.append(row("Nome do job", job_name))
    lines.append(row("Usuário", control.get("UserId") or meta.get("user") or NOT_VERIFIED))
    lines.append(row("Partição", control.get("Partition") or meta.get("partition") or sbatch.get("partition") or NOT_VERIFIED))
    lines.append(row("Nó(s)", node_list))
    lines.append(row("Início", control.get("StartTime") or meta.get("start") or NOT_VERIFIED))
    lines.append(row("Fim", control.get("EndTime") or meta.get("end") or NOT_VERIFIED))
    lines.append(row("Estado final", state))
    lines.append(row("ExitCode", exit_code))
    lines.append("")

    lines.append("## 2. Configuração prevista × efetiva")
    lines.append("")
    lines.append(row("Diretiva", "Previsto (sbatch)", "Efetivo/medido"))
    lines.append(row("---", "---", "---"))
    lines.append(row("Nós", sbatch.get("nodes", "—"), control.get("NumNodes") or NOT_VERIFIED))
    lines.append(row("Tarefas", sbatch.get("ntasks", "—"), control.get("NumTasks") or NOT_VERIFIED))
    lines.append(row("CPUs/tarefa", sbatch.get("cpus-per-task", "—"), alloc_cpus))
    lines.append(row("Memória", predicted_mem, max_rss))
    lines.append(row("Tempo", sbatch.get("time", "—"), elapsed))
    lines.append(row("GRES", sbatch.get("gres", "—"), control.get("GRES") or meta.get("gres") or NOT_VERIFIED))
    lines.append("")

    lines.append("## 3. Ambiente e metadados coletados")
    lines.append("")
    if meta:
        lines.append(row("Chave", "Valor"))
        lines.append(row("---", "---"))
        for key in sorted(meta):
            lines.append(row(key, meta[key]))
    else:
        lines.append("Nenhum arquivo de metadados foi encontrado.")
    lines.append("")

    lines.append("## 4. Fontes")
    lines.append("")
    for source in sources:
        lines.append(f"- {source}")
    lines.append("")

    lines.append("## 5. Artefatos")
    lines.append("")
    lines.append(row("Artefato", "Caminho", "Observação"))
    lines.append(row("---", "---", "---"))
    lines.append(row("stdout", f"logs/*{job_id}*.out", NOT_VERIFIED))
    lines.append(row("stderr", f"logs/*{job_id}*.err", NOT_VERIFIED))
    lines.append(row("resultados", "results/", NOT_VERIFIED))
    lines.append("")

    lines.append("## 6. Conclusão")
    lines.append("")
    lines.append("Preencher com o que a execução demonstrou, sem extrapolar as condições medidas.")
    lines.append("")
    lines.append("> Campos `NÃO MEDIDO`/`NÃO VERIFICADO` não podem ser preenchidos por estimativa.")
    lines.append("")
    return "\n".join(lines)


def build_json(
    job_id: str,
    sbatch: dict[str, str],
    meta: dict[str, str],
    control: dict[str, str],
    acct: dict[str, str],
    sources: list[str],
) -> dict:
    return {
        "job_id": job_id,
        "predicted": sbatch,
        "measured": {
            "state": acct.get("State") or control.get("JobState"),
            "exit_code": acct.get("ExitCode") or control.get("ExitCode"),
            "elapsed": acct.get("Elapsed") or control.get("RunTime"),
            "max_rss": acct.get("MaxRSS"),
            "alloc_cpus": acct.get("AllocCPUS"),
            "node_list": acct.get("NodeList") or control.get("NodeList"),
        },
        "scontrol": control,
        "metadata": meta,
        "sources": sources,
    }


def main(argv: list[str]) -> int:
    parser = argparse.ArgumentParser(
        description="Gera execution-manifest.md a partir de sbatch, metadados e accounting.",
    )
    parser.add_argument("--job-id", default=os.environ.get("SLURM_JOB_ID", ""))
    parser.add_argument("--job-dir", default=".")
    parser.add_argument("--sbatch", default="")
    parser.add_argument("--metadata", default="")
    parser.add_argument("--sacct-file", default="")
    parser.add_argument("--scontrol-file", default="")
    parser.add_argument("--out", default="")
    parser.add_argument("--force", action="store_true")
    parser.add_argument("--offline", action="store_true", help="não consulta o scheduler")
    parser.add_argument("--json", action="store_true", help="imprime JSON em vez de Markdown")
    parser.add_argument("--stdout", action="store_true", help="imprime Markdown em vez de gravar")
    args = parser.parse_args(argv)

    job_dir = Path(args.job_dir).resolve()
    sbatch_path = Path(args.sbatch) if args.sbatch else job_dir / "sbatch.slurm"

    sources: list[str] = []
    sbatch = parse_sbatch(sbatch_path)
    if sbatch:
        sources.append(f"diretivas: {sbatch_path}")

    metadata_path = Path(args.metadata) if args.metadata else None
    if metadata_path is None and args.job_id:
        candidate = job_dir / "logs" / f"metadata-{args.job_id}.txt"
        if candidate.is_file():
            metadata_path = candidate
    meta: dict[str, str] = {}
    if metadata_path and metadata_path.is_file():
        meta = parse_kv(metadata_path.read_text(encoding="utf-8", errors="replace"))
        sources.append(f"metadados: {metadata_path}")

    job_id = args.job_id or meta.get("job_id", "")
    if not job_id:
        print("generate-manifest.py: informe --job-id ou forneça metadados com job_id", file=sys.stderr)
        return 2

    control: dict[str, str] = {}
    if args.scontrol_file:
        path = Path(args.scontrol_file)
        if path.is_file():
            control = parse_scontrol(path.read_text(encoding="utf-8", errors="replace"))
            sources.append(f"scontrol: {path}")
    elif not args.offline:
        text = run_readonly(["scontrol", "show", "job", job_id])
        if text:
            control = parse_scontrol(text)
            sources.append("scontrol show job (live, read-only)")

    acct_rows: list[dict[str, str]] = []
    if args.sacct_file:
        path = Path(args.sacct_file)
        if path.is_file():
            acct_rows = parse_sacct(path.read_text(encoding="utf-8", errors="replace"))
            sources.append(f"sacct: {path}")
    elif not args.offline:
        text = run_readonly([
            "sacct", "-P", "-j", job_id,
            "--format=JobID,JobName,State,ExitCode,Elapsed,Timelimit,ReqMem,MaxRSS,AllocCPUS,NodeList",
        ])
        if text:
            acct_rows = parse_sacct(text)
            sources.append("sacct (live, read-only)")

    acct = pick_row(acct_rows, job_id)

    if not sbatch and not meta and not control and not acct:
        print("generate-manifest.py: nenhuma evidência encontrada", file=sys.stderr)
        return 2

    if args.json:
        print(json.dumps(build_json(job_id, sbatch, meta, control, acct, sources), ensure_ascii=False, indent=2))
        return 0

    document = build_markdown(job_id, sbatch, meta, control, acct, sources)

    if args.stdout:
        print(document)
        return 0

    out_path = Path(args.out) if args.out else job_dir / "execution-manifest.generated.md"
    if out_path.exists() and not args.force:
        print(f"generate-manifest.py: arquivo existe (use --force): {out_path}", file=sys.stderr)
        return 2
    out_path.parent.mkdir(parents=True, exist_ok=True)
    out_path.write_text(document, encoding="utf-8")
    print(f"manifesto gerado: {out_path}")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
