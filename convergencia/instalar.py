#!/usr/bin/env python3
"""Instala o loader e cria um perfil local sem substituir os perfis existentes."""
from pathlib import Path
import argparse
import datetime
import hashlib
import json
import os
import platform
import re
import shutil
import subprocess
import sys
import tarfile
import urllib.request

HERE = Path(__file__).resolve().parent

def checked_download(url, dest, sha256):
    dest.parent.mkdir(parents=True, exist_ok=True)
    request = urllib.request.Request(url, headers={'User-Agent': 'ConvergenciaPack/1.0'})
    with urllib.request.urlopen(request, timeout=180) as response, dest.open('wb') as out:
        shutil.copyfileobj(response, out)
    if hashlib.sha256(dest.read_bytes()).hexdigest() != sha256:
        dest.unlink()
        raise RuntimeError('Checksum do Java nao confere. Tente novamente.')

def find_java(root):
    candidates = [os.environ.get('CONVERGENCIA_JAVA'), shutil.which('java')]
    candidates.extend(str(p) for p in (root/'convergencia/runtime').glob('**/bin/java'))
    for candidate in candidates:
        if candidate and Path(candidate).is_file():
            output = subprocess.run([candidate, '-version'], capture_output=True, text=True)
            if re.search(r'version "21[.\"]', output.stderr + output.stdout):
                return str(Path(candidate).resolve())
    if platform.machine().lower() not in ('x86_64', 'amd64'):
        raise RuntimeError('Instale Java 21 para sua arquitetura e rode novamente.')
    print('Baixando Java 21 oficial do Eclipse Adoptium...')
    metadata = json.loads((root/'convergencia/java-runtime.json').read_text())['linux']
    archive = root/'convergencia/runtime/java21-linux.tar.gz'
    checked_download(metadata['url'], archive, metadata['sha256'])
    target = root/'convergencia/runtime/linux'
    target.mkdir(parents=True, exist_ok=True)
    with tarfile.open(archive) as tar:
        if hasattr(tarfile, 'data_filter'):
            tar.extractall(target, filter='data')
        else:
            raise RuntimeError('Atualize o Python 3 para extrair o Java com seguranca.')
    archive.unlink()
    return str(next(target.glob('*/bin/java')))

def verify_mods(root):
    lock = json.loads((root/'convergencia/mods.lock.json').read_text())
    for mod in lock:
        p = root/'mods'/mod['filename']
        if not p.is_file() or hashlib.sha512(p.read_bytes()).hexdigest() != mod['sha512']:
            raise RuntimeError(f'Arquivo ausente ou alterado: {p.name}. Extraia o ZIP novamente.')
    return lock

def isolate_old_mods(directory, allowed, root):
    foreign = [p for p in directory.glob('*.jar') if p.name not in allowed]
    if foreign:
        stamp = datetime.datetime.now().strftime('%Y%m%d-%H%M%S-%f')
        backup = root/'convergencia/backups'/('mods-anteriores-' + stamp)
        backup.mkdir(parents=True)
        for p in foreign:
            shutil.move(str(p), backup/p.name)
        print(f'{len(foreign)} mods de outros packs guardados em {backup}')

def install(root, server=False):
    root = root.resolve()
    lock = verify_mods(root)
    java = find_java(root)
    version = (root/'convergencia/loader-version.txt').read_text().strip()
    installer = root/'convergencia/neoforge-installer.jar'
    digest = (root/'convergencia/neoforge-installer.sha256').read_text().split()[0]
    if hashlib.sha256(installer.read_bytes()).hexdigest() != digest:
        raise RuntimeError('Instalador do NeoForge alterado. Extraia o ZIP novamente.')
    allowed = {m['filename'] for m in lock}
    if server:
        target = root/'convergencia/servidor'
        target.mkdir(parents=True, exist_ok=True)
        (target/'mods').mkdir(exist_ok=True)
        isolate_old_mods(target/'mods', allowed, root)
        for mod in lock:
            shutil.copy2(root/'mods'/mod['filename'], target/'mods'/mod['filename'])
        shutil.copytree(root/'kubejs', target/'kubejs', dirs_exist_ok=True)
        for folder in ['config', 'defaultconfigs']:
            shutil.copytree(root/folder, target/folder, dirs_exist_ok=True)
        subprocess.run([java, '-jar', str(installer), '--installServer', str(target)], check=True, cwd=target)
        (target/'user_jvm_args.txt').write_text('-Xms1G\n-Xmx4G\n')
        defaults = {
            'eula.txt': 'eula=false\n',
            'server.properties': 'motd=Convergencia - Industria, magia e aventura\nmax-players=6\n'
                                 'online-mode=true\npvp=true\nview-distance=6\nsimulation-distance=4\n'
                                 'level-name=convergencia\n'
        }
        for filename, text in defaults.items():
            if not (target/filename).exists():
                (target/filename).write_text(text)
        script = '#!/bin/sh\nset -eu\ncd -- "$(dirname -- "$0")"\nexec ' + \
                 __import__('shlex').quote(java) + ' @user_jvm_args.txt ' + \
                 f'@libraries/net/neoforged/neoforge/{version}/unix_args.txt nogui\n'
        start = target/'INICIAR.sh'
        start.write_text(script)
        start.chmod(0o755)
        print('Servidor preparado em', target)
        print('Leia https://aka.ms/MinecraftEULA; se concordar, mude eula=false para eula=true.')
        print('Depois execute INICIAR.sh.')
        return

    isolate_old_mods(root/'mods', allowed, root)
    profiles_path = root/'launcher_profiles.json'
    original = profiles_path.read_text(encoding='utf-8-sig') if profiles_path.exists() else '{"profiles":{}}'
    profiles = json.loads(original)
    backup = root/'convergencia/backups'
    backup.mkdir(parents=True, exist_ok=True)
    stamp = datetime.datetime.now().strftime('%Y%m%d-%H%M%S-%f')
    (backup/f'launcher_profiles-{stamp}.json').write_text(original, encoding='utf-8')
    profiles_path.write_text(original, encoding='utf-8')
    try:
        subprocess.run([java, '-jar', str(installer), '--installClient', str(root)], check=True, cwd=root)
    finally:
        profiles_path.write_text(original, encoding='utf-8')
    timestamp = datetime.datetime.now(datetime.timezone.utc).isoformat().replace('+00:00', 'Z')
    profiles.setdefault('profiles', {})['convergencia-2-0'] = {
        'name': 'Convergencia 2.0', 'type': 'custom', 'created': timestamp, 'lastUsed': timestamp,
        'lastVersionId': 'neoforge-' + version, 'gameDir': str(root), 'javaDir': java,
        'javaArgs': '-Xms1G -Xmx4G -XX:+UseG1GC', 'icon': 'Crafting_Table'
    }
    profiles_path.write_text(json.dumps(profiles, ensure_ascii=False, indent=2), encoding='utf-8')
    print('\nPronto! Abra o Minecraft Launcher e selecione Convergencia 2.0.')
    print('Objetivos: tecla L > Convergencia. RAM inicial: 4 GB.')

if __name__ == '__main__':
    parser = argparse.ArgumentParser()
    parser.add_argument('--directory', type=Path, default=HERE.parent)
    parser.add_argument('--server', action='store_true')
    args = parser.parse_args()
    try:
        install(args.directory, args.server)
    except Exception as exc:
        print('\nFalha:', exc, file=sys.stderr)
        sys.exit(1)
