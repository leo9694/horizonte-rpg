"""Instala os recursos locais e gera bibliotecas usando o Godot."""
import argparse
from pathlib import Path
import shutil
import subprocess
from tempfile import TemporaryDirectory
from zipfile import ZipFile

ROOT = Path(__file__).resolve().parents[1]
PACK = "Human Spellcasting Animations FREE.zip"


def install(source, godot):
    files = {}
    for bot in ("X", "Y"):
        files[Path("assets", bot + "Bot.fbx")] = (source / (bot + " Bot.fbx")).read_bytes()
    with ZipFile(source / PACK) as archive:
        for path, prefix, extensions in [
            ("assets/spells", "HumanF@", (".fbx",)),
            ("vfx", "Human_Spell_", (".png", ".tga")),
        ]:
            for meta in (ROOT / path).glob("*.import"):
                name = meta.stem
                if not name.endswith(extensions):
                    continue
                matches = [key for key in archive.namelist() if key.endswith("/" + prefix + name)]
                if len(matches) != 1:
                    raise ValueError("Verifique a versão do pacote para " + name)
                files[Path(path, name)] = archive.read(matches[0])
    if len(files) != 20:
        raise ValueError("Faltam metadados .import no projeto")
    # Importação isolada para gerar bibliotecas antes de abrir a cena principal.
    with TemporaryDirectory() as folder:
        temp = Path(folder)
        (temp / "project.godot").write_text("config_version=5\n", encoding="utf8")
        for path, data in files.items():
            if (ROOT / path).exists() and (ROOT / path).read_bytes() != data:
                raise FileExistsError("Arquivo local diferente, mantido intacto: " + str(path))
            if path.suffix == ".fbx":
                (temp / path).parent.mkdir(exist_ok=True, parents=True)
                (temp / path).write_bytes(data)
                shutil.copy(ROOT / (str(path) + ".import"), temp / path.parent)
        for name in ["UAL.glb", "UAL.glb.import"]:
            shutil.copy(ROOT / "assets" / name, temp / "assets")
        cmd = [godot, "--headless", "--path", folder]
        subprocess.run(cmd + ["--import"], check=True)
        for tool in ["retarget.gd", "spells.gd"]:
            shutil.copy(ROOT / "tools" / tool, temp)
            for args in [[], ["--", "--ybot"]]:
                subprocess.run(cmd + ["-s", tool, "--quit-after", "600"] + args, check=True)
        for name in ["movement.res", "spells.res", "y_move.res", "y_cast.res"]:
            path = Path("assets", name)
            files[path] = (temp / path).read_bytes()
        for path, data in files.items():
            (ROOT / path).write_bytes(data)
    subprocess.run([godot, "--headless", "--path", str(ROOT), "--import"], check=True)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--source", type=Path, default=Path.home() / "Downloads")
    parser.add_argument("--godot", default="godot")
    args = parser.parse_args()
    install(args.source, args.godot)
