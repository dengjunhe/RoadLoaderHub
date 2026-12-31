// Build and run this test with tests/launcher.ps1. No GUI, credentials or live GitHub requests.
using System;
using System.Collections;
using System.Globalization;
using System.IO.Compression;
using System.IO;
using System.Linq;
using System.Net;
using System.Reflection;
using System.Threading;
using System.Windows;
using System.Windows.Controls;
using System.Windows.Threading;

class LauncherTest {
    class Offline : IWebProxy {
        public ICredentials Credentials { get;set; }
        public bool IsBypassed(Uri url){return false;}
        public Uri GetProxy(Uri url){throw new InvalidOperationException("offline test");}
    }
    const BindingFlags flags=BindingFlags.NonPublic|BindingFlags.Public|BindingFlags.Instance|BindingFlags.Static;
    static Type type;
    static object ui;
    static Grid hub;
    static object Invoke(string name,params object[] values){return type.GetMethod(name,flags).Invoke(ui,values);}
    static object Field(string name){return type.GetField(name,flags).GetValue(ui);}
    static object Prop(object item,string name){return item.GetType().GetProperty(name).GetValue(item,null);}
    static T Control<T>(string name) where T:class {return (T)hub.FindName(name);}
    static object[] Cards(){return Control<ItemsControl>("Cards").Items.Cast<object>().ToArray();}
    static string Id(object card){return (string)Prop(Prop(card,"Mod"),"id");}
    static void Check(bool ok,string text){
        if(!ok)throw new InvalidDataException(text);
        Console.WriteLine("PASS "+text);
    }
    static void Wait(){
        var stop=DateTime.UtcNow.AddSeconds(18);
        while((bool)Field("reloading")||Field("pictures")!=null||(bool)Field("preparing")){
            if(stop<DateTime.UtcNow)throw new TimeoutException();
            Dispatcher.CurrentDispatcher.Invoke(DispatcherPriority.Background,new Action(delegate{}));
            Thread.Sleep(12);
        }
    }
    [STAThread] static void Main(string[] args){
        var docs=Path.GetFullPath(args[0]);
        Thread.CurrentThread.CurrentUICulture=new CultureInfo(args[1]);
        var app=new Application();
        SynchronizationContext.SetSynchronizationContext(new DispatcherSynchronizationContext());
        WebRequest.DefaultWebProxy=new Offline();
        type=Assembly.LoadFrom("RoadLoader.exe").GetType("Manager",true);
        ui=Activator.CreateInstance(type,true);
        var window=(Window)Field("window");
        Check(!(bool)Field("onHub")&&Field("hub")==null,"Local view opens offline");
        Invoke("ShowHub");
        hub=(Grid)Field("hub");
        Wait();
        Check(!(bool)Field("online")&&!(bool)Field("hasIndex")&&Control<Button>("Reset").IsEnabled,"Offline retry with no cache");
        string cache=Path.Combine("RoadLoader","Hub","catalog-v2.json");
        var data=File.ReadAllBytes(Path.Combine(docs,"catalog-v2.json"));
        File.WriteAllBytes(cache,data);
        Invoke("ReloadCatalog");Wait();
        Check(!(bool)Field("online")&&(bool)Field("hasIndex")&&Cards().Length>0,"Offline reload reads last good catalog");
        Check(window.OwnedWindows.Count==0,"No secondary window");
        var catalog=(IEnumerable)Invoke("DecodeCatalog",data);
        var first=catalog.Cast<object>().First(m=>Prop(m,"screenshot")!=null&&
            Prop(m,"releaseTag")==null&&!Directory.Exists(Path.Combine("Mods",(string)Prop(m,"id"))));
        var target=(string)Prop(first,"id");
        var query=Control<TextBox>("Query");
        query.Text=target;
        Wait();
        var cached=Cards().First(c=>Id(c)==target);
        Check(Prop(cached,"Photo")!=null&&!(bool)Prop(cached,"CanAct"),"Read-only image cache");
        Invoke("AcceptCatalog",catalog,true);Wait();
        var card=Cards().First(c=>Id(c)==target);
        Check((bool)Prop(card,"CanAct"),"Fresh entries can be installed");
        Invoke("Star",card);
        Invoke("ChangeMode",3);
        Check(Cards().Length==1&&File.ReadAllText("RoadLoader/Hub/favorites.txt").Trim()==target,"Local favorites");
        Invoke("SelectPage",false);
        Invoke("SelectPage",true);
        Check(query.Text==target&&Cards().Length==1,"Filters survive tab switch");
        Invoke("ShowDetail",card,false);Wait();
        Invoke("ShowPhoto",true);
        Check(Control<Grid>("Lightbox").IsVisible||Control<Grid>("Lightbox").Visibility==Visibility.Visible,"In-window full screenshot");
        Invoke("ShowPhoto",false);
        Invoke("BackToResults");
        foreach(int width in new[]{800,1080,1440}){
            var surface=(FrameworkElement)window.Content;
            var size=new Size(width,width<1000?520:810);
            window.Height=size.Height+40;
            Invoke("SizeBanner");
            surface.Measure(size);surface.Arrange(new Rect(size));surface.UpdateLayout();
            Check((int)Control<ItemsControl>("Cards").Tag==(width==800?1:width==1080?3:4),"Responsive layout "+width);
        }
        var zip=File.ReadAllBytes(Path.Combine(docs,"files",(string)Prop(first,"file")));
        var wrong=zip.ToArray();wrong[wrong.Length/2]^=1;
        bool rejected=false;
        try{Invoke("InstallListing",first,wrong);}
        catch(TargetInvocationException e){rejected=e.GetBaseException() is InvalidDataException;}
        Check(rejected&&!Directory.Exists("Mods/"+target),"Reject corrupt package");
        Check((string)Invoke("InstallListing",first,zip)==target,"Install reviewed bytes");
        Invoke("Refresh");
        Check((bool)Prop(card,"Present")&&!File.Exists("RoadLoader/enabled.txt"),"Installed, never auto-enabled");
        const string model="assets/model/173_2.b3d";
        byte[] data3d={66,66,51,68,4,0,0,0,1,0,0,0};
        var demo=Path.Combine(docs,"develop/samples/demo.hello.zip");
        foreach(var test in new[]{"resources.zip","blocked.zip"}){
            File.Copy(demo,test);
            using(var z=ZipFile.Open(test,ZipArchiveMode.Update)){
                using(var output=z.CreateEntry(model).Open()){
                    var bytes=test=="resources.zip"?data3d:new byte[]{77,90,0,0};
                    output.Write(bytes,0,bytes.Length);
                }
                foreach(var n in new[]{"assets/texture.Xsz","assets/raw"})
                    using(var output=z.CreateEntry(n).Open())output.Write(new byte[]{0,255},0,2);
            }
        }
        Check(Invoke("InspectZip","resources.zip",CancellationToken.None)!=null,"Custom resource preflight");
        rejected=false;
        try{Invoke("InspectZip","blocked.zip",CancellationToken.None);}
        catch(TargetInvocationException e){rejected=e.GetBaseException() is InvalidDataException;}
        Check(rejected,"Detect executable contents inside a model");
        Check((string)Invoke("Import","resources.zip",null)=="demo.hello" &&
              File.ReadAllBytes("Mods/demo.hello/"+model).SequenceEqual(data3d) &&
              File.ReadAllBytes("Mods/demo.hello/assets/raw").SequenceEqual(new byte[]{0,255}) &&
              File.ReadAllBytes("Mods/demo.hello/assets/texture.Xsz").SequenceEqual(new byte[]{0,255}),
              "Preserve B3D and unknown assets on import");
        File.Copy("resources.zip","legacy.zip");
        using(var plain=ZipFile.Open("legacy.zip",ZipArchiveMode.Update))plain.GetEntry("LICENSE").Delete();
        var before=File.ReadAllBytes("legacy.zip");
        var legacy=Invoke("InspectZip","legacy.zip",CancellationToken.None);
        rejected=false;
        try{Invoke("PrepareDraft",legacy,"其他","Smoke test","");}
        catch(TargetInvocationException){rejected=true;}
        Check(rejected,"Unlicensed ZIP cannot generate a draft");
        Invoke("WithLicense",legacy,"ready.zip",CancellationToken.None);
        Check(before.SequenceEqual(File.ReadAllBytes("legacy.zip")),"Original preserved");
        using(var changed=ZipFile.Open("ready.zip",ZipArchiveMode.Update)){
            using(var reader=new StreamReader(changed.GetEntry("LICENSE").Open()))
                Check(reader.ReadToEnd().Contains("Copyright (c) "+DateTime.Now.Year+" Dengjunhe"),"Generated license credit");
            using(var raw=new MemoryStream()){
                using(var stream=changed.GetEntry(model).Open())stream.CopyTo(raw);
                Check(raw.ToArray().SequenceEqual(data3d),"Resources preserved in licensed copy");
            }
            changed.GetEntry("LICENSE").Delete();
            using(var writer=new StreamWriter(changed.CreateEntry("LICENSE").Open()))writer.Write("MITNC-1.0");
        }
        rejected=false;
        try{Invoke("InspectZip","ready.zip",CancellationToken.None);}
        catch(TargetInvocationException e){rejected=e.GetBaseException() is InvalidDataException;}
        Check(rejected,"Reject incomplete license");
        Invoke("SubmissionView",true);
        Invoke("CheckSubmission",(object)new[]{Path.GetFullPath("resources.zip")});
        Wait();
        Check(Field("candidate")!=null&&!Control<Button>("Draft").IsEnabled,"Submission consent");
        var text=(string[])Invoke("PrepareDraft",Field("candidate"),"其他","Smoke test","");
        Check(text[1].Contains("MOD ID: demo.hello")&&text[1].Contains("SHA-256: ")&&text[1].Contains("MITNC-1.0"),"Manifest-bound submission draft");
        Invoke("CloseHub");
        GC.KeepAlive(app);
    }
}
