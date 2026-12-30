using System;
using System.Linq;
using System.Text;
using System.IO;
using System.Net;
using System.Net.NetworkInformation;
using System.Net.Sockets;
using System.Runtime.InteropServices;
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
    const int LegacyMax=8*1024*1024;
    const int MaxPackage=100*1024*1024;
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
        public int? issue {get;set;}
        public string releaseTag {get;set;}
        public bool Compatible {get{return apiVersion==null||apiVersion==1;}}
        public string Heading {get{return title+"    v"+version;}}
        public string Byline {get{return (portedBy==null?author+"   /   ":"")+id+"   /   "+category+(portedBy==null?"":"\n"+Credits(author,portedBy));}}
        public string Description {get{return summary;}}
        public string Dependency {get{return (apiVersion.HasValue?"API "+apiVersion+"   /   ":"")+(requires.Length==0?T("无依赖","No dependencies"):T("依赖 ","Requires ")+String.Join(", ",requires));}}
        public string FileSize {get{return size<1024?size+" B":size<1048576?(size/1024.0).ToString("0.#")+" KiB":(size/1048576.0).ToString("0.##")+" MiB";}}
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
            Check(m!=null&&Valid(m.id)&&seen.Add(m.id)&&m.version!=null&&Regex.IsMatch(m.version,@"\A[0-9]{1,6}\.[0-9]{1,6}\.[0-9]{1,6}\z")&&m.file==m.id+"-"+m.version+".zip"&&m.sha256!=null&&Regex.IsMatch(m.sha256,@"\A[a-f0-9]{64}\z")&&ValidStorage(m)&&m.requires!=null&&m.requires.Length<=32&&m.requires.All(Valid)&&new[]{m.title,m.summary,m.author,m.category}.All(x=>!String.IsNullOrWhiteSpace(x)&&x.Length<=256&&x.All(c=>!Char.IsControl(c))),"Invalid catalog entry");
            Check(m.portedBy==null||(CreditText(m.portedBy,48)&&CreditText(m.author,48)
                &&(m.originalVersion==null||CreditText(m.originalVersion,32))&&(m.sourceUrl==null||CreditText(m.sourceUrl,220))),"Invalid port credits");
            SafePart(m.id);
        }
        return all;
    }
    static bool ValidStorage(Listing m) {
        if(m.size<1||m.size>MaxPackage)return false;
        if(m.size<=LegacyMax)return m.releaseTag==null;
        return m.issue.HasValue && m.issue.Value>0 &&
            m.releaseTag=="mods-"+((m.issue.Value-1)/100+1).ToString(System.Globalization.CultureInfo.InvariantCulture);
    }
    static string PackageUri(Listing m) {
        Check(ValidStorage(m)&&Valid(m.id)&&m.file==m.id+"-"+m.version+".zip"&&
              m.version!=null&&Regex.IsMatch(m.version,@"\A[0-9]{1,6}\.[0-9]{1,6}\.[0-9]{1,6}\z"),"Invalid download path");
        return m.releaseTag==null?HubURL+"files/"+m.file:
            "https://github.com/dengjunhe/RoadLoaderHub/releases/download/"+m.releaseTag+"/"+m.file;
    }
    static bool AssetRedirect(Uri url) {
        return url!=null&&url.IsAbsoluteUri&&url.Scheme=="https"&&url.Port==443&&
            url.UserInfo.Length==0&&(url.Host=="release-assets.githubusercontent.com"||
            url.Host=="objects.githubusercontent.com"||url.Host=="github-releases.githubusercontent.com");
    }
    // If a broken local GitHub mirror returns a loopback address, try the configured
    // DNS servers on the second attempt only. Never change system DNS or certificate policy.
    [StructLayout(LayoutKind.Sequential)]
    struct OneDnsServer {public uint Count,Address;}
    [StructLayout(LayoutKind.Sequential)]
    struct DnsRecord {public IntPtr Next,Name;public ushort Kind,Length;public uint Flags,Ttl,Reserved,Address;}
    [DllImport("dnsapi.dll",CharSet=CharSet.Unicode,ExactSpelling=true)]
    static extern int DnsQuery_W(string name,ushort kind,uint options,ref OneDnsServer server,out IntPtr results,IntPtr reserved);
    [DllImport("dnsapi.dll",ExactSpelling=true)]
    static extern void DnsFree(IntPtr records,int freeType);
    static IPAddress ReleaseAddress(Uri url,CancellationToken cancel){
        if(url.Host!="github.com"&&!AssetRedirect(url))return null;
        try {
            var hosts=Dns.GetHostAddresses(url.Host);
            if(hosts.Length==0||hosts.Any(ip=>!IPAddress.IsLoopback(ip)))return null;
            var servers=NetworkInterface.GetAllNetworkInterfaces().Where(n=>n.OperationalStatus==OperationalStatus.Up)
                .SelectMany(n=>n.GetIPProperties().DnsAddresses.Cast<IPAddress>())
                .Where(ip=>ip.AddressFamily==AddressFamily.InterNetwork).Distinct().Take(8);
            foreach(var server in servers){
                cancel.ThrowIfCancellationRequested();
                var one=new OneDnsServer{Count=1,Address=BitConverter.ToUInt32(server.GetAddressBytes(),0)};
                IntPtr records=IntPtr.Zero;
                try{
                    if(DnsQuery_W(url.Host,1,0x148,ref one,out records,IntPtr.Zero)!=0)continue;
                    for(IntPtr p=records;p!=IntPtr.Zero;){
                        var rr=(DnsRecord)Marshal.PtrToStructure(p,typeof(DnsRecord));
                        p=rr.Next;
                        if(rr.Kind!=1||rr.Length!=4||(rr.Flags&3)!=1)continue;
                        var b=BitConverter.GetBytes(rr.Address);
                        if(b[0]==0||b[0]==10||b[0]==127||b[0]>=224||(b[0]==192&&b[1]==168)||
                           (b[0]==172&&b[1]>=16&&b[1]<=31)||(b[0]==169&&b[1]==254)||
                           (b[0]==100&&b[1]>=64&&b[1]<=127)||(b[0]==198&&(b[1]==18||b[1]==19)))continue;
                        return new IPAddress(b);
                    }
                }finally{if(records!=IntPtr.Zero)DnsFree(records,1);}
            }
        }catch(SocketException){}catch(NetworkInformationException){}catch(DllNotFoundException){}catch(EntryPointNotFoundException){}
        return null;
    }
    static HttpWebRequest OpenRequest(Uri url,bool retry,CancellationToken cancel){
        var address=retry?ReleaseAddress(url,cancel):null;
        if(address==null)return (HttpWebRequest)WebRequest.Create(url);
        var endpoint=new UriBuilder(url){Host=address.ToString()};
        var request=(HttpWebRequest)WebRequest.Create(endpoint.Uri);
        request.Host=url.Host;
        request.KeepAlive=false;
        return request;
    }
    static byte[] Receive(Stream input,int cap,bool exact,CancellationToken cancel,Action<int> report) {
        // One bounded allocation for the ZIP, even when the server uses chunked transfer.
        var data=new byte[cap];
        int offset=0,seen=-1;
        while(offset<cap){
            cancel.ThrowIfCancellationRequested();
            int n=input.Read(data,offset,Math.Min(65536,cap-offset));
            if(n==0)break;
            offset+=n;
            int percent=(int)((long)offset*100/cap);
            if(report!=null&&seen!=percent){seen=percent;report(percent);}
        }
        cancel.ThrowIfCancellationRequested();
        Check(offset!=cap||input.ReadByte()<0,"Download exceeds limit");
        Check(!exact||offset==cap,"Incomplete download");
        if(offset<cap)Array.Resize(ref data,offset);
        return data;
    }
    static byte[] Fetch(string part,int cap,CancellationToken cancel) {
        return RequestBytes(part,cap,cancel,false,null);
    }
    static byte[] FetchPackage(Listing m,CancellationToken cancel,Action<int> report) {
        var uri=PackageUri(m);
        return RequestBytes(m.releaseTag==null?"files/"+m.file:uri,m.size,cancel,m.releaseTag!=null,report);
    }
    static byte[] RequestBytes(string part,int cap,CancellationToken cancel,bool release,Action<int> report) {
        bool catalog=part=="catalog-v2.json"||part=="catalog.json";
        Check(cap>0&&cap<=(catalog?1024*1024:MaxPackage),"Invalid download limit");
        ServicePointManager.SecurityProtocol=SecurityProtocolType.Tls12;
        Exception last=null;
        foreach(var origin in release?new[]{"",""}:new[]{HubURL,HubURL,HubMirror}){
            cancel.ThrowIfCancellationRequested();
            if(last!=null && cancel.WaitHandle.WaitOne(300))cancel.ThrowIfCancellationRequested();
            var url=new Uri(origin+part);
            try{
                for(int redirects=0;redirects<4;redirects++){
                    cancel.ThrowIfCancellationRequested();
                    var request=OpenRequest(url,release&&last!=null,cancel);
                    request.AllowAutoRedirect=false;
                    request.Timeout=catalog?10000:30000;request.ReadWriteTimeout=catalog?10000:45000;
                    request.UserAgent="RoadLoader/1.3.1";
                    request.CachePolicy=new System.Net.Cache.RequestCachePolicy(System.Net.Cache.RequestCacheLevel.NoCacheNoStore);
                    using(cancel.Register(request.Abort))
                    using(var response=(HttpWebResponse)request.GetResponse()){
                        var status=(int)response.StatusCode;
                        if(release&&(status==301||status==302||status==303||status==307||status==308)){
                            Uri next;
                            Check(Uri.TryCreate(url,response.Headers["Location"],out next)&&AssetRedirect(next),"Unexpected redirect");
                            url=next;
                            continue;
                        }
                        Check(status==200 && response.ContentLength<=cap,"Invalid response");
                        if(!catalog&&response.ContentLength>=0)Check(response.ContentLength==cap,"Unexpected file size");
                        using(var input=response.GetResponseStream()){
                            var data=Receive(input,cap,!catalog,cancel,report);
                            if(catalog)DecodeCatalog(data);
                            return data;
                        }
                    }
                }
                throw new InvalidDataException("Too many redirects");
            }catch(WebException ex){if(ex.Response!=null)ex.Response.Close();last=ex;}
             catch(InvalidDataException ex){last=ex;}
             catch(IOException ex){last=ex;}
             catch(ArgumentException ex){last=ex;}
             catch(InvalidOperationException ex){last=ex;}
        }
        cancel.ThrowIfCancellationRequested();
        throw new IOException(T("无法从 GitHub 下载。请检查网络，也可以从网页版下载后导入。","GitHub download failed. Check the connection or import the ZIP from the website.")+" "+(last==null?"":last.Message));
    }
    static string InstallListing(Listing mod,byte[] content){
        return InstallDownloaded(mod,content,CancellationToken.None);
    }
    static string InstallDownloaded(Listing mod,byte[] content,CancellationToken cancel){
        cancel.ThrowIfCancellationRequested();
        Check(ValidStorage(mod),"Invalid package size or release");
        Check(mod.Compatible,T("插件接口不兼容，请升级加载器。","Incompatible API. Update the loader."));
        Check(content.Length==mod.size&&Hash(content)==mod.sha256,T("文件校验失败，已取消安装。","Checksum mismatch. Installation cancelled."));
        string tmp=Path.Combine(Home,"download-"+Guid.NewGuid().ToString("N")+".zip");
        try{
            using(var fs=new FileStream(tmp,FileMode.CreateNew,FileAccess.Write,FileShare.None))fs.Write(content,0,content.Length);
            return ImportChecked(tmp,mod,cancel);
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
                var data=await Task.Run(()=>DecodeCatalog(Fetch("catalog-v2.json",1024*1024,cancel.Token)));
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
                IProgress<int> progress=new Progress<int>(p=>{
                    if(busy&&!cancel.IsCancellationRequested)
                        message.Text=m.id+"   ·   "+m.FileSize+"   ·   "+(p<100?T("下载中 ","Downloading ")+p+"%":T("正在校验并安装…","Verifying and installing…"));
                });
                var id=await Task.Run(()=>{
                    var bytes=FetchPackage(m,cancel.Token,progress.Report);
                    cancel.Token.ThrowIfCancellationRequested();
                    return InstallDownloaded(m,bytes,cancel.Token);
                });
                if(cancel.IsCancellationRequested)return;
                Refresh();loading(false);redraw();
                message.Text=id+T(" 已安装。返回主界面，确认来源后勾选启用。"," installed. Return to enable it if trusted.");
            }catch(Exception ex){if(!cancel.IsCancellationRequested)message.Text=ex.Message;}
            finally{loading(false);}
        }));
        hub.ShowDialog();
    }
}
