import io
import json
import tempfile
import unittest
import zipfile
import hashlib
from pathlib import Path
from unittest.mock import patch
import sys
sys.path.insert(0,str(Path(__file__).resolve().parents[1]/'tools'))
import hub

def package(mid='driver.hello',ver='1.0.0',author='Driver',deps=None,extra=None):
    meta=dict(name='Hello',id=mid,version=ver,author=author,requires=[] if deps is None else deps)
    return hub.archive({'mod.json':json.dumps(meta).encode(),'main.gd':b'extends Node','LICENSE':hub.MITNC_TEXT.replace('2026 Dengjunhe','2026 Driver').encode(),**(extra or {})})

class Checks(unittest.TestCase):
    def test_license_required_for_publication(self):
        _,files=hub.read_zip(package())
        license=files.pop('LICENSE')
        for extra in ({},{'LICENSE':b'MITNC-1.0'},{'LICENSE':license+b'changes'},
                      {'assets/LICENSE':license},{'LICENSE':license,'LICENSE.txt':license},
                      {'LICENSE':license.replace(b'Driver',b'[Your Name]')}):
            with self.assertRaisesRegex(ValueError,'MITNC'):
                hub.add(hub.archive({**files,**extra}), 'Example','Hello','其他',20,'driver',1)
        files['License.txt']=b'\xef\xbb\xbf'+license.replace(b'\n',b'\r\n')
        hub.require_mitnc(hub.read_zip(hub.archive({'mod/'+k:v for k,v in files.items()}))[1])

    def test_fixtures(self):
        hub.validate()
        html=(hub.SITE/'index.html').read_text('utf8')
        package=hub.SITE/'files'/'RoadLoader-1.5.0-win64.zip'
        self.assertIn(package.name,html)
        self.assertIn(hashlib.sha256(package.read_bytes()).hexdigest(),(hub.ROOT/'RELEASE.md').read_text('utf8'))
        sdk=hub.SITE/'files'/'RoadLoader-SDK-1.5.0.zip'
        self.assertIn(sdk.name,(hub.SITE/'develop/index.html').read_text('utf8'))
        self.assertIn(hashlib.sha256(sdk.read_bytes()).hexdigest(),(hub.ROOT/'RELEASE.md').read_text('utf8'))
        with zipfile.ZipFile(package) as z, zipfile.ZipFile(sdk) as kit:
            self.assertIsNone(kit.testzip())
            expected={'LICENSE','index.html','README.txt','kit.js','studio.css','studio.js',
                      'assets/logo.png','assets/desert.webp',
                      'samples/demo.hello.zip','samples/demo.position.zip','samples/demo.fpslink.zip'}
            self.assertCountEqual(kit.namelist(),expected)
            self.assertCountEqual([n[15:] for n in z.namelist() if n.startswith('RoadLoader/SDK/')],expected)
            self.assertFalse({'override.cfg','RoadLoader/latest.log','RoadLoader/enabled.txt','TheLongDrive.exe'}.intersection(z.namelist()))
            self.assertIsNone(z.testzip())
            self.assertIn('RoadLoader.exe',z.namelist())
            for name in ('Hub.cs','HubView.cs','Hub.xaml','Submit.cs','UI.xaml'):
                self.assertIn('RoadLoader/src/'+name,z.namelist())
            self.assertFalse(any(name.startswith('RoadLoader/Hub/') for name in z.namelist()))
            self.assertTrue(z.read('RoadLoader/src/Hub.xaml').lstrip().startswith(b'<Grid'))
            self.assertNotIn(b'hub.ShowDialog()',z.read('RoadLoader/src/Hub.cs'))
            for name in z.namelist():
                if name=='RoadLoader.exe':continue
                if name.startswith('RoadLoader/SDK/'):
                    rel=name.removeprefix('RoadLoader/SDK/')
                    self.assertEqual(z.read(name),kit.read(rel))
                    path=(hub.SITE if rel.startswith('assets/') else hub.SITE/'develop')/rel
                    raw=path.read_bytes()
                    if rel in ('index.html','studio.css'):
                        raw=raw.replace(b'../assets/',b'assets/').replace(b'?v=150',b'')
                    self.assertEqual(z.read(name).replace(b'\r\n',b'\n'),raw.replace(b'\r\n',b'\n'),name)
                    continue
                path=(hub.ROOT/'examples'/name[5:]) if name.startswith('Mods/') else hub.ROOT/'loader'/name
                self.assertTrue(path.is_file(),name)
                self.assertEqual(z.read(name).replace(b'\r\n',b'\n'),path.read_bytes().replace(b'\r\n',b'\n'))
    def test_real_screenshot_metadata(self):
        import screenshot
        original=hub.catalog()
        example=next(r for r in original if 'screenshot' in r)
        jpeg=(hub.SITE/'screenshots'/(example['screenshot']+'.jpg')).read_bytes()
        hub.check_shot(example,jpeg)
        hub.check_shot(dict())
        for bad in [{'screenshot':'../local'}, {'caption':'no shot'}, dict(example,hotkey='X'*25),
                    dict(example,caption='bad\nlabel'),dict(example,screenshot='a'*64)]:
            with self.assertRaises(ValueError):
                hub.check_shot(bad,jpeg)
        with tempfile.TemporaryDirectory() as tmp,patch.object(hub,'SITE',Path(tmp)),patch.object(hub,'CATALOG',Path(tmp)/'catalog-v2.json'):
            hub.CATALOG.write_bytes(hub.catalog_bytes(original))
            old=hub.SITE/'catalog.json'
            old.write_bytes(hub.catalog_bytes(hub.legacy_catalog(original)))
            with self.assertRaises(ValueError):
                screenshot.set_shot(example['id'],'0.0.0',jpeg)
            row=screenshot.set_shot(example['id'],example['version'],jpeg,'显示时间','F6')
            self.assertEqual(row['sha256'],example['sha256'])
            self.assertEqual(row['screenshot'],hashlib.sha256(jpeg).hexdigest())
            self.assertIn(row,hub.catalog())
            self.assertEqual(json.loads(old.read_bytes()),hub.legacy_catalog(hub.catalog()))
            self.assertEqual((hub.SITE/'screenshots'/(row['screenshot']+'.jpg')).read_bytes(),jpeg)

    def test_sdk_samples(self):
        for mid in ('demo.hello','demo.position','demo.fpslink'):
            with self.subTest(mid=mid):
                m,files=hub.read_zip((hub.SITE/'develop/samples'/(mid+'.zip')).read_bytes())
                self.assertEqual(m['id'],mid)
                self.assertEqual(m['author'],'Dengjunhe')
                self.assertEqual(hub.api_fields(m),{'apiVersion':1})
                self.assertEqual(m['requires'],['road.fps'] if mid=='demo.fpslink' else [])
                self.assertEqual(set(files),{'mod.json','main.gd','LICENSE'})
                hub.require_mitnc(files)
                for name,data in files.items():
                    self.assertEqual(data,(hub.ROOT/'examples'/mid/name).read_bytes().replace(b'\r\n',b'\n'))
    def test_guide_packages(self):
        for page in ('DEVELOPING.md','CONTRIBUTING.md'):
            with self.subTest(page=page):
                md=(hub.ROOT/page).read_text('utf8')
                def block(lang):
                    return md.split('```'+lang+'\n',1)[1].split('```',1)[0].encode()
                m,files=hub.read_zip(hub.archive({'mod.json':block('json'),'main.gd':block('gdscript')}))
                self.assertEqual(m['id'],'yourname.hello')
                self.assertEqual(hub.api_fields(m),{'apiVersion':1})
                self.assertIn(b'get_meta("road_api")',files['main.gd'])
                self.assertIn(b'KEY_MASK_ALT | KEY_H',files['main.gd'])
    def test_api_declaration(self):
        self.assertEqual(hub.api_fields({}),{})
        meta,files=hub.read_zip(package())
        def plugin(level):
            return hub.archive({**files,'mod.json':json.dumps(dict(meta,apiVersion=level)).encode()})
        for value in (0,2,-1,1.1,None,True,False,'1',{},[1]):
            with self.subTest(level=value),self.assertRaisesRegex(ValueError,'apiVersion'):
                hub.read_zip(plugin(value))
        with tempfile.TemporaryDirectory() as tmp,patch.object(hub,'SITE',Path(tmp)),patch.object(hub,'CATALOG',Path(tmp)/'catalog.json'):
            (Path(tmp)/'files').mkdir()
            hub.add(plugin(1),'Example','Hello','其他',20,'driver',1)
            self.assertEqual(hub.catalog()[0]['apiVersion'],1)
            row=hub.catalog()[0]
            normalized=hub.read_zip((Path(tmp)/'files'/row['file']).read_bytes())[0]
            self.assertEqual(hub.api_fields(normalized),{'apiVersion':1})
    def test_ports(self):
        rows={r['id']:r for r in hub.catalog()}
        for key,author in [('road.multitool','M-'),('road.ai-traffic','runden'),('road.attach-everything','Kuri')]:
            with self.subTest(key=key):
                r=rows[key]
                self.assertEqual(r['author'],author)
                self.assertEqual(r['portedBy'],'Dengjunhe')
                self.assertTrue(r['sourceUrl'].startswith('https://tldworkshop.com/mods/'))
                manifest,files=hub.read_zip((hub.SITE/'files'/r['file']).read_bytes())
                self.assertEqual(hub.port_fields(manifest),hub.port_fields(r))
                self.assertEqual(set(files),{'main.gd','mod.json','README.md'})
                self.assertIn('原作者：'+author,files['README.md'].decode())
                self.assertIn('移植者：Dengjunhe',files['README.md'].decode())
        self.assertNotIn('portedBy',rows['road.fps'])
    def test_update_preserves_credits(self):
        m=dict(id='demo.port',author='A',portedBy='B',name='Demo',version='1.0.0',sourceUrl='https://tldworkshop.com/mods/demo')
        hub.check_port_update(m,dict(m,originalVersion='2'))
        for key in ('author','portedBy','sourceUrl'):
            with self.assertRaises(ValueError):hub.check_port_update(m,{**m,key:'other'})
        for bad in [dict(portedBy=' '),dict(portedBy=None),dict(sourceUrl='javascript:alert(1)'),dict(sourceUrl='https://tldworkshop.com.example/mods/x'),dict(originalVersion=42)]:
            with self.assertRaises(ValueError):
                hub.read_zip(hub.archive({'mod.json':json.dumps({**m,**bad}).encode(),'main.gd':b'extends Node'}))
    def test_unsafe(self):
        for name in ['../evil.gd','/root.gd','CON.txt','sub/aux.txt','folder/../b.txt','MAIN.gd','.env','sub/mod.json','A:stream.txt','a.json/a.gd']:
            with self.subTest(name=name):
                with self.assertRaises(ValueError):
                    hub.read_zip(package(extra={name:b'a','a.json':b'{}'}))
    def test_resource_names_and_content(self):
        assets={'assets/model/173_2.b3d':b'BB3D\x04\0\0\0\x01\0\0\0',
                'assets/new.Format':b'\0\xff\x80', 'assets/no_suffix':b'\x81\0'}
        m, files=hub.read_zip(package(extra=assets))
        nested=hub.archive({'folder/'+n:b for n,b in files.items()})
        self.assertEqual(hub.read_zip(nested),(m,files))
        self.assertEqual({n:files[n] for n in assets},assets)
        for name in ('bad.exe','bad.dll','assets/model/fake.b3d','no_suffix'):
            with self.subTest(name=name), self.assertRaisesRegex(ValueError,'包含程序'):
                hub.read_zip(package(extra={name:b'MZ\0\0'}))
        with self.assertRaisesRegex(ValueError,'文件和目录同名'):
            hub.read_zip(package(extra={'assets':b'x',**assets}))
    def test_original_backslash(self):
        # Windows normalizes backslashes when writing a ZipInfo. Test the actual on-disk name.
        blob=package(extra={'x/hello.txt':b'content'}).replace(b'x/hello.txt',b'x\\hello.txt')
        with self.assertRaises(ValueError):hub.read_zip(blob)
    def test_meta(self):
        for item in [dict(mid='X'),dict(mid='foo..bar'),dict(mid='con'),dict(author=''),dict(deps=['driver.hello']),dict(deps=['a','a']),dict(ver='1.000.0'),dict(ver='0.1'),dict(extra={'main.gd':b''})]:
            with self.assertRaises(ValueError):hub.read_zip(package(**item))
    def test_nested(self):
        m,files=hub.read_zip(package())
        self.assertEqual(hub.read_zip(hub.archive({'folder/'+f:data for f,data in files.items()}))[0],m)
    def test_symlink(self):
        data=io.BytesIO()
        with zipfile.ZipFile(data,'w') as z:
            item=zipfile.ZipInfo('foo.txt');item.external_attr=0o120777<<16
            z.writestr(item,'ignored')
        with self.assertRaises(ValueError):hub.read_zip(data.getvalue())
    def test_cycles(self):
        with self.assertRaises(ValueError):
            hub.ensure_dependencies([dict(id='a',requires=['b']),dict(id='b',requires=['a'])])
    def test_update(self):
        with tempfile.TemporaryDirectory() as tmp,patch.object(hub,'SITE',Path(tmp)),patch.object(hub,'CATALOG',Path(tmp)/'catalog.json'):
            (Path(tmp)/'files').mkdir()
            def add(blob,user=20):return hub.add(blob,'Example','Hello','其他',user,'driver',1)
            add(package())
            with self.assertRaises(ValueError):add(package())
            with self.assertRaises(ValueError):add(package(ver='1.0.1'),21)
            with self.assertRaises(ValueError):add(package(mid='road.secret'))
            with self.assertRaises(ValueError):add(package(mid='x',deps=['other']))
            add(package(ver='1.1.0'))
            self.assertEqual(len(hub.catalog()),1)
            self.assertEqual(hub.catalog()[0]['version'],'1.1.0')
    def test_release_links_and_legacy_compatibility(self):
        link='https://github.com/u/demo/releases/download/v1/example.zip'
        self.assertEqual(hub.submission_zip('Package\n'+link),link)
        self.assertTrue(hub.safe_attachment('https://github.com/user-attachments/files/123/demo.zip'))
        for bad in (link+'?x=y',link+'#bad',link.replace('example','foo%2Fbar'),link.replace('u/demo','u/..'),link+'\n'+link):
            with self.assertRaises(ValueError):hub.submission_zip(bad)
        def item(mid,size=300,deps=None):
            return dict(id=mid,issue=105,size=size,requires=deps or [],**hub.storage_fields(size,105))
        rows=[item('aa'),item('bb',hub.SIZE),item('cc',deps=['bb']),item('dd',deps=['cc']),item('ee',hub.INLINE_SIZE)]
        self.assertEqual([r['id'] for r in hub.legacy_catalog(rows)],['aa','ee'])
        self.assertEqual(hub.storage_fields(hub.SIZE,100),{'releaseTag':'mods-1'})
        self.assertEqual(hub.storage_fields(hub.SIZE,101),{'releaseTag':'mods-2'})
        with self.assertRaises(ValueError):hub.validate_location(dict(rows[1],releaseTag='../../owner'))
        for invalid in (0,hub.SIZE+1,True):
            with self.assertRaises(ValueError):hub.storage_fields(invalid,1)
    def test_public_and_legacy_catalog_updates(self):
        import random
        with tempfile.TemporaryDirectory() as tmp:
            site=Path(tmp)/'docs'
            site.mkdir()
            with patch.object(hub,'SITE',site),patch.object(hub,'CATALOG',site/'catalog-v2.json'),patch.object(hub,'INLINE_SIZE',3500):
                def publish(blob,number):
                    return hub.add(blob,'Example','Hello','其他',20,'driver',number)
                publish(package(mid='small.demo'),1)
                large=publish(package(mid='large.demo',extra={'image.png':random.Random(83).randbytes(4096)}),101)
                publish(package(mid='addon.demo',deps=['large.demo']),102)
                self.assertEqual(large['releaseTag'],'mods-2')
                self.assertEqual(len(hub.catalog()),3)
                self.assertEqual([r['id'] for r in json.loads((site/'catalog.json').read_bytes())],['small.demo'])
                self.assertTrue((site.parent/'.review/packages'/large['file']).is_file())
                self.assertFalse((site/'files'/large['file']).exists())

    def test_compaction_of_precompressed_media(self):
        import random
        data={'texture.webp':random.Random(100).randbytes(32768)}
        optimal=hub.archive(data,compact=True)
        self.assertLess(len(optimal),len(hub.archive(data)))
        with patch.object(hub,'SIZE',len(optimal)):
            self.assertEqual(hub.repack(data),optimal)
    def test_size(self):
        self.assertEqual(hub.SIZE,104857600)
        self.assertEqual(hub.EXPANDED,268435456)
        with patch.object(hub,'SIZE',300),self.assertRaises(ValueError):hub.read_zip(b'x'*301)
        with patch.object(hub,'EXPANDED',512):
            with self.assertRaises(ValueError):hub.read_zip(package(extra={'x.txt':b'a'*2048}))

if __name__=='__main__': unittest.main()
