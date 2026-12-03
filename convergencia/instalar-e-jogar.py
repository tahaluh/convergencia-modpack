#!/usr/bin/env python3
from pathlib import Path
from concurrent.futures import ThreadPoolExecutor
import hashlib
import importlib.util
import json
import shutil
import struct
import subprocess
import urllib.request

ROOT = Path(__file__).resolve().parent.parent
META = ROOT / 'convergencia'

def fetch(url, target, digest, algorithm):
    target.parent.mkdir(parents=True, exist_ok=True)
    if target.exists() and hashlib.new(algorithm, target.read_bytes()).hexdigest() == digest:
        return
    temporary = target.with_suffix(target.suffix + '.part')
    for attempt in range(3):
        try:
            req = urllib.request.Request(url, headers={'User-Agent': 'Mozilla/5.0 Convergencia/2.0'})
            with urllib.request.urlopen(req, timeout=120) as response, temporary.open('wb') as output:
                shutil.copyfileobj(response, output)
            if hashlib.new(algorithm, temporary.read_bytes()).hexdigest() != digest:
                raise RuntimeError('Hash incorreto: ' + target.name)
            temporary.replace(target)
            return
        except Exception:
            temporary.unlink(missing_ok=True)
            if attempt == 2:
                raise

def nbt_string(text):
    raw = text.encode('utf-8')
    return struct.pack('>H', len(raw)) + raw

def main():
    config = json.loads((META / 'downloads.json').read_text())
    mods = json.loads((META / 'mods.lock.json').read_text())
    def download_mod(mod):
        fetch(mod['url'], ROOT / 'mods' / mod['filename'], mod['sha512'], 'sha512')
        print('OK', mod['name'], flush=True)
    with ThreadPoolExecutor(max_workers=6) as pool:
        list(pool.map(download_mod, mods))
    for key, filename in [('loader', 'neoforge-installer.jar'), ('launcher', 'SKlauncher-3.2.18.jar')]:
        fetch(config[key]['url'], META / filename, config[key]['sha256'], 'sha256')
    spec = importlib.util.spec_from_file_location('pack_install', META / 'instalar.py')
    installer = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(installer)
    profiles_file = ROOT / 'launcher_profiles.json'
    try:
        profiles = json.loads(profiles_file.read_text())
        profile = profiles['profiles']['convergencia-2-0']
        installed = (ROOT / 'versions/neoforge-21.1.268/neoforge-21.1.268.json').exists()
        installed = installed and profile['gameDir'] == str(ROOT) and Path(profile['javaDir']).exists()
    except (OSError, KeyError, ValueError):
        installed = False
    if not installed:
        installer.install(ROOT)
        profiles = json.loads(profiles_file.read_text())
    profile = profiles['profiles']['convergencia-2-0']
    try:
        mem = int(next(line.split()[1] for line in Path('/proc/meminfo').read_text().splitlines() if line.startswith('MemTotal:')))
    except OSError:
        mem = 0
    profile['javaArgs'] = '-Xms1G -Xmx' + ('5G' if mem >= 14 * 1024 * 1024 else '4G') + ' -XX:+UseG1GC'
    profiles['selectedProfile'] = 'convergencia-2-0'
    profiles_file.write_text(json.dumps(profiles, indent=2))
    try:
        with urllib.request.urlopen(config['server_manifest'], timeout=10) as response:
            server = json.load(response)
        address = server.get('endereco')
        if address:
            print('Servidor:', address)
            target = ROOT / 'servers.dat'
            if not target.exists():
                target.write_bytes(b'\x0a\x00\x00\x09' + nbt_string('servers') + b'\x0a\x00\x00\x00\x01'
                                   + b'\x08' + nbt_string('name') + nbt_string('Convergencia 2.0')
                                   + b'\x08' + nbt_string('ip') + nbt_string(address) + b'\x00\x00')
    except Exception:
        print('Endereco publico ainda nao disponivel; o jogo pode abrir normalmente.')
    subprocess.Popen([profile['javaDir'], '-jar', str(META / 'SKlauncher-3.2.18.jar'), '--workDir', str(ROOT)],
                     cwd=ROOT, start_new_session=True)
    print('Launcher aberto. Entre na sua conta Microsoft e escolha Convergencia 2.0.')

if __name__ == '__main__':
    main()
