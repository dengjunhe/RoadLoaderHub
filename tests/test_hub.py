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
    return hub.archive({'mod.json':json.dumps(meta).encode(),'main.gd':b'extends Node',**(extra or {})})

class Checks(unittest.TestCase):
    def test_fixtures(self):
        hub.validate()
        html=(hub.SITE/'index.html').read_text('utf8')
        package=hub.SITE/'files'/'RoadLoader-1.2.2-win64.zip'
        self.assertIn(package.name,html)
        self.assertIn(hashlib.sha256(package.read_bytes()).hexdigest(),(hub.ROOT/'RELEASE.md').read_text('utf8'))
        with zipfile.ZipFile(package) as z:
            self.assertIsNone(z.testzip())
            self.assertIn('RoadLoader.exe',z.namelist())
            self.assertIn('RoadLoader/src/Hub.cs',z.namelist())
            for name in z.namelist():
                if name=='RoadLoader.exe':continue
                path=(hub.ROOT/'examples'/name[5:]) if name.startswith('Mods/') else hub.ROOT/'loader'/name
                self.assertTrue(path.is_file(),name)
                self.assertEqual(z.read(name).replace(b'\r\n',b'\n'),path.read_bytes().replace(b'\r\n',b'\n'))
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
        for name in ['../evil.gd','/root.gd','CON.txt','sub/aux.txt','folder/../b.txt','a.exe','a.cmd','a.zip','MAIN.gd','.env','x.dll','sub/mod.json','A:stream.txt','a.json/a.gd']:
            with self.subTest(name=name):
                with self.assertRaises(ValueError):
                    hub.read_zip(package(extra={name:b'a','a.json':b'{}'}))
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
    def test_size(self):
        with self.assertRaises(ValueError):hub.read_zip(b'x'*(hub.SIZE+1))
        with patch.object(hub,'EXPANDED',512):
            with self.assertRaises(ValueError):hub.read_zip(package(extra={'x.txt':b'a'*2048}))

if __name__=='__main__': unittest.main()
