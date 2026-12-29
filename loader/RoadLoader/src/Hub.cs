using System;
using System.Linq;
using System.Text;
using System.IO;
using System.Net;
using System.Threading;
using System.Threading.Tasks;
using System.Security.Cryptography;
using System.Collections.Generic;
using System.Text.RegularExpressions;
using System.Web.Script.Serialization;
using System.Windows;
using System.Windows.Controls;
using System.Windows.Input;
using System.Windows.Media;
using System.Windows.Markup;

partial class Manager {
    const string HubURL="https://dengjunhe.github.io/RoadLoaderHub/";
    const string HubMirror="https://raw.githubusercontent.com/dengjunhe/RoadLoaderHub/main/docs/";
    const int MaxPackage=8*1024*1024;
    public class Listing {
        public string title {get;set;}
        public string summary {get;set;}
        public string author {get;set;}
        public string portedBy {get;set;}
        public string originalVersion {get;set;}
        public string sourceUrl {get;set;}
        public string id {get;set;}
        public string version {get;set;}
        public string file {get;set;}
        public string sha256 {get;set;}
        public string category {get;set;}
        public string[] requires {get;set;}
        public int size {get;set;}
        public int? apiVersion {get;set;}
        public bool Compatible {get{return apiVersion==null||apiVersion==1;}}
        public string Heading {get{return title+"    v"+version;}}
        public string Byline {get{return (portedBy==null?author+"   /   ":"")+id+"   /   "+category+(portedBy==null?"":"\n"+Credits(author,portedBy));}}
        public string Description {get{return summary;}}
        public string Dependency {get{return (apiVersion.HasValue?"API "+apiVersion+"   /   ":"")+(requires.Length==0?T("无依赖","No dependencies"):T("依赖 ","Requires ")+String.Join(", ",requires));}}
        public string FileSize {get{return size<1024?size+" B":(size/1024.0).ToString("0.#")+" KiB";}}
        public bool Available {get{return Compatible && !Directory.Exists(Path.Combine(Mods,id));}}
        public string ActionText {get{
            if(!Compatible)return T("升级加载器","Update loader");
            if(Available)return T("下载安装","Install");
            try{
                var local=ReadMod(Path.Combine(Mods,id));
                if(local.version!=version)return T("本地 v","Local v")+local.version;
            }catch{}
            return T("已安装","Installed");
        }}
        public string ToolTip {get{if(!Compatible)return T("需要更新的 RoadLoader 插件接口","A newer RoadLoader API is required");return Available?"SHA-256 "+sha256:T("已存在同名目录。更新前请先停用并备份旧版。","Folder exists. Disable and back up the installed copy before updating.");}}
    }
    static string Hash(byte[] data) {
        using(var sha=SHA256.Create())return BitConverter.ToString(sha.ComputeHash(data)).Replace("-","").ToLowerInvariant();
    }
    static Listing[] DecodeCatalog(byte[] bytes) {
        var all=new JavaScriptSerializer{MaxJsonLength=1024*1024,RecursionLimit=12}.Deserialize<Listing[]>(Utf.GetString(bytes).TrimStart('\uFEFF'));
        Check(all!=null&&all.Length<=2000,"Invalid catalog");
        var seen=new HashSet<string>();
        foreach(var m in all){
            Check(m!=null&&Valid(m.id)&&seen.Add(m.id)&&m.version!=null&&Regex.IsMatch(m.version,@"\A[0-9]{1,6}\.[0-9]{1,6}\.[0-9]{1,6}\z")&&m.file==m.id+"-"+m.version+".zip"&&m.sha256!=null&&Regex.IsMatch(m.sha256,@"\A[a-f0-9]{64}\z")&&m.size>0&&m.size<=MaxPackage&&m.requires!=null&&m.requires.Length<=32&&m.requires.All(Valid)&&new[]{m.title,m.summary,m.author,m.category}.All(x=>!String.IsNullOrWhiteSpace(x)&&x.Length<=256&&x.All(c=>!Char.IsControl(c))),"Invalid catalog entry");
            Check(m.portedBy==null||(CreditText(m.portedBy,48)&&CreditText(m.author,48)
                &&(m.originalVersion==null||CreditText(m.originalVersion,32))&&(m.sourceUrl==null||CreditText(m.sourceUrl,220))),"Invalid port credits");
            SafePart(m.id);
        }
        return all;
    }
    static byte[] Fetch(string part,int cap,CancellationToken cancel) {
        // The standalone .NET Framework compiler targets older TLS defaults.
        // Use TLS 1.2 for GitHub without overriding certificate checks.
        ServicePointManager.SecurityProtocol=SecurityProtocolType.Tls12;
        Exception last=null;
        foreach(var origin in new[]{HubURL,HubURL,HubMirror}){
            cancel.ThrowIfCancellationRequested();
            if(last!=null && cancel.WaitHandle.WaitOne(300))cancel.ThrowIfCancellationRequested();
            var request=(HttpWebRequest)WebRequest.Create(origin+part);
            request.AllowAutoRedirect=false;
            request.Timeout=10000;request.ReadWriteTimeout=10000;
            request.UserAgent="RoadLoader/1.3.0";
            request.CachePolicy=new System.Net.Cache.RequestCachePolicy(System.Net.Cache.RequestCacheLevel.NoCacheNoStore);
            try{
                using(cancel.Register(request.Abort))
                using(var response=(HttpWebResponse)request.GetResponse()){
                    Check(response.StatusCode==HttpStatusCode.OK && response.ContentLength<=cap,"Invalid response");
                    using(var input=response.GetResponseStream())
                    using(var buffer=new MemoryStream()){
                        var chunk=new byte[32768];int n;
                        while((n=input.Read(chunk,0,chunk.Length))>0){
                            cancel.ThrowIfCancellationRequested();
                            Check(buffer.Length+n<=cap,"Download exceeds limit");
                            buffer.Write(chunk,0,n);
                        }
                        byte[] data=buffer.ToArray();
                        if(part=="catalog.json")DecodeCatalog(data);
                        else Check(data.Length==cap,"Incomplete download");
                        return data;
                    }
                }
            }catch(WebException ex){if(ex.Response!=null)ex.Response.Close();last=ex;}
             catch(InvalidDataException ex){last=ex;}
             catch(IOException ex){last=ex;}
             catch(ArgumentException ex){last=ex;}
             catch(InvalidOperationException ex){last=ex;}
        }
        throw new IOException(T("无法从 GitHub 下载，请检查网络后重试。","Download failed. Check the connection and retry.")+" "+(last==null?"":last.Message));
    }
    static string InstallListing(Listing mod,byte[] content){
        Check(mod.Compatible,T("插件接口不兼容，请升级加载器。","Incompatible API. Update the loader."));
        Check(content.Length==mod.size&&Hash(content)==mod.sha256,T("文件校验失败，已取消安装。","Checksum mismatch. Installation cancelled."));
        string tmp=Path.Combine(Home,"download-"+Guid.NewGuid().ToString("N")+".zip");
        try{
            using(var fs=new FileStream(tmp,FileMode.CreateNew,FileAccess.Write,FileShare.None))fs.Write(content,0,content.Length);
            return Import(tmp,mod);
        }finally{if(File.Exists(tmp))File.Delete(tmp);}
    }
    void ShowHub(){
        Window hub;
        using(var s=Resource("Hub.xaml"))hub=(Window)XamlReader.Load(s);
        hub.Owner=window;hub.Icon=window.Icon;
        hub.Resources.MergedDictionaries.Add(window.Resources);
        hub.Height=Math.Min(hub.Height,SystemParameters.WorkArea.Height-30);
        hub.Width=Math.Min(hub.Width,SystemParameters.WorkArea.Width-30);
        var list=(ItemsControl)hub.FindName("Results");
        var query=(TextBox)hub.FindName("Filter");
        var message=(TextBlock)hub.FindName("Message");
        var refresh=(Button)hub.FindName("Reload");
        var submit=(Button)hub.FindName("Submit");
        var web=(Button)hub.FindName("Website");
        var close=(Button)hub.FindName("Back");
        var cancel=new CancellationTokenSource();
        Listing[] catalog=new Listing[0];
        bool busy=false,loaded=false;
        ((TextBlock)hub.FindName("HubTitle")).Text=T("在线 MOD 仓库","Online mods");
        ((TextBlock)hub.FindName("SearchLabel")).Text=T("搜索","Search");
        query.ToolTip=T("搜索名称、ID、分类、作者或移植者","Name, ID, category, author or porter");
        refresh.Content=T("刷新","Refresh");submit.Content=T("上传 MOD","Submit mod");web.Content=T("网页版","Website");close.Content=T("返回","Back");
        close.Click+=(s,e)=>hub.Close();
        submit.Click+=(s,e)=>Run(()=>Open(HubURL+"#upload"));
        web.Click+=(s,e)=>Run(()=>Open(HubURL));
        hub.Closed+=(s,e)=>cancel.Cancel();
        hub.PreviewKeyDown+=(s,e)=>{if(e.Key==Key.Escape)hub.Close();};
        Action redraw=()=>{
            var results=catalog.Where(m=>(m.title+" "+m.id+" "+m.category+" "+m.author+" "+m.portedBy+" "+m.summary).IndexOf(query.Text.Trim(),StringComparison.OrdinalIgnoreCase)>=0).ToList();
            list.ItemsSource=results;
            if(!busy&&loaded)message.Text=results.Count==0?T("没有匹配的 MOD","No matching mods"):
                T("共 "+results.Count+" 项。下载后默认停用，请确认来源后再勾选。",results.Count+" results. New mods are disabled until you trust and enable them.");
        };
        Action<bool> loading=value=>{busy=value;list.IsEnabled=refresh.IsEnabled=query.IsEnabled=!value;};
        Action reload=async ()=>{
            if(busy)return;
            loading(true);message.Text=T("正在读取 GitHub 仓库…","Loading GitHub catalog…");
            try{
                var data=await Task.Run(()=>DecodeCatalog(Fetch("catalog.json",1024*1024,cancel.Token)));
                if(cancel.IsCancellationRequested)return;
                catalog=data;loaded=true;loading(false);redraw();
            }catch(Exception ex){if(!cancel.IsCancellationRequested)message.Text=ex.Message;}
            finally{loading(false);}
        };
        query.TextChanged+=(s,e)=>redraw();
        refresh.Click+=(s,e)=>reload();
        hub.ContentRendered+=(s,e)=>{if(!loaded&&!busy)reload();};
        list.AddHandler(Button.ClickEvent,new RoutedEventHandler(async (s,e)=>{
            var b=e.OriginalSource as Button;
            var m=b==null?null:b.DataContext as Listing;
            if(busy||m==null)return;
            if((string)b.Tag=="detail"){Run(()=>Open(HubURL+"#mod/"+m.id));return;}
            if(!m.Available)return;
            loading(true);message.Text=T("正在下载并校验 ","Downloading and verifying ")+m.id+"…";
            try{
                var bytes=await Task.Run(()=>Fetch("files/"+m.file,m.size,cancel.Token));
                if(cancel.IsCancellationRequested)return;
                var id=InstallListing(m,bytes);
                Refresh();loading(false);redraw();
                message.Text=id+T(" 已安装。返回主界面，确认来源后勾选启用。"," installed. Return to enable it if trusted.");
            }catch(Exception ex){if(!cancel.IsCancellationRequested)message.Text=ex.Message;}
            finally{loading(false);}
        }));
        hub.ShowDialog();
    }
}
