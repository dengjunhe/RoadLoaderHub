"""Add a reviewed in-game JPEG to an existing publication without altering the mod."""
from pathlib import Path
import argparse
import hub

def set_shot(mid, version, data, caption=None, hotkey=None):
    rows=hub.catalog()
    current=next((r for r in rows if r['id']==mid),None)
    hub.check(current and current['version']==version,'请核对已上架的 ID 和版本')
    original=hub.CATALOG.read_bytes()
    legacy=hub.SITE/'catalog.json'
    updated=dict(current)
    for key in ('caption','hotkey'):
        updated.pop(key,None)
    updated['screenshot']=hub.digest(data)
    if caption:
        updated['caption']=caption
    if hotkey:
        updated['hotkey']=hotkey
    hub.check_shot(updated,data)
    target=hub.SITE/'screenshots'/(updated['screenshot']+'.jpg')
    target.parent.mkdir(exist_ok=True)
    if target.exists():
        hub.check(target.read_bytes()==data,'现有截图校验失败')
    else:
        with target.open('xb') as handle:
            handle.write(data)
    rows[rows.index(current)]=updated
    hub.check(hub.CATALOG.read_bytes()==original,'目录已变更，请同步后重试')
    old=legacy.read_bytes()
    a=hub.CATALOG.with_suffix('.shot.tmp')
    b=legacy.with_suffix('.shot.tmp')
    try:
        a.write_bytes(hub.catalog_bytes(rows))
        b.write_bytes(hub.catalog_bytes(hub.legacy_catalog(rows)))
        b.replace(legacy)
        try:
            a.replace(hub.CATALOG)
        except Exception:
            legacy.write_bytes(old)
            raise
    finally:
        a.unlink(missing_ok=True)
        b.unlink(missing_ok=True)
    return updated

if __name__=='__main__':
    parser=argparse.ArgumentParser(description='仅使用亲自验证的当前版本实机截图。原图不加字，卡片自动排版。')
    parser.add_argument('id')
    parser.add_argument('version')
    parser.add_argument('jpg',type=Path)
    parser.add_argument('--caption',help='功能提示，最多 32 字')
    parser.add_argument('--hotkey',help='游戏快捷键，最多 24 字')
    args=parser.parse_args()
    if args.jpg.stat().st_size>hub.MAX_SHOT:
        parser.error('实机截图不能超过 512 KiB')
    try:
        row=set_shot(args.id,args.version,args.jpg.read_bytes(),args.caption,args.hotkey)
    except (ValueError,OSError) as error:
        parser.error(str(error))
    print(row['id'], row['screenshot'])
