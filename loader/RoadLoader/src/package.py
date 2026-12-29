from pathlib import Path
from zipfile import ZipFile,ZIP_DEFLATED
root=Path(__file__).resolve().parents[2]
out=root/'RoadLoader-1.2.2-win64.zip'
files=['RoadLoader.exe','RoadLoader/src/Hub.cs','RoadLoader/src/Hub.xaml','RoadLoader/src/UI.xaml','RoadLoader/src/Desktop.cs','RoadLoader/src/IconMaker.cs','RoadLoader/art/Desert.png','RoadLoader/art/RoadLoader.png','RoadLoader/art/RoadLoader.ico','RoadLoader/loader.gd','RoadLoader/README.txt','RoadLoader/src/Manager.cs','RoadLoader/src/build.ps1','RoadLoader/src/package.py','Mods/road.fps/main.gd','Mods/road.fps/mod.json']
with ZipFile(out,'w',ZIP_DEFLATED) as z:
    for name in files:
        z.write(root/name,name)
with ZipFile(out) as z:
    assert z.testzip() is None
    assert z.namelist()==files
    print(out,out.stat().st_size)
