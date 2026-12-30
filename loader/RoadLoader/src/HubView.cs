using System;
using System.Linq;
using System.IO;
using System.Collections.Generic;
using System.ComponentModel;
using System.Threading;
using System.Threading.Tasks;
using System.Text.RegularExpressions;
using System.Windows;
using System.Windows.Controls;
using System.Windows.Input;
using System.Windows.Markup;
using System.Windows.Media;
using System.Windows.Media.Imaging;
using System.Windows.Threading;

partial class Manager {
    const string ProjectUrl="https://github.com/dengjunhe/RoadLoaderHub/";
    const int PageSize=12;
    const string Dark="#152530", Soft="#BBD0DC";
    Grid hub;
    bool onHub,online,hasIndex,reloading,installing,closeAfterInstall,closedHub,settingFilters;
    DateTime lastSync;
    string hubError="",lastInstalled;
    int viewMode,pageIndex,matchCount;
    Card[] catalog=new Card[0];
    Card detail;
    readonly Stack<string> history=new Stack<string>();
    readonly HashSet<string> favorites=new HashSet<string>();
    readonly SemaphoreSlim imageSlots=new SemaphoreSlim(3);
    CancellationTokenSource syncing,download,pictures;
    static Visibility Visible(bool yes){return yes?Visibility.Visible:Visibility.Collapsed;}
    U H<U>(string name) where U:class {return (U)hub.FindName(name);}
    Button HB(string name){return H<Button>(name);}
    TextBlock HL(string name){return H<TextBlock>(name);}
    TextBox HT(string name){return H<TextBox>(name);}
    ComboBox HC(string name){return H<ComboBox>(name);}
    void EnableView(string name,bool show){H<FrameworkElement>(name).Visibility=Visible(show);}
    void Connect(string name,string content,Action handler){
        var b=HB(name);
        if(content!=null)b.Content=content;
        b.Click+=(s,e)=>Run(handler);
    }
    static bool IsSource(string value){
        return value!=null&&Regex.IsMatch(value,@"\Ahttps://tldworkshop\.com/mods/[a-zA-Z0-9_-]+(?:\?target=unity-stable)?\z");
    }

    public sealed class Card:INotifyPropertyChanged {
        public Listing Mod {get;private set;}
        public Row Local;
        public bool Saved,Busy,Live;
        public event PropertyChangedEventHandler PropertyChanged;
        public void Changed(string name=""){
            var notify=PropertyChanged;
            if(notify!=null)notify(this,new PropertyChangedEventArgs(name));
        }
        public Card(Listing m){Mod=m;}
        BitmapSource photo;
        public BitmapSource Photo {get{return photo;}set{photo=value;Changed("Photo");Changed("NoImage");}}
        public bool Present {get{return Local!=null;}}
        public bool Same {get{return Present&&Local.Mod!=null&&Local.Mod.version==Mod.version;}}
        public Visibility NoImage {get{return Visible(photo==null);}}
        public string Caption {get{return Mod.caption??Mod.category;}}
        public Visibility KeyVisible {get{return Visible(Mod.hotkey!=null);}}
        public string CaptionLine {get{return Caption+(Mod.hotkey==null?"":"    /    "+Mod.hotkey);}}
        public string ShortSummary {get{
            if(Mod.summary.Length<=38)return Mod.summary;
            var parts=Regex.Split(Mod.summary,@"(?<=[。！？])");
            string result=parts[0];
            for(int i=1;i<parts.Length&&result.Length+parts[i].Length<=38;i++)result+=parts[i];
            if(result.Length>=21&&result.Length<=38)return result;
            int cut=Char.IsHighSurrogate(Mod.summary[35])?35:36;
            int pause=Mod.summary.LastIndexOfAny(new[]{'，','。','、','！','；'},cut-1);
            if(pause>=22)cut=pause;
            return Mod.summary.Substring(0,cut).TrimEnd(' ', '，', '、')+"…";
        }}
        public string Credit {get{return Mod.portedBy==null?T("作者  ","By  ")+Mod.author:
            T("原作者  ","By  ")+Mod.author+T("    ·    移植者  ","    ·    Port  ")+Mod.portedBy;}}
        public string FullCredit {get{return Mod.portedBy==null?Credit:
            T("原作者  ","Original  ")+Mod.author+(Mod.originalVersion==null?"":"   v"+Mod.originalVersion)+"\n"+T("移植者  ","Ported by  ")+Mod.portedBy;}}
        public string PathLabel {get{return Mod.category+"    /    "+Mod.title;}}
        public string DetailId {get{return "MOD ID   "+Mod.id;}}
        public string HashLine {get{return "SHA-256   "+Mod.sha256.Substring(0,12)+"…"+Mod.sha256.Substring(58);}}
        public string FileInfo {get{return "v"+Mod.version+"    ·    "+Mod.FileSize;}}
        public string DetailMeta {get{return FileInfo+(Mod.date==null?"":"    ·    "+Mod.date);}}
        public string Star {get{return Saved?"\uE735":"\uE734";}}
        public string StarInk {get{return Saved?Gold:"#ACC3D0";}}
        public string StarTip {get{return (Saved?T("取消收藏 ","Remove favorite "):T("收藏 ","Favorite "))+Mod.title;}}
        public string StarText {get{return Saved?T("★  已收藏","★  Saved"):T("☆  收藏","☆  Save");}}
        public string OpenTip {get{return T("查看详情  ","View details  ")+Mod.title;}}
        public bool CanAct {get{return !Busy&&(Present||Mod.Compatible&&Live);}}
        public string ActionFill {get{return Present?(Same?"#21403F":"#3A3940"):Gold;}}
        public string ActionInk {get{return Present?(Same?Green:Gold):"#241D18";}}
        public string Action {get{
            if(Present)return !Same?T("查看本地","Local copy"):Local.Active&&Local.Error==null?T("已勾选","Selected"):T("已安装","Installed");
            if(!Mod.Compatible)return T("需升级","Update app");
            return Live?T("下载安装","Install"):T("等待联网","Offline");
        }}
        public string DetailAction {get{return Same?Local.Active?T("停用 MOD","Disable mod"):T("勾选启用","Enable mod"):Action;}}
        public string ActionTip {get{return Present?T("管理本地 MOD，已存在的目录不会覆盖。","Manage your local copy. Existing folders will not be overwritten."):
            Live?Mod.ToolTip:T("刷新在线目录后即可安装。","Refresh the catalog to install.");}}
        public bool Matches(string query){
            return String.Join(" ",Mod.title,Mod.id,Mod.category,Mod.author,Mod.portedBy,Mod.summary,Mod.login,Mod.hotkey,Mod.caption)
                .IndexOf(query,StringComparison.OrdinalIgnoreCase)>=0;
        }
    }

    bool InSubmit {get{return onHub&&hub!=null&&H<Grid>("SubmitPanel").Visibility==Visibility.Visible;}}
    bool Zoomed {get{return hub!=null&&H<Grid>("Lightbox").Visibility==Visibility.Visible;}}
    void SizeBanner(){
        var h=window.ActualHeight>0?window.ActualHeight:window.Height;
        var height=onHub?(h<694?0:Math.Min(143,Math.Max(108,h*.15))):Math.Min(230,Math.Max(108,h*.216));
        if(Zoomed&&onHub)height=0;
        Find<Grid>("Hero").Height=height;
        var tight=height<119;
        Btn("Author").Height=tight?22:26;
    }
    void SelectPage(bool show){
        if(show&&hub==null)InitHub();
        onHub=show;
        Find<Grid>("LocalView").Visibility=Visible(!show);
        Find<Grid>("HubHost").Visibility=Visible(show);
        Find<StackPanel>("LocalActions").Visibility=Visible(!show);
        Find<StackPanel>("HubActions").Visibility=Visible(show);
        Find<Border>("HomeBar").Visibility=Visible(!show);
        Find<Border>("HubBar").Visibility=Visible(show);
        Btn("HomeTab").Foreground=ColorOf(show?Soft:Gold);
        Btn("Hub").Foreground=ColorOf(show?Gold:Soft);
        SizeBanner();
        if(!show){
            if(installing)Label("Hint").Text=T("正在安装 MOD，可返回「在线仓库」查看进度。","Installing. Return to Mod Hub to see progress.");
            return;
        }
        Refresh();
        if(!reloading&&!installing&&!InSubmit&&!Zoomed&&
            (!hasIndex||!online||(DateTime.UtcNow-lastSync).TotalMinutes>5))ReloadCatalog();
    }
    void ShowHub(){SelectPage(true);}
    void VisitLocal(string id){
        if(id==null)return;
        ShowPhoto(false);
        Search.Text=id;
        SelectFilter(0);
        SelectPage(false);
        Refresh();
        if(lastInstalled==id)lastInstalled=null;
        RefreshNotice();
    }
    void InitHub(){
        using(var stream=Resource("Hub.xaml"))hub=(Grid)XamlReader.Load(stream);
        Find<Grid>("HubHost").Children.Add(hub);
        var saved=TryRead(FavoritesPath,512*1024);
        if(saved!=null){
            try{foreach(var id in Utf.GetString(saved).Split('\n').Select(x=>x.Trim()).Where(Valid))favorites.Add(id);}
            catch(ArgumentException){}
        }
        Wire("Reload",null,()=>ReloadCatalog());
        Btn("Reload").ToolTip=T("重新获取在线目录   F5","Reload catalog   F5");
        Wire("Website",T("网页版 ↗","Website ↗"),()=>Open(HubURL));
        Wire("Submit",T("＋  投稿 MOD","＋  Submit"),()=>SubmissionView(true));
        var q=HT("Query");
        HL("FindHint").Text=T("搜索名称、作者、ID 或快捷键","Search mods, names or IDs");
        q.ToolTip=T("搜索名称、ID、作者、移植者或简介   Ctrl+F","Title, ID, author, port or summary   Ctrl+F");
        HC("Order").ItemsSource=Chinese?new[]{"最新发布","名称排序","体积最小"}:new[]{"Newest","By name","Smallest"};
        HC("Order").SelectedIndex=0;
        HC("Category").ItemsSource=new[]{T("全部分类","All types")};
        HC("Category").SelectedIndex=0;
        HC("Category").ToolTip=T("分类","Category"); HC("Order").ToolTip=T("排序","Sort");
        HC("Category").SelectionChanged+=(s,e)=>FilterChange();
        HC("Order").SelectionChanged+=(s,e)=>FilterChange();
        q.TextChanged+=(s,e)=>FilterChange();
        Connect("Erase",null,()=>{q.Clear();q.Focus();});
        HB("Erase").ToolTip=T("清除搜索","Clear search");
        Connect("Every",T("全部","All"),()=>ChangeMode(0));
        Connect("NewOnly",T("未安装","Get mods"),()=>ChangeMode(1));
        Connect("LocalOnly",T("已安装","Installed"),()=>ChangeMode(2));
        Connect("Starred",T("收藏","Saved"),()=>ChangeMode(3));
        Connect("Prev",T("上一页","Prev"),()=>{pageIndex--;RenderCards(true);});
        Connect("Next",T("下一页","Next"),()=>{pageIndex++;RenderCards(true);});
        Connect("ManageNew",T("去勾选","Manage"),()=>VisitLocal(lastInstalled));
        Connect("Reset",null,()=>{if(!hasIndex)ReloadCatalog();else ResetFilters();});
        Connect("Back",T("←  返回仓库","←  Back"),BackToResults);
        Connect("DetailStar",null,()=>Star(detail));
        Connect("GoLocal",T("本地管理","Manage"),()=>VisitLocal(detail.Mod.id));
        Connect("Share",T("复制链接","Copy link"),()=>CopyText(HubURL+"#mod/"+detail.Mod.id));
        Connect("CopyHash",T("复制","Copy"),()=>CopyText(detail.Mod.sha256));
        Connect("OpenWeb",T("网页版 ↗","Web ↗"),()=>Open(HubURL+"#mod/"+detail.Mod.id));
        Connect("Project",null,()=>Open(ProjectUrl+(detail.Mod.issue.HasValue?"issues/"+detail.Mod.issue.Value:"tree/main/examples/"+detail.Mod.id)));
        Connect("Original",T("原作 ↗","Original ↗"),()=>{if(IsSource(detail.Mod.sourceUrl))Open(detail.Mod.sourceUrl);});
        Connect("DetailAction",null,()=>UseCard(detail,true));
        Connect("Stop",T("取消","Cancel"),StopHubWork);
        Connect("Enlarge",null,()=>ShowPhoto(true));
        HB("Enlarge").ToolTip=T("放大实机截图","Enlarge game screenshot");
        Connect("OpenPhoto",T("放大实机截图","Enlarge screenshot"),()=>ShowPhoto(true));
        Connect("ClosePhoto",null,()=>ShowPhoto(false));
        Connect("CloseLarge",T("关闭大图  Esc","Close  Esc"),()=>ShowPhoto(false));
        var cards=H<ItemsControl>("Cards");
        H<ScrollViewer>("CardScroll").SizeChanged+=(s,e)=>{
            int columns=e.NewSize.Width>=1280?4:e.NewSize.Width>=916?3:2;
            bool compact=e.NewSize.Height<Math.Min(409,155+e.NewSize.Width*9/(columns*16));
            cards.Tag=compact?1:columns;
            cards.ItemTemplate=(DataTemplate)hub.Resources[compact?"compact":"card"];
        };
        cards.AddHandler(Button.ClickEvent,new RoutedEventHandler((s,e)=>{
            var b=e.OriginalSource as Button;
            var c=b==null?null:b.DataContext as Card;
            if(c==null)return;
            Run(()=>{
                if((string)b.Tag=="star")Star(c);
                else if((string)b.Tag=="details")ShowDetail(c,false);
                else UseCard(c,false);
            });
        }));
        InitSubmission();
        RenderCards(true);
    }

    bool HubKey(Key key){
        if(key==Key.Escape){
            if(Zoomed)ShowPhoto(false);
            else if(InSubmit)SubmissionView(false);
            else if(detail!=null)BackToResults();
            else if(HT("Query").Text!=""||viewMode!=0||HC("Category").SelectedIndex>0)ResetFilters();
            else SelectPage(false);
        }else if(key==Key.F5&&!InSubmit&&!Zoomed)ReloadCatalog();
        else if(key==Key.F&&Keyboard.Modifiers==ModifierKeys.Control&&!InSubmit){
            ShowPhoto(false);
            ShowDetail(null,false);
            HT("Query").Focus();
            HT("Query").SelectAll();
        }else return false;
        return true;
    }
    void FilterChange(){
        if(settingFilters)return;
        pageIndex=0;
        lastInstalled=null;
        RenderCards(true);
    }
    void ChangeMode(int mode){viewMode=mode;FilterChange();}
    void ResetFilters(){
        settingFilters=true;
        HC("Category").SelectedIndex=0;
        HT("Query").Clear();
        settingFilters=false;
        ChangeMode(0);
    }
    void UpdateLocalStates(){
        if(hub==null)return;
        var local=rows.Where(r=>r.Mod!=null||Directory.Exists(r.Path)&&r.Path!=Mods).ToDictionary(r=>r.Id);
        foreach(var c in catalog){
            Row item;
            local.TryGetValue(c.Mod.id,out item);
            c.Local=item;
            c.Busy=installing||reloading||preparing;
            c.Live=online;
            c.Changed();
        }
        RenderCards(false);
        if(detail!=null)UpdateDetails();
    }
    void RenderCards(bool top){
        var query=HT("Query").Text.Trim();
        var group=HC("Category").SelectedIndex>0?(string)HC("Category").SelectedItem:null;
        var buttons=new[]{"Every","NewOnly","LocalOnly","Starred"};
        for(int i=0;i<buttons.Length;i++){
            var b=HB(buttons[i]);
            b.Foreground=ColorOf(viewMode==i?Gold:Soft);
            b.Background=ColorOf(viewMode==i?"#41342B":"#0E1923");
        }
        EnableView("Erase",HT("Query").Text.Length>0);
        EnableView("FindHint",HT("Query").Text.Length==0);
        var list=catalog.Where(m=>(group==null||m.Mod.category==group)&&m.Matches(query)&&
             (viewMode==0||viewMode==1&&!m.Present||viewMode==2&&m.Present||viewMode==3&&m.Saved));
        if(HC("Order").SelectedIndex==1)list=list.OrderBy(c=>c.Mod.title,StringComparer.CurrentCultureIgnoreCase);
        else if(HC("Order").SelectedIndex==2)list=list.OrderBy(c=>c.Mod.size);
        else list=list.OrderByDescending(c=>c.Mod.date,StringComparer.Ordinal).ThenByDescending(c=>c.Mod.issue??0);
        var ordered=list.ToArray();
        matchCount=ordered.Length;
        int pages=Math.Max(1,(matchCount+PageSize-1)/PageSize);
        pageIndex=Math.Max(0,Math.Min(pages-1,pageIndex));
        var page=ordered.Skip(pageIndex*PageSize).Take(PageSize).ToArray();
        var cards=H<ItemsControl>("Cards");
        var previous=cards.ItemsSource as Card[];
        bool changed=previous==null||!page.SequenceEqual(previous);
        if(changed){
            cards.ItemsSource=page;
            if(detail==null)LoadPageShots(page);
        }
        if(top)H<ScrollViewer>("CardScroll").ScrollToTop();
        EnableView("EmptyView",page.Length==0);
        EnableView("CardScroll",page.Length!=0);
        if(page.Length==0){
            bool first=!hasIndex;
            HL("EmptyText").Text=first?reloading?T("正在读取在线仓库…","Loading the catalog…"):T("暂时无法读取仓库","Can't reach the catalog"):
                catalog.Length==0?T("仓库暂无作品","No published mods"):viewMode==3&&!catalog.Any(c=>c.Saved)?T("还没有收藏","No favorites yet"):
                T("没有符合条件的 MOD","No matching mods");
            HL("EmptyHelp").Text=first?reloading?"":T("请检查网络。也可以回到「我的 MOD」导入 ZIP。","Check your connection or import a ZIP from My mods."):
                viewMode==3&&!catalog.Any(c=>c.Saved)?T("点击作品旁的星标，收藏会保存在本机。","Use the star on a card to save it locally."):
                T("试试其他关键词，或清除筛选。","Try another search or clear the filters.");
            HB("Reset").Content=first?T("重试","Retry"):T("清除筛选","Clear filters");
            EnableView("Reset",!reloading);
        }
        Label("HubCount").Text=hasIndex?catalog.Length.ToString():"";
        EnableView("Pagination",pages>1&&detail==null&&!InSubmit);
        HB("Prev").IsEnabled=pageIndex>0;
        HB("Next").IsEnabled=pageIndex+1<pages;
        HL("Pages").Text=(pageIndex+1)+" / "+pages;
        RefreshNotice();
    }
    void Notice(string text,bool warning=false){
        if(closedHub)return;
        var msg=HL("Message");
        msg.Text=text;
        msg.ToolTip=text;
        msg.Foreground=ColorOf(warning?Gold:"#ABC5D2");
    }
    void RefreshNotice(){
        EnableView("ManageNew",lastInstalled!=null&&detail==null&&!InSubmit&&!installing&&!reloading);
        if(installing||preparing)return;
        if(InSubmit){Notice(T("此处只生成草稿，最后由你在 GitHub 提交。","This creates a draft. Confirm your submission on GitHub."));return;}
        if(reloading){Notice(T("正在同步 GitHub 仓库…","Refreshing catalog…"));return;}
        if(!online){
            Notice(hasIndex?T("正在浏览本地缓存，刷新成功后可下载安装。","Browsing cached mods. Refresh before installing.")+
              (hubError.Length>0?"  "+hubError:""):hubError,true);
            return;
        }
        if(lastInstalled!=null&&detail==null){Notice(lastInstalled+T(" 已安装，默认关闭。确认来源后再勾选。"," installed, disabled by default. Enable only if trusted."));return;}
        if(detail!=null){
            Notice(detail.Photo!=null?T("实机截图可点击放大   ·   Esc 返回","Click a screenshot to enlarge   /   Esc to return"):T("Esc 返回仓库","Esc to return"));
            return;
        }
        Notice(T("共 "+matchCount+" 项    ·    新安装的 MOD 默认关闭，确认来源后再启用。",
                matchCount+" results    /    New mods start disabled. Only enable mods you trust."));
    }
    void Star(Card card){
        if(card==null)return;
        if(!favorites.Remove(card.Mod.id))favorites.Add(card.Mod.id);
        card.Saved=favorites.Contains(card.Mod.id);
        card.Changed();
        bool stored=WriteHubFile(FavoritesPath,Utf.GetBytes(String.Join("\n",favorites.OrderBy(x=>x))));
        RenderCards(false);
        if(!stored&&!installing)Notice(T("无法写入收藏文件，仅本次有效。","Can't save favorites. Changes apply to this session only."),true);
    }
    void CopyText(string text){
        Clipboard.SetText(text);
        if(!installing&&!reloading)Notice(T("已复制到剪贴板。","Copied to clipboard."));
    }
    void AcceptCatalog(Listing[] all,bool live){
        var category=HC("Category");
        string selected=category.SelectedIndex>0?category.SelectedItem as string:null;
        var shown=detail==null?null:detail.Mod.id;
        var old=catalog.Where(x=>x.Photo!=null).ToDictionary(x=>x.Mod.id);
        catalog=all.Select(x=>{
            var c=new Card(x){Saved=favorites.Contains(x.id)};
            Card was;
            if(old.TryGetValue(x.id,out was)&&x.screenshot==was.Mod.screenshot)c.Photo=was.Photo;
            return c;
        }).ToArray();
        hasIndex=true;
        online=live;
        if(live){lastSync=DateTime.UtcNow;hubError="";}
        settingFilters=true;
        var types=new[]{T("全部分类","All types")}.Concat(all.Select(m=>m.category).Distinct()).ToList();
        category.ItemsSource=types;
        category.SelectedIndex=Math.Max(0,types.IndexOf(selected));
        settingFilters=false;
        detail=catalog.FirstOrDefault(c=>c.Mod.id==shown);
        if(shown!=null){
            ShowPhoto(false);
            EnableView("Details",detail!=null);
            EnableView("BrowsePanel",detail==null);
            if(detail==null)history.Clear();
        }
        UpdateLocalStates();
        if(detail!=null)LoadPageShots(new[]{detail});
    }
    async void ReloadCatalog(){
        if(reloading||installing||InSubmit||closedHub||Zoomed)return;
        reloading=true;
        lastInstalled=null;
        var request=syncing=new CancellationTokenSource();
        var token=request.Token;
        SetBusy();
        try{
            Refresh();
            if(!hasIndex){
                var saved=TryRead(IndexPath,1024*1024);
                if(saved!=null){
                    try{AcceptCatalog(DecodeCatalog(saved),false);}
                    catch(ArgumentException){}catch(IOException){}catch(InvalidDataException){}catch(InvalidOperationException){}
                }
            }
            var entries=await Task.Run(()=>{
                var raw=Fetch("catalog-v2.json",1024*1024,token);
                var data=DecodeCatalog(raw);
                token.ThrowIfCancellationRequested();
                WriteHubFile(IndexPath,raw);
                return data;
            });
            token.ThrowIfCancellationRequested();
            if(!closedHub)AcceptCatalog(entries,true);
        }catch(Exception ex){
            online=false;
            hubError=token.IsCancellationRequested?T("已取消刷新。","Refresh cancelled."):ex.Message;
        }finally{
            reloading=false;
            syncing=null;
            request.Dispose();
            if(!closedHub){SetBusy();UpdateLocalStates();}
        }
    }
    void SetBusy(){
        bool busy=reloading||installing||preparing;
        Btn("Reload").IsEnabled=!busy&&!InSubmit&&!Zoomed;
        Btn("Submit").IsEnabled=!busy&&!InSubmit&&!Zoomed;
        Btn("Play").IsEnabled=Btn("Loader").IsEnabled=!installing;
        Find<Grid>("LocalView").IsEnabled=!installing;
        Find<StackPanel>("LocalActions").IsEnabled=!installing;
        EnableView("Stop",busy);
        EnableView("Progress",busy);
        var bar=H<ProgressBar>("Progress");
        bar.IsIndeterminate=busy;
        bar.Value=0;
        HB("Stop").IsEnabled=true;
        foreach(var c in catalog){c.Busy=busy;c.Changed("CanAct");}
        RefreshNotice();
    }
    void StopHubWork(){
        HB("Stop").IsEnabled=false;
        if(syncing!=null)syncing.Cancel();
        if(download!=null)download.Cancel();
        if(zipCheck!=null)zipCheck.Cancel();
    }
    void CloseHub(){
        closedHub=true;
        if(hub==null)return;
        StopHubWork();
        if(pictures!=null)pictures.Cancel();
    }
    async void LoadPageShots(Card[] visible){
        if(pictures!=null)pictures.Cancel();
        var request=pictures=new CancellationTokenSource();
        var token=request.Token;
        var fetch=online;
        // Reuse the small collection while filtering. Avoid keeping a whole image library resident.
        var page=H<ItemsControl>("Cards").ItemsSource as Card[];
        if(catalog.Length>PageSize){
            foreach(var c in catalog)if(c.Photo!=null&&!visible.Contains(c)&&(page==null||!page.Contains(c)))c.Photo=null;
        }
        try{
            await Task.WhenAll(visible.Where(c=>c.Photo==null&&c.Mod.screenshot!=null).Select(async c=>{
                try{
                    await imageSlots.WaitAsync(token);
                    try{
                        var photo=await Task.Run(()=>LoadShot(c.Mod.screenshot,fetch,token));
                        if(!token.IsCancellationRequested&&!closedHub){
                            c.Photo=photo;
                            if(c==detail){UpdatePhoto();RefreshNotice();}
                        }
                    }finally{imageSlots.Release();}
                }catch(OperationCanceledException){}
                catch(Exception){ /* Missing artwork never blocks the catalog. */ }
            }));
        }finally{
            if(pictures==request)pictures=null;
            request.Dispose();
        }
    }

    void ShowDetail(Card next,bool push){OpenDetails(next,push,false);}
    void OpenDetails(Card next,bool push,bool returning){
        if(push&&detail!=null&&history.Count<2000)history.Push(detail.Mod.id);
        if(!push&&!returning)history.Clear();
        if(Zoomed)ShowPhoto(false);
        detail=next;
        EnableView("BrowsePanel",next==null);
        EnableView("Details",next!=null);
        if(next==null){
            RenderCards(false);
            LoadPageShots((H<ItemsControl>("Cards").ItemsSource as Card[])??new Card[0]);
        }else{
            UpdateDetails();
            H<ScrollViewer>("DetailsScroll").ScrollToTop();
            EnableView("Pagination",false);
            HB("Back").Focus();
            LoadPageShots(new[]{next});
            RefreshNotice();
        }
    }
    void BackToResults(){
        if(history.Count>0){
            var prev=history.Pop();
            OpenDetails(catalog.FirstOrDefault(c=>c.Mod.id==prev),false,true);
        }else ShowDetail(null,false);
    }
    void UpdatePhoto(){
        if(detail==null)return;
        bool loaded=detail.Photo!=null;
        HB("Enlarge").IsEnabled=loaded;
        EnableView("OpenPhoto",loaded);
        HB("Enlarge").ToolTip=loaded?T("放大实机截图","Enlarge screenshot"):T("暂无实机截图","No screenshot available");
    }
    void ShowPhoto(bool show){
        if(show&&(detail==null||detail.Photo==null))return;
        H<Image>("FullPhoto").Source=show?detail.Photo:null;
        HL("PhotoTitle").Text=show?detail.Mod.Heading:"";
        EnableView("Lightbox",show);
        H<Grid>("Details").IsEnabled=!show;
        if(show)HB("CloseLarge").Focus();
        Btn("Submit").IsEnabled=Btn("Reload").IsEnabled=!show&&!InSubmit&&!reloading&&!installing&&!preparing;
        SizeBanner();
    }
    void UpdateDetails(){
        var c=detail;
        if(c==null)return;
        var m=c.Mod;
        H<Grid>("Details").DataContext=c;
        EnableView("Original",m.portedBy!=null&&IsSource(m.sourceUrl));
        HB("Project").Content=m.issue!=null?T("查看投稿 ↗","Submission ↗"):T("说明与源码 ↗","Source ↗");
        EnableView("GoLocal",c.Present);
        HB("GoLocal").IsEnabled=!installing;
        HB("Back").Content=history.Count>0?T("←  返回上项","←  Back"):T("←  返回仓库","←  Browse");
        UpdatePhoto();
        var text=T("新安装的 MOD 默认关闭。仅启用可信脚本，建议先备份存档。","New mods start disabled. Back up saves and enable only trusted code.");
        if(c.Present){
            if(!c.Same)text=T("本地版本","Local version ")+c.Local.Version+T("，已保留原文件。更新前请停用、备份并移走原文件夹。"," is preserved. Disable, back up and move the existing folder before updating.");
            else if(c.Local.Error!=null)text=c.Local.Error;
            else text=c.Local.Active?T("已勾选，下次启动游戏时生效。","Selected for the next game launch."):
                T("此 MOD 已安装，尚未启用。确认来源后可在这里勾选。","Installed but disabled. Enable here if you trust it.");
        }else if(!m.Compatible)text=T("此 MOD 需要更新的插件接口。","This mod requires a newer loader API.");
        if(!installed)text+=T(" 请先在下方启用加载器。"," Enable the loader below.");
        HL("Trust").Text=text;
        var deps=H<WrapPanel>("Deps");
        deps.Children.Clear();
        foreach(var key in m.requires){
            var dep=catalog.FirstOrDefault(x=>x.Mod.id==key);
            if(dep==null||dep==detail)continue;
            var b=new Button{Content=key+(dep.Present?dep.Local.Active?"  ✓":T("  未启用","  Off"):T("  未安装","  Get")),
                 Margin=new Thickness(0,0,4,4),Padding=new Thickness(8,0,8,0),Height=26,FontSize=12,
                 ToolTip=dep.Mod.title,Foreground=ColorOf(Gold),Background=ColorOf("#304758")};
            b.Click+=(s,e)=>ShowDetail(dep,true);
            deps.Children.Add(b);
        }
        if(installing&&Zoomed)ShowPhoto(false);
    }
    void UseCard(Card c,bool fromDetails){
        if(c==null||!c.CanAct||installing||reloading||preparing)return;
        if(c.Present){
            if(!fromDetails){ShowDetail(c,false);return;}
            if(!c.Same){VisitLocal(c.Mod.id);return;}
            // Re-read the manifest before offering the usual trust dialog.
            Refresh();
            if(c.Same)Toggle(c.Local);
            return;
        }
        if(!c.Mod.Compatible||!online||!catalog.Contains(c))return;
        StartInstall(c);
    }
    async void StartInstall(Card c){
        if(installing||closedHub||c==null||!c.CanAct||c.Present||!online)return;
        var mod=c.Mod;
        var request=download=new CancellationTokenSource();
        var token=request.Token;
        installing=true;
        lastInstalled=null;
        SetBusy();
        Notice(T("正在下载并校验  ","Downloading and checking  ")+mod.title+"…");
        string message=null;
        bool warn=false;
        try{
            IProgress<int> progress=new Progress<int>(pct=>{
                if(download!=request||closedHub||token.IsCancellationRequested)return;
                var bar=H<ProgressBar>("Progress");
                bar.IsIndeterminate=pct==100;
                bar.Value=pct;
                Notice(mod.title+"   ·   "+mod.FileSize+"   ·   "+(pct==100?T("正在校验并安装…","Verifying and installing…"):pct+"%"));
            });
            var id=await Task.Run(()=>{
                var data=FetchPackage(mod,token,progress.Report);
                token.ThrowIfCancellationRequested();
                return InstallDownloaded(mod,data,token);
            });
            lastInstalled=id;
            message=mod.title+T(" 已安装，默认关闭。请确认来源后再勾选。"," installed and off. Enable only if trusted.");
        }catch(Exception ex){
            message=token.IsCancellationRequested?T("已取消下载。","Download cancelled."):ex.Message;
            warn=true;
        }finally{
            installing=false;
            download=null;
            request.Dispose();
            if(!closedHub){
                SetBusy();
                Run(Refresh);
                if(lastInstalled!=null&&!onHub){
                    Search.Text=lastInstalled;
                    SelectFilter(0);
                }
                if(message!=null)Notice(message,warn);
                if(closeAfterInstall)window.Close();
            }
        }
    }
}
