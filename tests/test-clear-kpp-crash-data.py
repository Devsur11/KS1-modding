"""Exercise deletion boundaries in a temporary directory, never on a Kindle."""
from pathlib import Path
import subprocess
import tempfile


source = Path(__file__).resolve().parents[1] / "scripts" / "device" / "clear-kpp-crash-data.sh"
subprocess.run(["sh", "-n", str(source)], check=True)
with tempfile.TemporaryDirectory(prefix="kpp-cleanup-") as temporary:
    root = Path(temporary)
    usb = root / "usb"
    documents = usb / "documents"
    documents.mkdir(parents=True)
    removable = [
        usb / "Indexer_Dump_1796237968701.txt",
        documents / "Dec_02_19.59.28_2026.txt",
        documents / "Dec_02_19.59.28_2026.tgz",
        documents / "Nov_16_17.47.36_2026.tgz",
    ]
    preserved = [
        usb / "Indexer_Dump_notes.txt",
        documents / "My book.txt",
        documents / "backup.tgz",
        documents / "Dec_02_19.59.28_2026.txt.bak",
        documents / "Dec_02_19.59.28_2026-extra.txt",
        documents / "Not_02_19.59.28_2026.tgz",
        documents / "kppmods.sh",
    ]
    for path in removable + preserved:
        path.write_text("fixture\n")
    sidecar = documents / "Dec_02_19.59.28_2026.sdr"
    sidecar.mkdir()
    (sidecar / "report.mbp1").write_text("generated library metadata\n")
    orphan = documents / "Jan_01_00.00.00_2026.sdr"
    orphan.mkdir()
    ordinary = documents / "My book.sdr"
    ordinary.mkdir()
    (ordinary / "book.mbp1").write_text("keep\n")
    # Neither a matching symlink nor a directory disguised as a report is removed.
    link = documents / "Feb_01_00.00.00_2026.sdr"
    link.symlink_to(ordinary, target_is_directory=True)
    file_link = usb / "Indexer_Dump_123.txt"
    file_link.symlink_to(preserved[0])
    disguised = documents / "Mar_01_00.00.00_2026.txt"
    disguised.mkdir()
    runner = root / "cleanup.sh"
    runner.write_text(source.read_text().replace("/mnt/us", str(usb)))
    before = sorted(str(path.relative_to(root)) for path in root.rglob("*"))
    preview = subprocess.run(["sh", str(runner), "--dry-run"], check=True,
                             capture_output=True, text=True)
    assert "Dry run: 6 report files/sidecar folders; nothing deleted." in preview.stdout
    assert before == sorted(str(path.relative_to(root)) for path in root.rglob("*"))
    subprocess.run(["sh", str(runner)], check=True, capture_output=True)
    assert all(not path.exists() for path in removable + [sidecar, orphan])
    assert all(path.exists() for path in preserved + [ordinary, disguised])
    assert link.is_symlink() and file_link.is_symlink()
    again = subprocess.run(["sh", str(runner)], check=True, capture_output=True, text=True)
    assert "Cleared 0 report files/sidecar folders." in again.stdout
    invalid = subprocess.run(["sh", str(runner), "--unknown"], capture_output=True)
    assert invalid.returncode == 2
print("PASS: syntax, preview, report deletion, sidecars, exclusions, symlinks, repeat run")
