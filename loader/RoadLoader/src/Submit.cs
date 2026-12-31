using System;
using System.IO;
using System.IO.Compression;
using System.Text;
using System.Linq;
using System.Collections.Generic;
using System.Text.RegularExpressions;
using System.Security.Cryptography;
using System.Threading;
using System.Threading.Tasks;
using System.Windows;
using System.Windows.Controls;
using Microsoft.Win32;

partial class Manager {
    const int IssueLimit=25000000;
    static readonly string[] Groups={"界面显示","实用工具","辅助功能","车辆","地图","其他"};
    static readonly string[] TextKinds={".gd",".json",".md",".txt",".csv",".tres",".tscn",".gdshader",".svg"};
    sealed class Candidate {
        public Manifest Meta;
        public string Hash,FileName,MissingLicense;
        public long Size,Stamp;
        public bool Large{get{return Size>IssueLimit;}}
    }
    Candidate candidate;
    bool preparing;
    CancellationTokenSource zipCheck;
    static uint[] CrcTable(){
        var table=new uint[256];
        for(uint i=0;i<256;i++){
            uint val=i;
            for(int b=0;b<8;b++)val=(val&1)==1?0xedb88320u^(val>>1):val>>1;
            table[i]=val;
        }
        return table;
    }
    static readonly uint[] crc32=CrcTable();
    // Check the central directory before letting ZipArchive allocate per-entry data.
    static uint[] ReadChecksums(FileStream file){
        var r=new BinaryReader(file,Utf,true);
        string invalid=T("请使用普通 ZIP，不支持加密、分卷、链接或损坏的文件。","Use an ordinary ZIP without encryption, links, corruption or split volumes.");
        Check(r.ReadUInt32()==0x04034b50,invalid);
        file.Position=Math.Max(0,file.Length-65557);
        var tail=r.ReadBytes((int)(file.Length-file.Position));
        int end=tail.Length-22;
        for(;end>=0;end--)if(BitConverter.ToUInt32(tail,end)==0x06054b50&&end+22+BitConverter.ToUInt16(tail,end+20)==tail.Length)break;
        Check(end>=0&&BitConverter.ToUInt32(tail,end+4)==0,invalid);
        var count=BitConverter.ToUInt16(tail,end+10);
        Check(count>0&&count<=512&&count==BitConverter.ToUInt16(tail,end+8),T("投稿 ZIP 限 1 至 512 项。","Use 1 to 512 entries."));
        long offset=BitConverter.ToUInt32(tail,end+16);
        long limit=offset+BitConverter.ToUInt32(tail,end+12);
        Check(limit==file.Length-tail.Length+end,invalid);
        file.Position=offset;
        var checks=new uint[count];
        for(int i=0;i<count;i++){
            var row=r.ReadBytes(46);
            Check(row.Length==46&&BitConverter.ToUInt32(row,0)==0x02014b50,invalid);
            int kind=(row[41]&0xf0);
            int method=BitConverter.ToUInt16(row,10);
            Check((row[8]&1)==0&&(method==0||method==8)&&(kind==0||kind==0x40||kind==0x80),invalid);
            checks[i]=BitConverter.ToUInt32(row,16);
            file.Position+=BitConverter.ToUInt16(row,28)+BitConverter.ToUInt16(row,30)+BitConverter.ToUInt16(row,32);
        }
        Check(file.Position==limit,invalid);
        file.Position=0;
        return checks;
    }
    static string LicenseText(string credit){
        using(var reader=new StreamReader(typeof(Manager).Assembly.GetManifestResourceStream("MITNC.txt"),Utf)){
            var lines=reader.ReadToEnd().Replace("\r\n","\n").Split('\n');
            lines[3]=credit;
            return String.Join("\n",lines);
        }
    }
    static void ValidateLicense(string value){
        string error=T("请在 mod.json 同级保留一份完整的 MITNC-1.0 LICENSE 或 LICENSE.txt，并填写版权人。原文件未修改。",
            "Include one complete MITNC-1.0 LICENSE or LICENSE.txt next to mod.json with the copyright holder. Original unchanged.");
        Check(value!=null,error);
        value=value.TrimStart('\uFEFF').Replace("\r\n","\n").Trim();
        string credit=value.Split('\n').ElementAtOrDefault(3)??"";
        var match=Regex.Match(credit,@"\ACopyright \(c\) [0-9]{4}(?:-[0-9]{4})? (.+)\z");
        string owner=match.Groups[1].Value;
        Check(match.Success&&CreditText(owner,128)&&!new[]{"[Your Name]","[作者名]","<作者名>"}.Contains(owner)
            &&value==LicenseText(credit).Trim(),error);
    }
    // Stage a separate copy. Never replace the author's archive or an existing notice.
    static Candidate WithLicense(Candidate source,string destination,CancellationToken token){
        Check(source.MissingLicense!=null&&source.Meta.portedBy==null,"Not an original unlicensed ZIP");
        string temp=destination+"."+Guid.NewGuid().ToString("N")+".zip";
        bool staged=false;
        try{
            using(var input=File.OpenRead(source.FileName))
            using(var sha=SHA256.Create()){
                Check(input.Length==source.Size&&BitConverter.ToString(sha.ComputeHash(input)).Replace("-","").ToLowerInvariant()==source.Hash,
                    T("原文件已变化，请重新选择。","Source changed. Select it again."));
                input.Position=0;
                using(var output=new FileStream(temp,FileMode.CreateNew,FileAccess.Write)){
                    staged=true;
                    token.ThrowIfCancellationRequested();
                    input.CopyTo(output);
                }
            }
            using(var zip=ZipFile.Open(temp,ZipArchiveMode.Update))
            using(var writer=new StreamWriter(zip.CreateEntry(source.MissingLicense).Open(),Utf))
                writer.Write(LicenseText("Copyright (c) "+DateTime.Now.Year+" "+source.Meta.author));
            var result=InspectZip(temp,token);
            Check(result.MissingLicense==null,"Missing LICENSE");
            token.ThrowIfCancellationRequested();
            File.Move(temp,destination);
            staged=false;
            result.FileName=destination;
            return result;
        }finally{if(staged)File.Delete(temp);}
    }
    static Candidate InspectZip(string path,CancellationToken token){
        token.ThrowIfCancellationRequested();
        using(var file=new FileStream(path,FileMode.Open,FileAccess.Read,FileShare.Read)){
            Check(file.Length>=22&&file.Length<=MaxPackage&&String.Equals(Path.GetExtension(path),".zip",StringComparison.OrdinalIgnoreCase),
                T("请选择不超过 100 MB 的 ZIP。","Choose a ZIP up to 100 MiB."));
            var checksums=ReadChecksums(file);
            var seen=new HashSet<string>(StringComparer.OrdinalIgnoreCase);
            var names=new List<string>();
            long remaining=256L*1024*1024;
            string manifest=null;
            var notices=new Dictionary<string,string>();
            var entries=new HashSet<string>();
            byte[] buffer=new byte[65536];
            char[] chars=new char[65538];
            using(var zip=new ZipArchive(file,ZipArchiveMode.Read,true)){
                Check(zip.Entries.Count==checksums.Length,"Invalid ZIP");
                int index=0;
                foreach(var item in zip.Entries){
                    uint want=checksums[index++];
                    token.ThrowIfCancellationRequested();
                    bool folder=item.FullName.EndsWith("/");
                    var name=folder?item.FullName.Substring(0,item.FullName.Length-1):item.FullName;
                    Check(name.Length<=160&&seen.Add(name),T("路径过长或重复。","Duplicate or overlong path."));
                    foreach(string part in name.Split('/')){
                        SafePart(part);
                        Check(CreditText(part,100)&&!part.StartsWith("."),T("不允许隐藏文件或异常路径。","Hidden files or invalid paths."));
                    }
                    if(folder){Check(item.Length==0,"Invalid directory");continue;}
                    names.Add(name);
                    // Non-text resources are streamed without decoding, regardless of suffix.
                    bool text=TextKinds.Contains(Path.GetExtension(name).ToLowerInvariant());
                    Check(item.Length<=remaining,T("解压后不能超过 256 MiB。","Unpacked size exceeds 256 MiB."));
                    remaining-=item.Length;
                    bool meta=String.Equals(Path.GetFileName(name),"mod.json",StringComparison.OrdinalIgnoreCase);
                    if(meta)Check(manifest==null&&item.Length<=65536,T("只允许一份 mod.json，最大 64 KiB。","Provide one mod.json up to 64 KiB."));
                    bool license=Regex.IsMatch(name,@"\A(?:[^/]+/)?license(?:\.txt)?\z",RegexOptions.IgnoreCase|RegexOptions.CultureInvariant);
                    bool retain=license&&item.Length<=16384;
                    text=text||retain;
                    var data=meta||retain?new StringBuilder():null;
                    var decoder=text?Utf.GetDecoder():null;
                    long length=0;
                    bool nonBlank=false;
                    uint crc=0xffffffffu;
                    int magic=0;
                    using(var input=item.Open()){
                        int n;
                        do{
                            token.ThrowIfCancellationRequested();
                            n=input.Read(buffer,0,buffer.Length);
                            for(int j=0;j<n&&j+length<2;j++)magic=magic*256+buffer[j];
                            length+=n;
                            Check(length<=item.Length&&magic!=0x4d5a,T("文件长度异常或包含可执行程序。","Invalid size or executable."));
                            for(int j=0;j<n;j++)crc=crc32[(crc^buffer[j])&255]^(crc>>8);
                            if(text){
                                int read=decoder.GetChars(buffer,0,n,chars,0,n==0);
                                for(int j=0;j<read;j++){
                                    if(chars[j]=='\0')throw new InvalidDataException("Invalid text");
                                    if(chars[j]!='\uFEFF'&&!Char.IsWhiteSpace(chars[j]))nonBlank=true;
                                }
                                if(data!=null)data.Append(chars,0,read);
                            }
                        }while(n!=0);
                    }
                    Check(length==item.Length&&~crc==want,T("文件校验失败  ","Checksum mismatch  ")+name);
                    if(meta)manifest=data.ToString().TrimStart('\uFEFF');
                    if(license)notices[name]=retain?data.ToString():null;
                    if(nonBlank)entries.Add(name);
                }
            }
            string root=names.Contains("mod.json")?"":names.Count>0?names.First().Split('/')[0]+"/":"";
            Check(manifest!=null&&names.All(n=>n.StartsWith(root,StringComparison.Ordinal))&&names.Contains(root+"mod.json")&&entries.Contains(root+"main.gd"),
                  T("根目录或唯一一层子目录须含 mod.json 和非空 main.gd。","Include mod.json and a non-empty main.gd in the root or one folder."));
            var fileSet=new HashSet<string>(names,StringComparer.OrdinalIgnoreCase);
            foreach(var name in names)
                for(int j=name.IndexOf('/');j!=-1;j=name.IndexOf('/',j+1))Check(!fileSet.Contains(name.Substring(0,j)),"File and folder conflict");
            var licenses=notices.Where(p=>p.Key.StartsWith(root,StringComparison.Ordinal)&&!p.Key.Substring(root.Length).Contains("/")).ToList();
            if(licenses.Count>0)ValidateLicense(licenses.Count==1?licenses[0].Value:null);
            var m=ParseManifest(manifest);
            if(licenses.Count==0){
                Check(m.portedBy==null&&m.sourceUrl==null&&m.originalVersion==null&&
                      !names.Any(n=>Regex.IsMatch(Path.GetFileName(n),@"^(license|licence|copying)(\.|$)",RegexOptions.IgnoreCase)),
                      T("移植或已有许可的作品须先核实授权，自行附上 MITNC-1.0 LICENSE。","For ports or existing notices, verify rights and include MITNC-1.0 yourself."));
                Check(checksums.Length<512,T("请预留一个 LICENSE 文件位置。","Reserve one entry for LICENSE."));
            }
            SafePart(m.id);
            Check(CreditText(m.name,60)&&CreditText(m.author,48)&&Regex.IsMatch(m.version,@"\A(?:0|[1-9][0-9]{0,5})(?:\.(?:0|[1-9][0-9]{0,5})){2}\z"),
                T("请检查名称、作者及三段式版本号。","Check name, author and x.y.z version."));
            Check(m.requires.Length<=32&&m.requires.Distinct().Count()==m.requires.Length&&!m.requires.Contains(m.id),T("依赖重复、过多或包含自身。","Invalid dependencies."));
            foreach(var dep in m.requires)SafePart(dep);
            Check(m.sourceUrl==null||IsSource(m.sourceUrl),T("原作请使用 TLD Workshop 详情链接。","Use a TLD Workshop source link."));
            file.Position=0;
            using(var sha=SHA256.Create()){
                int n;
                while((n=file.Read(buffer,0,buffer.Length))>0){
                    token.ThrowIfCancellationRequested();
                    sha.TransformBlock(buffer,0,n,buffer,0);
                }
                sha.TransformFinalBlock(buffer,0,0);
                return new Candidate{Meta=m,MissingLicense=licenses.Count==0?root+"LICENSE":null,FileName=path,Size=file.Length,Stamp=File.GetLastWriteTimeUtc(path).Ticks,
                    Hash=BitConverter.ToString(sha.Hash).Replace("-","").ToLowerInvariant()};
            }
        }
    }
    static void CheckUpdate(Manifest m,Listing prior){
        if(prior==null){
            Check(!m.id.StartsWith("road.",StringComparison.Ordinal),T("road. 是项目保留前缀，请用自己的 ID。","The road. prefix is reserved."));
            return;
        }
        Check(new Version(m.version)>new Version(prior.version),T("已有相同 ID，请更换 ID 或提高版本号。","This ID already exists. Raise the version or change ID."));
        Check(prior.portedBy==null||(m.portedBy==prior.portedBy&&m.author==prior.author&&m.sourceUrl==prior.sourceUrl),T("请保留原作者、移植者与原作链接。","Preserve the original credits."));
    }
    static bool ReleaseLink(string link){
        if(String.IsNullOrEmpty(link)||link.Length>1500)return false;
        var found=Regex.Match(link,@"\Ahttps://github\.com/[a-zA-Z0-9][a-zA-Z0-9-]{0,38}/([A-Za-z0-9_.-]{1,100})/releases/download/([^/\\?#\s<>()\[\]""]+)/([^/\\?#\s<>()\[\]""]+)\z");
        if(!found.Success)return false;
        for(int i=1;i<=3;i++){
            var part=Uri.UnescapeDataString(found.Groups[i].Value);
            if(!CreditText(part,255)||part=="."||part==".."||Regex.IsMatch(part,@"[\\/:?#%]"))return false;
            if(i==3&&!part.EndsWith(".zip",StringComparison.OrdinalIgnoreCase))return false;
        }
        return true;
    }
    static string Plain(string s){return Regex.Replace(s,@"[@<>\[\]\x60]"," ");}
    static string[] PrepareDraft(Candidate c,string group,string summary,string link){
        var m=c.Meta;
        Check(c.MissingLicense==null,"MITNC-1.0 LICENSE required");
        Check(Groups.Contains(group),"Invalid group");
        var desc=Plain(Regex.Replace(summary.Trim(),@"\s+"," ")).Trim();
        Check(CreditText(desc,120),T("请补充 1 至 120 字的功能简介。","Provide a description, up to 120 characters."));
        if(c.Large)Check(ReleaseLink(link),T("请填写公开的 GitHub Release ZIP 下载直链。","Provide the public GitHub Release ZIP URL."));
        string title="[MOD] "+Plain(m.name)+" v"+m.version;
        string body=(c.Large?"已在 GitHub Release 公开提供此 ZIP。请保留下方信息。\n\n"+link+"\n\n":
                "请把已检查的 ZIP 拖到下一行，等 GitHub 生成附件链接后再提交。请保留下方信息。\n\n\n")+
            "MOD ID: "+m.id+"\n版本: "+m.version+"\n作者: "+Plain(m.author)+
            (m.portedBy==null?"":"\n移植者: "+Plain(m.portedBy))+"\n分类: "+group+"\n功能: "+desc+
            "\n依赖: "+(m.requires.Length==0?"无":String.Join(", ",m.requires))+
            "\nSHA-256: "+c.Hash+"\n\n本 MOD 按 MITNC-1.0（No Claude）授权，ZIP 内已附完整许可文件。\n我有权在本仓库公开分发这些文件，并同意人工审核和重新打包。";
        return new[]{title,body};
    }

    void InitSubmission(){
        Connect("CloseSubmit",T("←  返回仓库","←  Back"),()=>SubmissionView(false));
        Connect("SubmitWeb",T("网页投稿 ↗","Web submission ↗"),()=>Open(HubURL+"#upload"));
        Connect("Pick",T("选择 ZIP 或拖入此页","Select or drop a ZIP"),()=>{
            var d=new OpenFileDialog{Filter="MOD ZIP|*.zip"};
            if(d.ShowDialog(window)==true)CheckSubmission(d.FileNames);
        });
        Connect("Draft",T("去 GitHub 确认 ↗","Review on GitHub ↗"),()=>Draft(true));
        Connect("CopyDraft",T("复制正文","Copy body"),()=>Draft(false));
        HL("SubmitTitle").Text=T("投稿 MOD","Submit a mod");
        HL("PickTitle").Text=T("01   检查压缩包","01   Check your ZIP");
        HL("PickHelp").Text=T("每个 ZIP 一个 MOD，上限 100 MB。支持 .b3d 等任意扩展名的资源。","One mod per ZIP, up to 100 MiB. Assets can use any extension, including .b3d.");
        HL("PublicNote").Text=T("投稿将公开。原创包缺少 MITNC-1.0 时，可确认署名后自动另存投稿包。","Submissions are public. For original work, confirm your credit to add MITNC-1.0 to a new ZIP.");
        HL("WriteTitle").Text=T("02   介绍你的 MOD","02   Describe your mod");
        HL("Describe").Text=T("功能简介与快捷键，最多 120 字","Features and hotkeys, up to 120 characters");
        HL("ConsentNote").Text=T("我有权按 MITNC-1.0 授权并公开分发，同意审核和重新打包。","I can license this mod under MITNC-1.0 and agree to public distribution, review and repackaging.");
        HL("LinkTitle").Text=T("GitHub Release 的公开 ZIP 下载直链","Public GitHub Release ZIP link");
        HC("SubmitCategory").ItemsSource=Groups;
        HC("SubmitCategory").SelectedIndex=Groups.Length-1;
        EnableView("ReleasePanel",false);
        var consent=H<CheckBox>("Consent");
        consent.Checked+=(s,e)=>DraftState();
        consent.Unchecked+=(s,e)=>DraftState();
        HT("Summary").TextChanged+=(s,e)=>DraftState();
        HT("AssetUrl").TextChanged+=(s,e)=>DraftState();
        DraftState();
    }
    void DraftState(){
        bool ready=candidate!=null&&!preparing&&H<CheckBox>("Consent").IsChecked==true&&!String.IsNullOrWhiteSpace(HT("Summary").Text);
        HB("Draft").IsEnabled=HB("CopyDraft").IsEnabled=ready;
        HL("DraftNotice").Text="";
    }
    void SubmissionView(bool open){
        if(installing||reloading||preparing)return;
        if(open){
            ShowPhoto(false);
            ShowDetail(null,false);
        }
        EnableView("SubmitPanel",open);
        EnableView("BrowsePanel",!open);
        EnableView("Details",false);
        SetBusy();
        RenderCards(false);
        if(open)HB("Pick").Focus();
    }
    async void CheckSubmission(string[] files){
        if(preparing||installing||reloading||!InSubmit)return;
        candidate=null;
        H<CheckBox>("Consent").IsChecked=false;
        HT("AssetUrl").Clear();
        HT("Summary").Clear();
        HL("Picked").Text=T("正在本机检查…","Checking locally…");
        HL("PickDigest").Text=HL("SendSteps").Text="";
        EnableView("ReleasePanel",false);
        preparing=true;
        HB("Pick").IsEnabled=HB("CloseSubmit").IsEnabled=false;
        DraftState();
        SetBusy();
        var request=zipCheck=new CancellationTokenSource();
        var token=request.Token;
        Notice(T("正在本机检查投稿压缩包…","Checking your ZIP locally…"));
        try{
            Check(files.Length==1,T("一次只能选择一个 ZIP。","Select a single ZIP."));
            var found=await Task.Run(()=>InspectZip(files[0],token));
            token.ThrowIfCancellationRequested();
            var m=found.Meta;
            var prev=catalog.Select(c=>c.Mod).FirstOrDefault(row=>row.id==m.id);
            CheckUpdate(m,prev);
            if(found.MissingLicense!=null){
                if(!Ask(T("确认这是你的原创作品，且你有权按 MITNC-1.0（No Claude）授权？\n将另存新 ZIP，保留原包。版权人：",
                          "Is this your original work and can you license it under MITNC-1.0 (No Claude)?\nSave a separate ZIP with copyright holder: ")+m.author)){
                    HL("Picked").Text=T("未生成投稿包，原文件未修改。","No copy created. Original unchanged.");return;
                }
                var save=new SaveFileDialog{Filter="ZIP|*.zip",FileName=m.id+"-"+m.version+"-MITNC.zip",OverwritePrompt=false};
                if(save.ShowDialog(window)!=true){HL("Picked").Text=T("已取消。","Cancelled.");return;}
                string target=save.FileName;
                Check(!File.Exists(target),T("文件已存在，请另选文件名。","File exists. Choose a new name."));
                found=await Task.Run(()=>WithLicense(found,target,token));
                token.ThrowIfCancellationRequested();
            }
            candidate=found;
            HC("SubmitCategory").SelectedItem=prev==null?"其他":prev.category;
            HT("Summary").Text=prev==null?"":prev.summary;
            HL("Picked").Text=T("✓  MITNC-1.0 预检通过，尚未上传","✓  MITNC-1.0 checked, not uploaded")+"\n"+m.name+"   v"+m.version+
              "\n"+m.id+"\n"+Credits(m.author,m.portedBy);
            HL("Picked").Foreground=ColorOf(Green);
            HL("PickDigest").Text=Path.GetFileName(found.FileName)+"\nSHA-256\n"+found.Hash;
            EnableView("ReleasePanel",found.Large);
            HL("SendSteps").Text=found.Large?T("超过 25 MB，请先把同一 ZIP 放入公开的 GitHub Release，再粘贴文件直链。","Over 25 MB. Upload the same ZIP to a public GitHub Release and paste the file link."):
                T("前往 GitHub 后，把同一 ZIP 附到投稿单，等上传完再提交。可在投稿后的评论中附实机图。","On GitHub, attach the checked ZIP, wait for upload, then submit. Add a screenshot in a comment if you like.");
        }catch(Exception ex){
            HL("Picked").Foreground=ColorOf(Warn);
            HL("Picked").Text=token.IsCancellationRequested?T("已取消。","Cancelled."):ex.Message;
        }finally{
            request.Dispose();zipCheck=null;preparing=false;
            HB("Pick").IsEnabled=HB("CloseSubmit").IsEnabled=true;
            DraftState();SetBusy();
        }
    }
    void Draft(bool open){
        if(candidate==null||H<CheckBox>("Consent").IsChecked!=true)return;
        try{
            var info=new FileInfo(candidate.FileName);
            Check(info.Exists&&info.Length==candidate.Size&&info.LastWriteTimeUtc.Ticks==candidate.Stamp,
                T("文件有变化，请重新选择 ZIP。","File changed. Select the ZIP again."));
            var data=PrepareDraft(candidate,(string)HC("SubmitCategory").SelectedItem,HT("Summary").Text,HT("AssetUrl").Text.Trim());
            if(!open){
                Clipboard.SetText(data[1]);
                HL("DraftNotice").Text=T("已复制投稿正文。","Body copied.");
                return;
            }
            var url=ProjectUrl+"issues/new?title="+Uri.EscapeDataString(data[0]);
            var suffix="&body="+Uri.EscapeDataString(data[1]);
            bool full=url.Length+suffix.Length<=2000;
            if(!full)Clipboard.SetText(data[1]);
            Open(full?url+suffix:url);
            HL("DraftNotice").Text=full?T("请在 GitHub 核对内容后提交。","Review and submit on GitHub."):
                T("内容较长，正文已复制。请粘贴到 GitHub 的正文栏再确认。","Long draft copied. Paste the issue body on GitHub before submitting.");
        }catch(Exception ex){HL("DraftNotice").Text=ex.Message;}
    }
}
