"""Package the tested loader and offline API guide. Python 3.10+, no dependencies."""
from pathlib import Path
from zipfile import ZipFile,ZipInfo,ZIP_DEFLATED
import hashlib

root=Path(__file__).resolve().parents[2]
release='1.5.0'
base=root/'RoadLoader'
web=root.parent/'docs'/'develop'
installed=base/'SDK'
resources=['LICENSE','index.html','studio.css','kit.js','studio.js','README.txt',
           'samples/demo.hello.zip','samples/demo.position.zip','samples/demo.fpslink.zip']
images=['assets/desert.webp','assets/logo.png']
files=['RoadLoader/LICENSE','RoadLoader.exe','RoadLoader/loader.gd','RoadLoader/README.txt',
       'RoadLoader/art/Desert.png','RoadLoader/art/RoadLoader.png','RoadLoader/art/RoadLoader.ico',
       'RoadLoader/src/Hub.cs','RoadLoader/src/HubView.cs','RoadLoader/src/Submit.cs','RoadLoader/src/Hub.xaml','RoadLoader/src/UI.xaml','RoadLoader/src/Desktop.cs',
       'RoadLoader/src/IconMaker.cs','RoadLoader/src/Manager.cs','RoadLoader/src/build.ps1','RoadLoader/src/package.py',
       'Mods/road.fps/main.gd','Mods/road.fps/mod.json']

def offline_files():
    if root.name=='loader' and (web/'index.html').is_file():
        data={n:(web/n).read_bytes() for n in resources}
        for name in images:
            data[name]=(web.parent/name).read_bytes()
        for name in ['index.html','studio.css']:
            data[name]=data[name].replace(b'../assets/',b'assets/').replace(b'?v=150',b'')
    else:
        data={n:(installed/n).read_bytes() for n in resources+images}
    assert b'apiVersion' in data['kit.js'] and release.encode() in data['index.html']
    return data

def archive(path,data):
    with ZipFile(path,'w') as z:
        for name,raw in sorted(data.items()):
            info=ZipInfo(name,(2026,1,1,0,0,0))
            info.compress_type=ZIP_DEFLATED
            info.create_system=3
            info.external_attr=0o100644<<16
            z.writestr(info,raw)
    with ZipFile(path) as z:
        assert z.testzip() is None and z.namelist()==sorted(data)
        for n,raw in data.items():
            assert z.read(n)==raw
    print(path.name,path.stat().st_size,hashlib.sha256(path.read_bytes()).hexdigest())

if __name__=='__main__':
    sdk=offline_files()
    archive(root/'RoadLoader-SDK-1.5.0.zip',sdk)
    payload={name:(root/name).read_bytes() for name in files}
    payload.update({'RoadLoader/SDK/'+n:blob for n,blob in sdk.items()})
    assert ('const VERSION := "'+release+'"').encode() in payload['RoadLoader/loader.gd']
    archive(root/('RoadLoader-'+release+'-win64.zip'),payload)
