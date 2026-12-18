#!/usr/bin/env python3
"""Restore the original 魔法布阵 workspace from a downloaded release, without a network connection."""
import argparse
from collections import defaultdict
from contextlib import ExitStack
import hashlib
import json
import lzma
import os
from pathlib import Path, PurePosixPath
import shutil
import sys
import tarfile
import zipfile


HERE = Path(__file__).resolve().parent
CHUNK = 1024 * 1024


def digest(stream, output=None):
    h = hashlib.sha256()
    while block := stream.read(CHUNK):
        h.update(block)
        if output is not None:
            output.write(block)
    return h.hexdigest()


def checked_name(name):
    # Accept only relative snapshot names, never alternate data streams or parent paths.
    p = PurePosixPath(name)
    if (not name or p.is_absolute() or '..' in p.parts or str(p) != name
            or name == '.' or ':' in name or '\\' in name or '\x00' in name):
        raise ValueError('无效路径：' + name)
    return name


class Volumes:
    """A sequential reader for split .tar.xz archives. Never writes an intermediate archive."""
    def __init__(self, parts):
        self.parts = iter(parts)
        self.current = None

    def read(self, size):
        while True:
            if self.current is None:
                part = next(self.parts, None)
                if part is None:
                    return b''
                self.current = part.open('rb')
            block = self.current.read(size)
            if block:
                return block
            self.close()

    def close(self):
        if self.current is not None:
            self.current.close()
            self.current = None


def check_assets(root, assets):
    bad = []
    for name, item in assets.items():
        path = root / checked_name(name)
        if not path.is_file() or path.stat().st_size != item['bytes']:
            bad.append(name)
            continue
        with path.open('rb') as f:
            if digest(f) != item['sha256']:
                bad.append(name)
    if bad:
        raise ValueError('以下附件缺失或校验失败，请重新下载：\n' + '\n'.join(bad))
    print(f'已校验 {len(assets)} 个数据附件，SHA-256 全部匹配。', flush=True)


def restore(root, dest, snapshot):
    files, dirs, links = snapshot['files'], set(snapshot['dirs']), snapshot['links']
    sources, assets = snapshot['sources'], snapshot['assets']
    for n in [*files, *dirs, *links]:
        checked_name(n)
    if not set(links.values()).issubset(dirs):
        raise ValueError('目录链接超出快照范围。')
    if dest.exists() or dest.is_symlink():
        raise FileExistsError(f'为避免覆盖文件，请指定一个不存在的目标目录：{dest}')
    dest.mkdir(parents=True)
    for n in sorted(dirs):
        (dest / n).mkdir(exist_ok=True)

    # A single verified original is sufficient to reproduce many identical byte streams.
    by_hash = defaultdict(list)
    for name, (size, mtime, h) in files.items():
        by_hash[h].append(name)
    originals = {}

    def write(name, stream):
        size, _, h = files[name]
        with (dest / name).open('xb') as out:
            actual = digest(stream, out)
            if out.tell() != size or actual != h:
                raise ValueError('还原文件校验失败：' + name)
        originals[h] = name

    zipped = defaultdict(list)
    for h, location in sources.items():
        asset = location[0]
        if asset == 'tar':
            continue
        if asset not in assets:
            raise ValueError('未知附件：' + asset)
        if len(location) == 1:
            with (root / asset).open('rb') as src:
                write(assets[asset]['original'], src)
        else:
            zipped[asset].append((h, location[1]))
    for asset, items in zipped.items():
        with zipfile.ZipFile(root / asset) as z:
            for h, member in items:
                with z.open(member) as src:
                    write(by_hash[h][0], src)

    groups = defaultdict(list)
    for name, item in assets.items():
        if 'group' in item:
            groups[item['group']].append(root / name)
    for i, (group, paths) in enumerate(sorted(groups.items()), 1):
        print(f'[{i}/{len(groups)}] {group}', flush=True)
        with ExitStack() as stack:
            volumes = Volumes(sorted(paths))
            stack.callback(volumes.close)
            xz = stack.enter_context(lzma.LZMAFile(volumes, 'rb'))
            tar = stack.enter_context(tarfile.open(fileobj=xz, mode='r|', bufsize=CHUNK))
            for entry in tar:
                name = entry.name
                if not entry.isfile() or name not in files or entry.size != files[name][0]:
                    raise ValueError('非预期的归档内容：' + name)
                with tar.extractfile(entry) as src:
                    write(name, src)
    if set(originals) != set(by_hash):
        raise ValueError('有文件未能还原。')
    for name, (_, stamp, h) in files.items():
        path = dest / name
        if name != originals[h]:
            shutil.copyfile(dest / originals[h], path)
        os.utime(path, ns=(stamp, stamp))

    print('正在复核所有文件…', flush=True)
    for name, (size, _, h) in files.items():
        path = dest / name
        with path.open('rb') as f:
            if path.stat().st_size != size or digest(f) != h:
                raise ValueError('文件校验失败：' + name)
    # Rebuild pnpm links only after all regular files have been verified.
    for n, target in links.items():
        if os.name == 'nt':
            import _winapi
            _winapi.CreateJunction(str(dest / target), str(dest / n))
        else:
            os.symlink(os.path.relpath(dest / target, (dest / n).parent), dest / n,
                       target_is_directory=True)
    print(f'还原成功：{len(files):,} 个文件、{len(dirs):,} 个目录、{len(links):,} 个目录链接。\n{dest}')


def main():
    p = argparse.ArgumentParser(description='校验并还原魔法布阵 2026-12-18 全量归档，不覆盖已有目录。')
    p.add_argument('--source', type=Path, default=HERE, help='下载的全部 Release 附件所在文件夹')
    p.add_argument('--output', type=Path, help='新建的还原目录（默认在下载目录旁边）')
    p.add_argument('--verify-only', action='store_true', help='只检查附件，不解压')
    args = p.parse_args()
    root = args.source.resolve()
    manifest = HERE / 'snapshot.json.xz'
    if not manifest.is_file():
        manifest = root / 'snapshot.json.xz'
    with lzma.open(manifest, 'rt', encoding='utf8') as stream:
        snapshot = json.load(stream)
    check_assets(root, snapshot['assets'])
    if not args.verify_only:
        output = (args.output or root.parent / '魔法布阵-还原-20261218').resolve()
        restore(root, output, snapshot)


if __name__ == '__main__':
    try:
        main()
    except (OSError, ValueError, KeyError, lzma.LZMAError, tarfile.TarError, zipfile.BadZipFile) as e:
        sys.exit(f'错误：{e}')
