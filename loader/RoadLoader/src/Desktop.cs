using System;
using System.Linq;
using System.IO;
using System.Text;
using System.Collections.Generic;
using System.Windows;
using System.Windows.Controls;
using System.Windows.Input;
using System.Windows.Media;
using System.Windows.Media.Imaging;
using System.Windows.Markup;
using System.Reflection;
using Microsoft.Win32;

partial class Manager {
    const string Profile="https://space.bilibili.com/323900695?spm_id_from=333.1007.0.0";
    const string Gold="#FFAF65", Cool="#9BB2C0", Green="#78DEBD", Warn="#FF9C7B";
    readonly Window window;
    readonly List<Row> rows=new List<Row>();
    int filter;
    bool installed;
    public class Row {
        public string Id,Path,Error;
        public Manifest Mod;
        public bool Active;
        public string Name { get { return Mod==null?Id:Mod.name; } }
        public string Version { get { return Mod==null?"—":"v"+Mod.version.TrimStart('v','V'); } }
        public string Detail { get { return Mod==null?T("格式错误","Invalid manifest"):Id+(Mod.apiVersion==1?"   /   API 1":"")+(String.IsNullOrWhiteSpace(Mod.author)?"":(Mod.portedBy==null?"   /   ":"\n")+Credits(Mod.author,Mod.portedBy)); } }
        public bool CanToggle { get {return Mod!=null||Active;} }
        public string Ink { get {return Error!=null?Warn:Active?Green:Cool;} }
        public string Status { get {return Error!=null?T("需处理","Issue"):Active?T("已勾选","Selected"):T("已停用","Off");} }
        public string Reason { get {return Error??(Mod!=null && Mod.requires.Length>0?T("依赖 ","Needs ")+String.Join(", ",Mod.requires):"");} }
        public string Tip { get {return Reason==""?Status:Reason;} }
        public Visibility ShowReason { get {return Reason==""?Visibility.Collapsed:Visibility.Visible;} }
        public string FolderTip { get {return T("打开目录  ","Open folder  ")+Id;} }
        public string SwitchTip { get {return (Active?T("停用 ","Disable "):T("启用 ","Enable "))+Id;} }
        public string Track { get {return Active?Gold:"#485E6D";} }
        public string Knob { get {return Active?"#16232C":"#EBF2F6";} }
        public string Side { get {return Active?"Right":"Left";} }
        public string Glyph { get {return Mod==null?"\uE7BA":Id=="road.fps"?"\uE9D9":"\uE7B8";} }
    }
    static Stream Resource(string key){return Assembly.GetExecutingAssembly().GetManifestResourceStream(key);}
    static BitmapImage Art(string key){
        var b=new BitmapImage();
        using(var stream=Resource(key)){
            b.BeginInit();b.CacheOption=BitmapCacheOption.OnLoad;b.StreamSource=stream;b.EndInit();b.Freeze();
        }
        return b;
    }
    U Find<U>(string key) where U:class {return (U)window.FindName(key);}
    Button Btn(string key){return Find<Button>(key);}
    TextBlock Label(string key){return Find<TextBlock>(key);}
    TextBox Search {get{return Find<TextBox>("Search");}}
    static Brush ColorOf(string hex){return (Brush)new BrushConverter().ConvertFromString(hex);}
    void Run(Action a){try{a();}catch(Exception ex){MessageBox.Show(window,ex.Message,"RoadLoader",MessageBoxButton.OK,MessageBoxImage.Warning);}}
    void Wire(string key,string title,Action handler){
        var b=Btn(key);if(title!=null)b.Content=title;
        b.Click+=(s,e)=>Run(handler);
    }
    bool Ask(string question){return MessageBox.Show(window,question,"RoadLoader",MessageBoxButton.YesNo,MessageBoxImage.Warning,MessageBoxResult.No)==MessageBoxResult.Yes;}
    void Refresh(){
        Directory.CreateDirectory(Mods);
        var active=Active();
        var data=new List<Row>();
        foreach(var path in Directory.GetDirectories(Mods).OrderBy(x=>x,StringComparer.Ordinal)){
            string id=Path.GetFileName(path);
            var r=new Row{Id=id,Path=path,Active=active.Contains(id)};
            try{
                var m=ReadMod(path);
                Check(m.id==id,T("目录名应为 ","Rename folder to ")+m.id);
                r.Mod=m;
            }catch(Exception ex){r.Error=ex.Message;}
            data.Add(r);
        }
        foreach(string id in active.Except(data.Select(x=>x.Id)))
            data.Add(new Row{Id=id,Active=true,Path=Mods,Error=T("目录已移走，可关闭开关清除记录","Folder missing. Turn off to forget.")});
        var enabled=data.Where(r=>r.Active&&r.Mod!=null).ToDictionary(r=>r.Id);
        var ready=new HashSet<string>();
        var waiting=enabled.Values.ToList();
        while(waiting.RemoveAll(r=>r.Mod.requires.All(ready.Contains)&&ready.Add(r.Id))!=0){}
        foreach(var r in waiting){
            var missing=r.Mod.requires.Where(id=>!enabled.ContainsKey(id)).ToArray();
            r.Error=missing.Length>0?T("缺少或未启用 ","Missing or off: ")+String.Join(", ",missing):
                T("循环或未满足依赖 ","Cycle or blocked: ")+String.Join(", ",r.Mod.requires.Where(id=>!ready.Contains(id)));
        }
        rows.Clear();rows.AddRange(data);
        installed=Installed();
        bool conflict=!installed&&File.Exists(Config);
        Btn("Loader").Content=installed?T("停用加载器","Disable loader"):T("启用加载器","Enable loader");
        Label("Status").Text=conflict?T("已有其他启动配置","Other config detected"):installed?T("加载器已启用","Loader enabled"):T("加载器未启用","Loader off");
        Find<System.Windows.Shapes.Ellipse>("Light").Fill=ColorOf(conflict?Warn:installed?Green:Cool);
        Label("Count").Text=rows.Count.ToString();
        Label("Count").ToolTip=T("共 "+rows.Count+" 项，已勾选 "+active.Count,rows.Count+" mods, "+active.Count+" selected");
        Btn("On").Content=T("已勾选 ","Selected ")+active.Count;
        int errors=rows.Count(r=>r.Error!=null);
        Btn("Problems").Content=T("需处理","Issues")+"  "+errors;
        Btn("None").IsEnabled=active.Count>0;
        Label("Hint").Text=conflict?T("已有 override.cfg，未覆盖。请查看使用说明。","Existing override.cfg left intact. See README."):
            errors>0?T("有 "+errors+" 项需处理，点击上方筛选查看详情。",errors+(errors==1?" issue":" issues")+". Use the Issues filter for details."):
            !installed?T("启用加载器后，勾选的 MOD 才会随游戏启动。","Enable the loader to load selected mods."):
            T("自动保存，下次启动生效   ·   游戏内按 F8 查看状态","Auto-saved for next launch   /   F8 in game for status");
        Label("Hint").Foreground=ColorOf(conflict||errors>0?Gold:Cool);
        ApplyFilter();
        UpdateLocalStates();
    }
    void ApplyFilter(){
        var names=new[]{"All","On","Problems"};
        for(int i=0;i<3;i++){
            var b=Btn(names[i]);
            b.Background=ColorOf(i==filter?"#3F3430":"#0E1923");
            b.Foreground=ColorOf(i==filter?Gold:Cool);
        }
        string query=Search.Text.Trim();
        var view=rows.Where(r=>(filter==0||(filter==1?r.Active:r.Error!=null)) &&
            (r.Name+" "+r.Id+" "+r.Detail).IndexOf(query,StringComparison.OrdinalIgnoreCase)>=0).ToList();
        Find<ItemsControl>("Rows").ItemsSource=view;
        bool drop=filter==0&&query=="";
        Btn("DropArea").Visibility=drop?Visibility.Visible:Visibility.Collapsed;
        Label("Empty").Visibility=view.Count==0&&!drop?Visibility.Visible:Visibility.Collapsed;
        Label("Empty").Text=rows.Count==0?T("拖入 MOD 压缩包，或点击「导入 ZIP」","Drop a mod ZIP here or use Import ZIP"):
            query!=""?T("没有匹配的 MOD","No matches"):filter==2?T("没有需要处理的问题","No issues"):T("尚未勾选 MOD","No mods selected");
        Label("Placeholder").Visibility=Search.Text.Length==0?Visibility.Visible:Visibility.Collapsed;
        Btn("Clear").Visibility=Search.Text.Length==0?Visibility.Collapsed:Visibility.Visible;
    }
    void SelectFilter(int mode){filter=mode;ApplyFilter();Find<ScrollViewer>("Scroller").ScrollToTop();}
    void Toggle(Row row){
        if(installing || !row.CanToggle)return;
        if(row.Active!=Active().Contains(row.Id)){Refresh();return;}
        var ids=Active();
        if(!row.Active){
            if(!Ask(T("仅启用可信 MOD。脚本能以你的账户权限运行。\n\n启用 ","Only trust mods you know. Scripts run with your user privileges.\n\nEnable ")+row.Id+"?"))return;
            ids.Add(row.Id);
        }else ids.Remove(row.Id);
        Save(ids);Refresh();
    }
    static List<string> ImportFiles(string[] files){
        var report=new List<string>();
        foreach(var file in files){
            try{
                Check(String.Equals(Path.GetExtension(file),".zip",StringComparison.OrdinalIgnoreCase),T("仅支持 ZIP","ZIP only"));
                report.Add(T("已导入   ","Imported   ")+Import(file));
            }catch(Exception e){report.Add(Path.GetFileName(file)+"  —  "+e.Message);}
        }
        return report;
    }
    void ImportMany(string[] files){
        if(installing)return;
        var report=ImportFiles(files);
        SelectPage(false);
        Search.Clear();filter=0;Refresh();
        MessageBox.Show(window,String.Join("\n",report.Take(12))+(report.Count>12?"\n…":"")+"\n\n"+T("新导入的 MOD 需手动开启。","New mods start disabled."),"RoadLoader");
    }
    void Browse(){
        var d=new OpenFileDialog{Filter="MOD ZIP|*.zip",Multiselect=true};
        if(d.ShowDialog(window)==true)ImportMany(d.FileNames);
    }
    Manager(){
        using(var stream=Resource("UI.xaml"))window=(Window)XamlReader.Load(stream);
        window.Width=Math.Min(window.Width,SystemParameters.WorkArea.Width-20);
        window.Height=Math.Min(window.Height,SystemParameters.WorkArea.Height-20);
        var icon=Art("Icon.png");
        window.Icon=icon;
        Find<Image>("Logo").Source=icon;
        Find<ImageBrush>("Landscape").ImageSource=Art("Desert.png");
        Find<Grid>("Hero").SizeChanged+=(s,e)=>Find<Border>("Scenery").Width=Math.Min(e.NewSize.Width,5.0*e.NewSize.Height);
        Wire("DropArea",T("拖入 ZIP 或点击选择文件，支持批量导入","Drop ZIP files here or click to browse"),Browse);
        Label("Library").Text=T("我的 MOD","My mods");
        Label("DropText").Text=T("松开以导入 MOD 压缩包","Release to import ZIP files");
        Label("Byline").Text=T("作者 Dengjunhe   ·   B 站主页","By Dengjunhe   ·   Bilibili");
        Wire("Author",null,()=>Open(Profile));Btn("Author").ToolTip=Profile;
        Label("HubLabel").Text=T("在线仓库","Mod Hub");
        Wire("HomeTab",null,()=>SelectPage(false));
        Wire("Hub",null,ShowHub);
        Btn("Hub").ToolTip=T("搜索、收藏和安装 MOD   Ctrl+2","Browse and install mods   Ctrl+2");
        Btn("HomeTab").ToolTip=T("管理本地 MOD   Ctrl+1","Manage installed mods   Ctrl+1");
        window.SizeChanged+=(s,e)=>SizeBanner();
        window.Closed+=(s,e)=>CloseHub();
        window.Closing+=(s,e)=>{
            if(installing){
                e.Cancel=true;
                if(Ask(T("有 MOD 正在安装。取消下载并退出？","A mod is being installed. Cancel and quit?"))){
                    if(!installing){e.Cancel=false;return;}
                    closeAfterInstall=true;
                    StopHubWork();
                }
            }
        };
        Wire("Folder",T("打开 MOD 目录","Mods folder"),()=>Open(Mods));
        Wire("Refresh",null,Refresh);Btn("Refresh").ToolTip=T("刷新  F5","Refresh  F5");
        Wire("Import",T("＋  导入 ZIP","＋  Import ZIP"),Browse);
        Wire("All",T("全部","All"),()=>SelectFilter(0));
        Wire("On",T("已勾选","Selected"),()=>SelectFilter(1));
        Wire("Problems",null,()=>SelectFilter(2));
        Wire("Clear",null,()=>{Search.Clear();Search.Focus();});
        Label("Placeholder").Text=T("搜索名称、ID、作者或移植者","Name, ID, author or porter");
        Search.TextChanged+=(s,e)=>ApplyFilter();
        Wire("None",T("全部停用","Uncheck all"),()=>{if(Ask(T("取消所有 MOD 的勾选？","Uncheck all mods?"))){Save(new string[0]);Refresh();}});
        Wire("Log",T("查看日志","View log"),()=>{var p=Path.Combine(Home,"latest.log");Check(File.Exists(p),T("尚未生成日志。","No log yet."));Open(p);});
        Wire("Help",T("使用说明","README"),()=>Open(Path.Combine(Home,"README.txt")));
        Wire("Develop",T("开发插件","Build mods"),()=>Open(DeveloperGuide()));
        Btn("Develop").ToolTip=T("打开 API v1 教程和 ZIP 模板生成器","Open the API v1 guide and ZIP generator");
        Wire("Loader",null,()=>{if(installed)RemoveLoader();else Install();Refresh();});
        Wire("Play",T("▶   Steam 启动游戏","▶   Play on Steam"),()=>{Verify();if(!Installed()&&Active().Count>0&&!Ask(T("RoadLoader 未启用，仍要启动游戏吗？","RoadLoader is off. Start anyway?")))return;Open("steam://rungameid/1017180");});
        Find<ItemsControl>("Rows").AddHandler(Button.ClickEvent,new RoutedEventHandler((s,e)=>{
            var b=e.OriginalSource as Button;if(b==null)return;
            var r=b.DataContext as Row;if(r==null)return;
            if((string)b.Tag=="switch")Run(()=>Toggle(r));else Run(()=>Open(r.Path));
        }));
        var mask=Find<Border>("DropMask");
        window.PreviewDragOver+=(s,e)=>{bool ok=!installing&&!preparing&&e.Data.GetDataPresent(DataFormats.FileDrop);Label("DropText").Text=InSubmit?T("松开以检查投稿 ZIP","Drop a submission ZIP for review"):T("松开以导入 MOD 压缩包","Release to import ZIP files");e.Effects=ok?DragDropEffects.Copy:DragDropEffects.None;mask.Visibility=ok?Visibility.Visible:Visibility.Collapsed;e.Handled=true;};
        window.DragLeave+=(s,e)=>mask.Visibility=Visibility.Collapsed;
        window.PreviewDrop+=(s,e)=>{mask.Visibility=Visibility.Collapsed;e.Handled=true;if(installing||preparing||!e.Data.GetDataPresent(DataFormats.FileDrop))return;
            var files=(string[])e.Data.GetData(DataFormats.FileDrop);
            if(InSubmit)Run(()=>CheckSubmission(files));else Run(()=>ImportMany(files));};
        window.PreviewKeyDown+=(s,e)=>{
            if(Keyboard.Modifiers==ModifierKeys.Control && (e.Key==Key.D1||e.Key==Key.D2))
                Run(()=>SelectPage(e.Key==Key.D2));
            else if(onHub){
                if(!HubKey(e.Key))return;
            }
            else if(e.Key==Key.F5)Run(Refresh);
            else if(e.Key==Key.F && Keyboard.Modifiers==ModifierKeys.Control){Search.Focus();Search.SelectAll();}
            else if(e.Key==Key.Escape){Search.Clear();SelectFilter(0);}
            else return;
            e.Handled=true;
        };
        SelectPage(false);
        Run(Refresh);
    }
    static string DeveloperGuide(){
        var index=Path.Combine(Home,"SDK","index.html");
        return File.Exists(index)?index:HubURL+"develop/";
    }
    [STAThread] static int Main(string[] args){
        try{
            if(args.Length>0 && args[0]!="--hub"){
                switch(args[0]){
                    case "--install":Install();break;
                    case "--disable":RemoveLoader();break;
                    case "--import":Import(args[1]);break;
                    case "--check":Verify();foreach(var id in Active())Check(ReadMod(Path.Combine(Mods,id)).id==id,"ID mismatch");break;
                    default:return 2;
                }
                return 0;
            }
            var app=new Application();
            var ui=new Manager();
            if(args.Length>0)ui.window.ContentRendered+=(s,e)=>ui.Run(ui.ShowHub);
            return app.Run(ui.window);
        }catch(Exception ex){if(args.Length==0)MessageBox.Show(ex.GetBaseException().Message,"RoadLoader");else Console.Error.WriteLine(ex.Message);return 1;}
    }
}
