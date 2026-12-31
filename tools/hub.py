"""Offline review and publication tools for the RoadLoader community catalog. Python 3.10+."""
import argparse
import datetime as dt
import hashlib
import io
import json
import os
from pathlib import Path
import re
import stat
import subprocess
import sys
import zipfile
import urllib.parse
import zlib

ROOT = Path(__file__).resolve().parents[1]
SITE = ROOT / 'docs'
CATALOG = SITE / 'catalog-v2.json'
REPO = 'dengjunhe/RoadLoaderHub'
ID = re.compile(r'[a-z0-9][a-z0-9_-]*(?:\.[a-z0-9_-]+)*')
VERSION = re.compile(r'(?:0|[1-9]\d{0,5})\.(?:0|[1-9]\d{0,5})\.(?:0|[1-9]\d{0,5})', re.ASCII)
RESERVED = re.compile(r'(con|prn|aux|nul|com[0-9¹²³]|lpt[0-9¹²³]) *(\..*)?', re.I)
# File suffixes identify text to decode, not the resources a MOD can include.
TEXT_FILES = {'.gd','.json','.md','.txt','.tscn','.tres','.gdshader','.csv','.svg'}
GROUPS = ['界面显示','实用工具','辅助功能','车辆','地图','其他']
SIZE = 100*1024*1024
EXPANDED = 256*1024*1024
INLINE_SIZE = 8*1024*1024  # Older clients reject an entire catalog if a larger file is present.
SOURCE_LINK = re.compile(r'https://github\.com/(?:user-attachments/files/|[^/\s]+/[^/\s]+/releases/download/)[^\s<>()\[\]"]+', re.I)

def safe_attachment(url):
    if not isinstance(url,str) or len(url)>1500:
        return False
    attached=re.fullmatch(r'https://github\.com/user-attachments/files/[0-9]{1,24}/([^/?#\\\s<>()\[\]"]+)',url)
    release=re.fullmatch(r'https://github\.com/[a-zA-Z0-9][a-zA-Z0-9-]{0,38}/([a-zA-Z0-9_.-]{1,100})/releases/download/([^/?#\\\s<>()\[\]"]+)/([^/?#\\\s<>()\[\]"]+)',url)
    if not attached and not release:
        return False
    try:
        parts=[urllib.parse.unquote(p, errors='strict') for p in (attached or release).groups()]
    except UnicodeError:
        return False
    return bool(parts[-1].lower().endswith('.zip') and all(clean(p,255) and p not in ('.','..')
                and not re.search(r'[\\/:?#%]',p) for p in parts))

def submission_zip(body):
    urls=SOURCE_LINK.findall(body or '')
    check(len(urls)==1 and safe_attachment(urls[0]),
          '请提供唯一一个 GitHub ZIP 附件或公开的 GitHub Release ZIP 下载链接。')
    return urls[0]

def storage_fields(size, issue):
    check(type(size) is int and 0<size<=SIZE,'ZIP 大小不能超过 100 MB（100 MiB）')
    if size<=INLINE_SIZE:
        return {}
    check(type(issue) is int and 0<issue<2**31,'大文件需要有效的投稿编号')
    return {'releaseTag':'mods-'+str((issue-1)//100+1)}

def validate_location(row):
    check( ('releaseTag' not in row or isinstance(row['releaseTag'],str))
           and storage_fields(row['size'],row['issue']).get('releaseTag')==row.get('releaseTag'),
           '大文件存储位置与投稿或大小不一致')

def asset_url(row):
    validate_location(row)
    check('releaseTag' in row and valid_id(row['id']) and VERSION.fullmatch(row['version'])
          and row['file']==row['id']+'-'+row['version']+'.zip','无效的 MOD 发布地址')
    return 'https://github.com/'+REPO+'/releases/download/'+row['releaseTag']+'/'+row['file']

def legacy_catalog(rows):
    # Hide dependent entries too if their dependencies require a newer client.
    keep={m['id'] for m in rows if m['size']<=INLINE_SIZE and 'releaseTag' not in m}
    while True:
        filtered=[m for m in rows if m['id'] in keep and all(d in keep for d in m['requires'])]
        if len(filtered)==len(keep):
            return filtered
        keep={m['id'] for m in filtered}

def check(ok, message):
    if not ok:
        raise ValueError(message)

def valid_id(value):
    return (isinstance(value, str) and len(value)<=64 and ID.fullmatch(value)
            and not RESERVED.fullmatch(value))

def clean(text,n):
    return (isinstance(text,str) and 0<len(text)<=n and text==text.strip() and
            not re.search(r'[\x00-\x1f\x7f-\x9f\u200b-\u200f\u202a-\u202e\u2066-\u2069\ufeff]',text))

def json_dict(pairs):
    obj = {}
    for key, val in pairs:
        check(key not in obj,'清单中有重复的键')
        obj[key]=val
    return obj

def digest(data):
    return hashlib.sha256(data).hexdigest()

MAX_SHOT=512*1024

def check_shot(row,blob=None):
    """Validate a maintainer-selected JPEG. A catalog cannot supply an arbitrary image URL."""
    if 'screenshot' not in row:
        check('hotkey' not in row and 'caption' not in row,'请先添加已审核的游戏截图')
        return
    ident=row['screenshot']
    check(isinstance(ident,str) and re.fullmatch(r'[a-f0-9]{64}',ident),'截图校验值无效')
    for key,limit in [('caption',32),('hotkey',24)]:
        if key in row:
            check(clean(row[key],limit),'封面文字过长或含控制字符')
    if blob is None:
        return
    check(len(blob)<=MAX_SHOT and digest(blob)==ident and blob.startswith(b'\xff\xd8') and blob.endswith(b'\xff\xd9'),
          '截图应为 512 KiB 以内的 JPEG，内容须与目录一致')
    p=2
    while p+4<=len(blob) and blob[p]==255:
        marker=blob[p+1]
        n=int.from_bytes(blob[p+2:p+4],'big')
        check(n>=2 and p+2+n<=len(blob),'截图结构有误')
        if marker in (192,193,194):
            h=int.from_bytes(blob[p+5:p+7],'big')
            w=int.from_bytes(blob[p+7:p+9],'big')
            check(n>=11 and 0<w<=1920 and 0<h<=1080,'截图最大为 1920 × 1080')
            return
        check(marker not in (0xe1,0xed),'请先移除 EXIF 和其他个人信息')
        p+=n+2
    raise ValueError('请使用标准 JPEG 截图')

def api_fields(m):
    if 'apiVersion' not in m:
        return {}
    level=m['apiVersion']
    check(type(level) in (int,float) and level==1,'不支持此插件接口版本，请将 apiVersion 设为数字 1')
    return {'apiVersion':1}

def port_fields(m):
    if 'portedBy' not in m:
        return {}
    check(clean(m['portedBy'],48),'请填写移植者署名')
    if 'originalVersion' in m:
        check(clean(m['originalVersion'],32),'原作版本格式有误')
    if 'sourceUrl' in m:
        url=m['sourceUrl']
        check(clean(url,220) and re.fullmatch(r'https://tldworkshop\.com/mods/[a-zA-Z0-9_-]+(?:\?target=unity-stable)?',url),
              '原作链接请使用 TLD Workshop 的 MOD 详情页')
    return {k:m[k] for k in ('portedBy','originalVersion','sourceUrl') if k in m}

def check_port_update(old, m):
    if old and 'portedBy' in old:
        check(all(m.get(k)==old.get(k) for k in ('author','portedBy','sourceUrl')),
              '更新移植包时需要保留原作者、移植者和原作链接')

MITNC_TEXT=(ROOT/'LICENSE').read_text(encoding='utf-8')

def require_mitnc(files):
    """Only for new submissions. Keep historical catalogs and local installs readable."""
    choices=[k for k in files if k.lower() in ('license','license.txt')]
    msg='投稿须在 mod.json 同级附一份完整的 MITNC-1.0（No Claude）LICENSE 或 LICENSE.txt，请在仓库投稿页生成。'
    check(len(choices)==1,msg)
    raw=files[choices[0]]
    check(len(raw)<=16384,msg)
    try:
        value=raw.decode('utf-8-sig').replace('\r\n','\n').strip()
    except UnicodeError:
        raise ValueError(msg) from None
    expected=MITNC_TEXT.strip().split('\n')
    lines=value.split('\n')
    check(len(lines)==len(expected) and lines[:3]==expected[:3] and lines[4:]==expected[4:],msg)
    notice=re.fullmatch(r'Copyright \(c\) [0-9]{4}(?:-[0-9]{4})? (.+)',lines[3])
    check(notice and clean(notice[1],128) and notice[1] not in ('[Your Name]','[作者名]','<作者名>'),'请在 MITNC-1.0 版权行填写年份和实际权利人。')

def read_zip(blob):
    check(0<len(blob)<=SIZE and blob[:4]==b'PK\x03\x04','请选择不超过 100 MB（100 MiB）的 ZIP')
    files={}; seen=set(); total=0
    with zipfile.ZipFile(io.BytesIO(blob)) as z:
        check(1<=len(z.infolist())<=512,'ZIP 应包含 1 到 512 项')
        for f in z.infolist():
            check(f.orig_filename==f.filename and not f.flag_bits&1,'路径异常或压缩包加密')
            check(f.compress_type in (0,8),'请使用普通存储或 Deflate 压缩')
            check(stat.S_IFMT(f.external_attr>>16) in (0,stat.S_IFREG,stat.S_IFDIR),'不接受链接或设备文件')
            name=f.filename.removesuffix('/')
            parts=name.split('/')
            check(len(name)<=160 and not re.search(r'[\\:*?"<>|]',name),'路径过长或包含非法字符')
            for part in parts:
                check(clean(part,100) and not part.startswith('.') and not part.endswith('.') and
                      not RESERVED.fullmatch(part),'不支持隐藏文件、保留名称或不安全路径')
            key=name.casefold()
            check(key not in seen,'存在重复路径（含大小写冲突）')
            seen.add(key)
            if f.is_dir():
                check(not f.file_size,'目录项包含数据')
                continue
            total+=f.file_size
            check(total<=EXPANDED,'解压后不能超过 256 MiB')
            check(parts[-1].lower()!='mod.json' or f.file_size<=65536,'mod.json 过大')
            raw=z.read(f)
            check(len(raw)==f.file_size and not raw.startswith(b'MZ'),'文件长度异常或包含程序')
            if Path(name).suffix.lower() in TEXT_FILES:
                check(b'\x00' not in raw,'文本包含空字符')
                raw.decode('utf-8')
            files[name]=raw
    check(files,'ZIP 为空')
    if 'mod.json' not in files:
        top=next(iter(files)).split('/')[0]+'/'
        check(all(k.startswith(top) for k in files),'只能有一个 MOD 目录')
        files={k[len(top):]:v for k,v in files.items()}
    normalized={n.casefold() for n in files}
    for key in files:
        prefix=key.split('/')[:-1]
        check(not any('/'.join(prefix[:i]).casefold() in normalized for i in range(1,len(prefix)+1)), '文件和目录同名')
    check('mod.json' in files and files.get('main.gd',b'').strip(),'缺少 mod.json 或 main.gd')
    check(sum(n.split('/')[-1].lower()=='mod.json' for n in files)==1,'每个压缩包只能包含一个 MOD')
    manifest=json.loads(files['mod.json'].decode('utf-8-sig'),object_pairs_hook=json_dict)
    check(isinstance(manifest,dict),'mod.json 必须是对象')
    for key,limit in [('id',64),('name',60),('version',24),('author',48)]:
        check(clean(manifest.get(key),limit),'请检查字段 '+key)
    check(valid_id(manifest['id']),'ID 格式不正确')
    check(VERSION.fullmatch(manifest['version']),'版本号应为三段数字，例如 1.0.0')
    deps=manifest.get('requires',[])
    check(isinstance(deps,list) and len(deps)<=32 and all(valid_id(d) for d in deps)
          and len(set(deps))==len(deps) and manifest['id'] not in deps,'依赖无效、重复或包含自身')
    api_fields(manifest)
    port_fields(manifest)
    return manifest,files

def archive(files, *, compact=False):
    stream=io.BytesIO()
    with zipfile.ZipFile(stream,'w') as z:
        for key in sorted(files):
            data=files[key]
            item=zipfile.ZipInfo(key,(2026,1,1,0,0,0))
            item.compress_type=zipfile.ZIP_DEFLATED
            item.create_system=3
            item.external_attr=0o100644<<16
            if compact and len(data)>0:
                compressor=zlib.compressobj(9,zlib.DEFLATED,-15)
                compressed=sum(len(compressor.compress(memoryview(data)[pos:pos+1048576])) for pos in range(0,len(data),1048576))
                if compressed+len(compressor.flush())>=len(data):
                    item.compress_type=zipfile.ZIP_STORED
                else:
                    item._compresslevel=9
            with z.open(item,'w') as out:
                for pos in range(0,len(data),1048576):
                    out.write(memoryview(data)[pos:pos+1048576])
    return stream.getvalue()

def repack(files):
    data=archive(files)
    if len(data)>SIZE:
        # Already compressed media can grow under Deflate. Keep those entries stored.
        del data
        data=archive(files,compact=True)
    check(len(data)<=SIZE,'标准化后的 ZIP 超过 100 MB，请减少资源体积后重试。')
    return data

def catalog():
    return json.loads(CATALOG.read_text(encoding='utf-8'))

def ensure_dependencies(mods):
    pending={m['id']:set(m['requires']) for m in mods}
    check(len(pending)==len(mods),'重复 ID')
    resolved=set()
    while pending:
        ready=[key for key,req in pending.items() if req<=resolved]
        check(ready,'存在循环或缺少依赖：'+', '.join(sorted(pending)))
        for key in ready:
            resolved.add(key)
            del pending[key]

def catalog_bytes(rows):
    payload=(json.dumps(rows,ensure_ascii=False,indent=2,allow_nan=False)+'\n').encode('utf8')
    check(len(rows)<=2000 and len(payload)<=1024*1024,'目录超出加载器限制')
    return payload

def add(source,title,summary,category,owner,login,issue,cover='desert',date=None):
    check(clean(title,48) and clean(summary,120) and category in GROUPS,'请核对标题、简介和分类')
    m,files=read_zip(source)
    require_mitnc(files)
    # Only re-pack vetted content. This strips extraneous ZIP metadata and normalizes root paths.
    data=repack(files)
    check(read_zip(data)[0]==m,'打包校验失败')
    mid=m['id'];version=m['version']
    rows=catalog() if CATALOG.exists() else []
    old=next((i for i in rows if i['id']==mid),None)
    if old:
        check(old['owner']==owner,'此 MOD 只能由首次投稿的 GitHub 账号更新')
        check(tuple(map(int,version.split('.')))>tuple(map(int,old['version'].split('.'))),'版本号必须高于当前版本')
        cover=old['cover']
        check_port_update(old,m)
    if owner!=50830705:
        check(not mid.startswith('road.') and m['author'].lower()!='dengjunhe','项目保留名称')
    filename=mid+'-'+version+'.zip'
    target=(SITE.parent/'.review'/'packages' if len(data)>INLINE_SIZE else SITE/'files')/filename
    target.parent.mkdir(parents=True,exist_ok=True)
    check(not target.exists(),'已有同名发布文件')
    row=dict(id=mid,title=title,summary=summary,category=category,version=version,
             author=m['author'],owner=owner,login=login,issue=issue,requires=m.get('requires',[]),
             date=date or dt.datetime.now(dt.timezone.utc).date().isoformat(),cover=cover,
             file=filename,size=len(data),sha256=digest(data),sourceSha256=digest(source),**storage_fields(len(data),issue),**api_fields(m),**port_fields(m))
    if old:
        rows[rows.index(old)]=row
    else:
        rows.append(row)
    ensure_dependencies(rows)
    payload=catalog_bytes(rows)
    target.write_bytes(data)
    tmp=CATALOG.with_suffix('.tmp')
    legacy=SITE/'catalog.json'
    legacy_temp=SITE/'catalog-legacy.tmp'
    previous=legacy.read_bytes() if legacy.is_file() else None
    changed=False
    try:
        tmp.write_bytes(payload)
        if legacy!=CATALOG:
            legacy_temp.write_bytes(catalog_bytes(legacy_catalog(rows)))
            os.replace(legacy_temp,legacy)
            changed=True
        os.replace(tmp,CATALOG)
    except Exception:
        if changed:
            if previous is None:
                legacy.unlink(missing_ok=True)
            else:
                legacy_temp.write_bytes(previous)
                os.replace(legacy_temp,legacy)
        target.unlink(missing_ok=True)
        raise
    return row

def validate():
    rows=catalog()
    ensure_dependencies(rows)
    if CATALOG!=SITE/'catalog.json':
        check(json.loads((SITE/'catalog.json').read_text('utf8'))==legacy_catalog(rows),'旧版兼容目录未同步')
    for r in rows:
        validate_location(r)
        check_shot(r)
        if 'screenshot' in r:
            image=SITE/'screenshots'/(r['screenshot']+'.jpg')
            check(image.is_file() and image.stat().st_size<=MAX_SHOT,'缺少实机截图或图片过大')
            check_shot(r,image.read_bytes())
        check(r['file']==r['id']+'-'+r['version']+'.zip' and valid_id(r['id']) and VERSION.fullmatch(r['version']),'记录文件名异常')
        check(re.fullmatch(r'[0-9a-f]{64}',r['sha256']),'目录 SHA-256 格式异常')
        api_fields(r)
        port_fields(r)
        check(clean(r['title'],48) and clean(r['summary'],120) and r['category'] in GROUPS,'元数据有误')
        check(re.fullmatch(r'[a-z0-9_-]+',r['cover']) and (SITE/'assets'/(r['cover']+'.webp')).is_file(),'缺少封面')
        target=(SITE.parent/'.review'/'packages' if 'releaseTag' in r else SITE/'files')/r['file']
        if 'releaseTag' in r and not target.exists():
            print('远程发布文件，离线仅核对目录',asset_url(r))
            continue
        data=target.read_bytes()
        m,files=read_zip(data)
        check(digest(data)==r['sha256'] and len(data)==r['size'],'文件与清单不符')
        check(all(m[k]==r[k] for k in ['id','author','version']) and m.get('requires',[])==r['requires'],'清单与 MOD 不符')
        check(api_fields(m)==api_fields(r),'API 版本与归档不一致')
        check(port_fields(m)==port_fields(r),'移植信息与包内署名不一致')
        if r['issue'] is None:
            for name,content in files.items():
                check((ROOT/'examples'/r['id']/name).read_bytes().replace(b'\r\n',b'\n')==content.replace(b'\r\n',b'\n'),'示例源文件不匹配')
        print(r['file'],r['sha256'])

def issue_data(number):
    check(number>0,'请输入投稿编号')
    proc=subprocess.run(['gh','api','repos/'+REPO+'/issues/'+str(number)],capture_output=True,timeout=35)
    check(not proc.returncode,'读取 GitHub Issue 失败，请检查网络及 GitHub CLI 登录状态')
    issue=json.loads(proc.stdout)
    check(issue['state']=='open' and 'pull_request' not in issue and issue['user']['type']=='User','仅接受未关闭的个人账号投稿')
    return issue

def inspect(source):
    m,files=read_zip(source)
    require_mitnc(files)
    print(json.dumps(m,ensure_ascii=True,indent=2))
    for key,data in files.items():
        print(ascii(key),len(data),'bytes')
    print('SHA-256',digest(source))

def main():
    parser=argparse.ArgumentParser(description='RoadLoaderHub 目录维护')
    sub=parser.add_subparsers(dest='action',required=True)
    sub.add_parser('check')
    sub.add_parser('inspect').add_argument('zip',type=Path)
    publish=sub.add_parser('approve')
    publish.add_argument('number',type=int)
    publish.add_argument('zip',type=Path)
    publish.add_argument('--sha256',required=True)
    publish.add_argument('--title',required=True)
    publish.add_argument('--summary',required=True)
    publish.add_argument('--category',choices=GROUPS,required=True)
    args=parser.parse_args()
    if args.action=='check':
        validate()
        return
    check(args.zip.stat().st_size<=SIZE,'ZIP 超过 100 MB（100 MiB）')
    source=args.zip.read_bytes()
    if args.action=='inspect':
        inspect(source)
        return
    check(digest(source)==args.sha256,'ZIP 与人工审核的指纹不同')
    issue=issue_data(args.number)
    body=issue.get('body') or ''
    check(re.search(r'(?im)^SHA-256[：:]\s*'+args.sha256+r'\s*$',body),'投稿单缺少与文件匹配的 SHA-256')
    submission_zip(body)
    row=add(source,args.title,args.summary,args.category,issue['user']['id'],issue['user']['login'],args.number)
    validate()
    if 'releaseTag' in row:
        print('大文件已写入 .review/packages。请先按维护手册上传到',asset_url(row),'并核对 SHA-256，切勿提交 .review。')
    print('已生成本地目录和 ZIP，核对 git diff 后提交。')

if __name__=='__main__':
    try:
        main()
    except (ValueError,zipfile.BadZipFile,OSError,subprocess.SubprocessError,RuntimeError,RecursionError) as err:
        sys.exit(str(err))
