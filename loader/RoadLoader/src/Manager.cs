using System;
using System.IO;
using System.Threading;
using System.IO.Compression;
using System.Text;
using System.Text.RegularExpressions;
using System.Linq;
using System.Collections.Generic;
using System.Web.Script.Serialization;
using System.Diagnostics;
using System.Windows;
using System.Windows.Controls;
using System.Windows.Input;
using System.Windows.Media;
using System.Windows.Media.Imaging;
using System.Windows.Markup;
using System.Reflection;
using Microsoft.Win32;
[assembly:AssemblyTitle("RoadLoader")]
[assembly:AssemblyCompany("Dengjunhe")]
[assembly:AssemblyProduct("RoadLoader")]
[assembly:AssemblyVersion("1.4.0.0")]

partial class Manager {
    static readonly string Root = AppDomain.CurrentDomain.BaseDirectory;
    static readonly string Home = Path.Combine(Root,"RoadLoader");
    static readonly string Mods = Path.Combine(Root,"Mods");
    static readonly string EnabledFile = Path.Combine(Home,"enabled.txt");
    static readonly string Config = Path.Combine(Root,"override.cfg");
    static readonly string Game = Path.Combine(Root,"TheLongDrive.exe");
    static readonly UTF8Encoding Utf = new UTF8Encoding(false,true);
    static readonly bool Chinese = System.Globalization.CultureInfo.CurrentUICulture.TwoLetterISOLanguageName=="zh";
    static string T(string zh,string en){return Chinese?zh:en;}
    static void Check(bool ok,string why){if(!ok) throw new InvalidDataException(why);}
    static bool Valid(string id){return id!=null && id.Length<=64 && Regex.IsMatch(id,@"\A[a-z0-9][a-z0-9_-]*(?:\.[a-z0-9_-]+)*\z");}
    public class Manifest {
        public string id,name,version,author,portedBy,sourceUrl,originalVersion;
        public string[] requires;
        public int? apiVersion;
    }
    static string Credits(string author,string porter) {
        if(String.IsNullOrWhiteSpace(porter))return author;
        return T("原作者：","Original author: ")+author+"\n"+T("移植者：","Ported by: ")+porter;
    }
    static bool CreditText(string s,int limit){
        return !String.IsNullOrWhiteSpace(s)&&s==s.Trim()&&s.Length<=limit&&!Regex.IsMatch(s,@"[\p{Cc}\u200B-\u200F\u202A-\u202E\u2066-\u2069\uFEFF]");
    }
    static string OptionalCredit(Dictionary<string,object> row,string key,int limit){
        if(!row.ContainsKey(key))return null;
        var value=row[key] as string;
        Check(CreditText(value,limit),"Invalid "+key);
        return value;
    }
    static Manifest ReadMod(string path) {
        string file=Path.Combine(path,"mod.json");
        Check(File.Exists(file)&&new FileInfo(file).Length<=65536,"Missing or oversized mod.json");
        var m=ParseManifest(File.ReadAllText(file,Utf));
        Check(File.Exists(Path.Combine(path,"main.gd")),"Missing main.gd");
        return m;
    }
    static Manifest ParseManifest(string text){
        var json=new JavaScriptSerializer{MaxJsonLength=65536,RecursionLimit=20};
        var obj=json.DeserializeObject(text) as Dictionary<string,object>;
        Check(obj!=null && new[]{"id","name","version"}.All(k=>obj.ContainsKey(k)&&obj[k] is string),"Invalid mod.json");
        var m=new Manifest{id=(string)obj["id"],name=(string)obj["name"],version=(string)obj["version"],requires=new string[0]};
        if(obj.ContainsKey("apiVersion")){
            var api=obj["apiVersion"];
            Check((api is int||api is long||api is decimal||api is double) && Convert.ToDouble(api)==1.0,
                T("插件接口版本不受支持。本版支持 apiVersion 1。","Unsupported plugin API. Expected apiVersion 1."));
            m.apiVersion=1;
        }
        m.author=obj.ContainsKey("author") ? obj["author"] as string : null;
        m.portedBy=OptionalCredit(obj,"portedBy",48);
        if(m.portedBy!=null){
            Check(CreditText(m.author,48),"Missing original author");
            m.originalVersion=OptionalCredit(obj,"originalVersion",32);
            m.sourceUrl=OptionalCredit(obj,"sourceUrl",220);
        }
        if(obj.ContainsKey("requires")){
            var deps=obj["requires"] as object[];
            Check(deps!=null && deps.All(x=>Valid(x as string)),"Invalid requires");
            m.requires=deps.Cast<string>().ToArray();
        }
        Check(Valid(m.id)&&!String.IsNullOrWhiteSpace(m.name)&&!String.IsNullOrWhiteSpace(m.version),"Invalid id, name or version");
        return m;
    }
    static void SafePart(string s) {
        Check(s.Length>0 && s==s.Trim() && !s.EndsWith(".") && s.IndexOfAny(Path.GetInvalidFileNameChars())<0 &&
            !Regex.IsMatch(s,@"^(con|prn|aux|nul|com[0-9¹²³]|lpt[0-9¹²³]) *(\.|$)",RegexOptions.IgnoreCase),"Invalid ZIP path");
    }
    static string Import(string file,Listing expected=null){
        return ImportChecked(file,expected,CancellationToken.None);
    }
    static string ImportChecked(string file,Listing expected,CancellationToken cancel){
        cancel.ThrowIfCancellationRequested();
        var length=new FileInfo(file).Length;
        Check(length>0&&length<=MaxPackage,T("请选择不超过 100 MB（100 MiB）的 ZIP。","Choose a ZIP up to 100 MiB."));
        Directory.CreateDirectory(Mods);
        string temp=Path.Combine(Home,"import-"+Guid.NewGuid().ToString("N"));
        Directory.CreateDirectory(temp);
        try {
            using(var z=ZipFile.OpenRead(file)){
                Check(z.Entries.Count<=4096,"Too many entries");
                long left=256L*1024*1024;
                foreach(var e in z.Entries){
                    cancel.ThrowIfCancellationRequested();
                    var name=e.FullName.Replace('\\','/');
                    bool dir=name.EndsWith("/");
                    foreach(string part in name.TrimEnd('/').Split('/')) SafePart(part);
                    if(dir)continue;
                    Check(e.Length<=left,T("ZIP 解压后不能超过 256 MiB。","ZIP exceeds 256 MiB when unpacked."));
                    var target=Path.GetFullPath(Path.Combine(temp,name));
                    Check(target.StartsWith(temp+"\\",StringComparison.OrdinalIgnoreCase),"Invalid ZIP path");
                    Directory.CreateDirectory(Path.GetDirectoryName(target));
                    using(var source=e.Open())
                    using(var output=new FileStream(target,FileMode.CreateNew)){
                        byte[] buf=new byte[65536];
                        int n;
                        while((n=source.Read(buf,0,buf.Length))>0){
                            cancel.ThrowIfCancellationRequested();
                            left-=n; Check(left>=0,"ZIP exceeds 256 MiB");
                            output.Write(buf,0,n);
                        }
                    }
                }
            }
            var sub=Directory.GetDirectories(temp);
            string path=File.Exists(Path.Combine(temp,"mod.json"))?temp:
                (sub.Length==1 && Directory.GetFiles(temp).Length==0?sub[0]:temp);
            var m=ReadMod(path);
            if(expected!=null){
                Check(m.id==expected.id && m.version==expected.version && m.apiVersion==expected.apiVersion && m.author==expected.author && m.portedBy==expected.portedBy &&
                      (m.portedBy==null || (m.sourceUrl==expected.sourceUrl && m.originalVersion==expected.originalVersion)) && m.requires.SequenceEqual(expected.requires),
                    T("清单与在线记录不符，已取消安装。","Package metadata mismatch."));
            }
            SafePart(m.id);
            string dest=Path.Combine(Mods,m.id);
            Check(!Directory.Exists(dest),T("同名 MOD 已存在，请先备份并移走旧版。","Already installed. Back up and move the old folder first."));
            cancel.ThrowIfCancellationRequested();
            var ids=Active(); if(ids.Remove(m.id)) Save(ids);
            Directory.Move(path,dest);
            return m.id;
        } finally { if(Directory.Exists(temp)) Directory.Delete(temp,true); }
    }
    static HashSet<string> Active(){
        return new HashSet<string>(File.Exists(EnabledFile)?File.ReadAllLines(EnabledFile).Select(x=>x.Trim()).Where(Valid):new string[0]);
    }
    static void Save(IEnumerable<string> ids){
        string tmp=EnabledFile+"."+Guid.NewGuid().ToString("N");
        try {
            File.WriteAllLines(tmp,ids.OrderBy(x=>x,StringComparer.Ordinal),Utf);
            if(File.Exists(EnabledFile)) File.Replace(tmp,EnabledFile,null);
            else File.Move(tmp,EnabledFile);
        } finally {if(File.Exists(tmp)) File.Delete(tmp);}
    }
    static string Content(){
        return "; RoadLoader 1.0\r\n[autoload]\r\nRoadLoader=\"*"+Path.Combine(Home,"loader.gd").Replace('\\','/')+"\"\r\n";
    }
    static bool Installed(){return File.Exists(Config) && new FileInfo(Config).Length < 16384 && File.ReadAllText(Config)==Content();}
    static void Verify(){
        Check(File.Exists(Game)&&File.Exists(Path.Combine(Home,"loader.gd")),T("请将完整安装包解压到游戏目录。","Extract the complete package beside TheLongDrive.exe."));
        using(var f=File.Open(Game,FileMode.Open,FileAccess.Read,FileShare.ReadWrite))
        using(var r=new BinaryReader(f)){
            f.Seek(-12,SeekOrigin.End);
            long size=r.ReadInt64();
            Check(size>32&&size<=f.Length-12&&r.ReadUInt32()==0x43504447,"Expected Godot embedded PCK (new-test)");
            f.Seek(-12-size,SeekOrigin.End);
            Check(r.ReadUInt32()==0x43504447&&r.ReadUInt32()==4&&r.ReadUInt32()==4&&r.ReadUInt32()==8,"Requires Godot 4.8 (new-test)");
        }
    }
    static void Install(){
        Verify();
        if(Installed())return;
        Check(!File.Exists(Config),T("已有 override.cfg，为保护原配置，未写入。请查看说明。","Existing override.cfg left untouched. See README."));
        using(var fs=new FileStream(Config,FileMode.CreateNew,FileAccess.Write)){
            byte[] b=Utf.GetBytes(Content()); fs.Write(b,0,b.Length);
        }
    }
    static void RemoveLoader(){
        if(!File.Exists(Config))return;
        Check(Installed(),T("配置已更改，未删除。","Configuration changed. Left untouched."));
        File.Delete(Config);
    }
    static void Open(string target){Process.Start(new ProcessStartInfo(target){UseShellExecute=true});}
}
