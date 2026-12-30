import {checkZip,validCredits,MAX_ZIP} from './check.js?v=140'
import {submissionDraft,ISSUE_LIMIT,releaseZip} from './submission.js?v=140'
const $=id=>document.getElementById(id)
const repo='https://github.com/dengjunhe/RoadLoaderHub'
const packageHref=m=>m.releaseTag?repo+'/releases/download/'+m.releaseTag+'/'+m.file:'files/'+m.file
function validPackage(m){
  if(!Number.isInteger(m.size)||m.size<1||m.size>MAX_ZIP)return false
  if(m.releaseTag===undefined)return m.size<=8*1024*1024
  return Number.isSafeInteger(m.issue)&&m.issue>0&&m.releaseTag==='mods-'+Math.ceil(m.issue/100)
}
const esc=s=>String(s).replace(/[<>&"']/g,c=>({'<':'&lt;','>':'&gt;','&':'&amp;','"':'&quot;',"'":'&#39;'}[c]))
const icon=id=>'<svg aria-hidden="true"><use href="#'+id+'"/></svg>'
const size=n=>n<1024?n+' B':n<1048576?(n/1024).toFixed(1)+' KiB':(n/1048576).toFixed(1)+' MiB'
let items=[],category='全部',savedOnly=false,failed=false,ready=false,mod=null,request=0
let likes=new Set()
try{likes=new Set(JSON.parse(localStorage.getItem('rl-favorites')||'[]'))}catch{}
let timer
function toast(message){
  clearTimeout(timer);$('toast').textContent=message;$('toast').hidden=false
  timer=setTimeout(()=>{$('toast').hidden=true},2500)
}
function favorite(id){
  if(likes.has(id))likes.delete(id);else likes.add(id)
  try{localStorage.setItem('rl-favorites',JSON.stringify([...likes]));toast(likes.has(id)?'已收藏到此浏览器':'已取消收藏')}catch{toast('浏览器未允许保存，仅本次有效')}
  render()
}
function reset(){
  category='全部';$('q').value='';$('order').value='date'
  if(savedOnly)location.hash='browse'
  render()
}
// Only show reviewed in-game captures. Missing images use a neutral category label.
function photoFor(m){
  return typeof m.screenshot==='string'&&/^[0-9a-f]{64}$/.test(m.screenshot)?'screenshots/'+m.screenshot+'.jpg':null
}
function coverFor(m) {
  const photo=photoFor(m)
  const label=esc(m.caption||m.category)
  return (photo?'<img loading="lazy" src="'+photo+'" alt="'+esc(m.title)+'实机截图" width="960" height="540">':
    '<span class="no-shot">'+esc(m.title)+'</span>')+
    '<span class="caption"><b>'+label+'</b>'+(photo&&m.hotkey?'<kbd>'+esc(m.hotkey)+'</kbd>':'')+'</span>'
}
function render(){
  if(!ready)return
  if(failed){
    $('cards').innerHTML='<div class="notice">目录暂时无法读取，<button id="retry">重新加载</button> 或 <a href="'+repo+'/tree/main/docs/files">打开 GitHub 文件目录</a>。</div>'
    $('retry').onclick=load
    return
  }
  const selected=savedOnly?items.filter(m=>likes.has(m.id)):items
  const categories=['全部',...new Set(items.map(m=>m.category))]
  $('filters').innerHTML=categories.map(c=>'<button aria-pressed="'+(c===category)+'" data-group="'+esc(c)+'">'+esc(c)+(c==='全部'?'<span>'+selected.length+'</span>':'')+'</button>').join('')
  const q=$('q').value.toLowerCase().trim()
  const list=selected.filter(m=>(category==='全部'||category===m.category)&&[m.title,m.id,m.summary,m.author,m.portedBy,m.category,m.login,m.caption,m.hotkey].join(' ').toLowerCase().includes(q))
  list.sort((a,b)=>$('order').value==='size'?a.size-b.size:$('order').value==='title'?a.title.localeCompare(b.title,'zh-CN'):b.date.localeCompare(a.date)||(b.issue||0)-(a.issue||0))
  $('cards').innerHTML=list.map(m=>`<article class="card">
    <a class="cover" href="#mod/${m.id}" aria-label="${esc(m.title)}详情">${coverFor(m)}</a>
    <div class="pad"><div class="headline">
     <h3><a class="title" href="#mod/${m.id}">${esc(m.title)}</a></h3>
     <button class="fav" data-fav="${m.id}" aria-label="${likes.has(m.id)?'取消收藏':'收藏'}${esc(m.title)}" aria-pressed="${likes.has(m.id)}">${icon('heart')}</button>
    </div>
    <div class="subline"><span class="version">v${esc(m.version)}</span><span>${esc(m.category)}</span><span>${size(m.size)}</span></div>
    <p>${esc(m.summary)}</p>
    <div class="meta"><div class="author">${icon('user')}<div class="credits">${m.portedBy?
    '<span>原作者：'+esc(m.author)+'</span><span class="porter">移植者：'+esc(m.portedBy)+'</span>':
    '<span>'+esc(m.author)+'</span>'}</div></div>
    <a class="button download" aria-label="下载 ${esc(m.title)} ZIP" download href="${packageHref(m)}">${icon('down')}下载 ZIP</a></div></div></article>`).join('')
  if(!list.length){
    $('cards').innerHTML='<div class="notice">'+(savedOnly&&!selected.length?'这里还没有收藏。点击封面上的心形即可收藏。':'没有找到匹配的 MOD。')+' <button id="reset">查看全部</button></div>'
    $('reset').onclick=reset
  }
}
$('filters').onclick=e=>{const btn=e.target.closest('button');if(btn){category=btn.dataset.group;render();document.querySelector('#filters [aria-pressed=true]')?.focus({preventScroll:true})}}
$('cards').onclick=e=>{const btn=e.target.closest('[data-fav]');if(btn)favorite(btn.dataset.fav)}
$('q').oninput=render
$('order').onchange=render
function detail(m){
  const deps=m.requires.map(k=>'<a href="#mod/'+esc(k)+'">'+esc(k)+'</a>').join('、')||'无需其他 MOD'
  const url=m.issue?repo+'/issues/'+m.issue:repo+'/tree/main/examples/'+m.id
  const photo=photoFor(m)
  $('info').innerHTML=`
    <div class="chips"><span class="chip">${esc(m.category)}</span><span class="version">v${esc(m.version)}</span></div>
    <h2>${esc(m.title)}</h2>
    <div class="detail-columns">
     <div>
      ${photo?'<a class="shot-link" href="'+photo+'" target="_blank" rel="noopener" aria-label="查看完整实机截图"><img class="poster" src="'+photo+'" alt="'+esc(m.title)+'实机截图"><span>查看实机大图 ↗</span></a>':''}
      <p>${esc(m.summary)}</p>
     </div>
     <div><dl><dt>${m.portedBy?'原作者':'作者'}</dt><dd>${esc(m.author)}${m.portedBy&&m.sourceUrl?' · <a href="'+esc(m.sourceUrl)+'" target="_blank" rel="noopener noreferrer">原作'+(m.originalVersion?' v'+esc(m.originalVersion):'')+'</a>':''}</dd>
    ${m.portedBy?'<dt>移植者</dt><dd>'+esc(m.portedBy)+'</dd>':''}
    <dt>${m.portedBy?'移植版本':'项目'}</dt><dd><a href="${url}" target="_blank" rel="noopener">${m.issue?'查看投稿':m.portedBy?'使用说明与源码':'查看源码'}</a></dd>
    ${m.apiVersion===1?'<dt>插件接口</dt><dd><a href="develop/#api">API v1</a> · 需要 RoadLoader 1.3.0 或更新版本</dd>':''}<dt>MOD ID</dt><dd><code>${m.id}</code></dd><dt>发布时间</dt><dd>${esc(m.date)}</dd><dt>依赖</dt><dd>${deps}</dd>
    <dt>适用版本</dt><dd>new-test · Godot 4.8</dd><dt>文件大小</dt><dd>${size(m.size)}</dd></dl>
    <div class="hash"><code>SHA-256 &nbsp; ${m.sha256}</code><button id="copy" aria-label="复制校验值">${icon('copy')}</button></div>
     </div>
    </div>
    <p class="warning">${m.portedBy&&m.id.startsWith('road.')?'非官方玩法移植，仅供单机使用，功能与旧版有差异。':''}${m.id==='road.fps'?'此 MOD 已随加载器附送。':''}可在启动器的「在线仓库」直接安装，或下载 ZIP 拖入「我的 MOD」。仅启用信任的脚本。</p>
    <div class="bottom"><a class="button hot" href="${packageHref(m)}" download>${icon('down')}下载 ZIP</a>
    <a href="#guide" class="subtle">安装指南</a><button id="share" class="subtle">复制链接</button></div>`
  for(const [element,value] of [['copy',m.sha256],['share',location.href]]){
    $(element).onclick=async()=>{
      try{await navigator.clipboard.writeText(value);$(element).innerHTML=element==='copy'?icon('check'):'已复制'}
      catch{window.prompt('请手动复制',value)}
    }
  }
}
function route(){
  const key=location.hash.slice(1)
  const match=key.startsWith('mod/')?items.find(m=>m.id===key.slice(4)):null
  const dlg=key==='guide'||key==='upload'?$(key):match?$('detail'):null
  document.querySelectorAll('dialog[open]').forEach(d=>{if(d!==dlg)d.close()})
  if(match)detail(match)
  if(dlg){if(!dlg.open)dlg.showModal();dlg.scrollTop=0;return}
  if(key.startsWith('mod/') && ready && !failed)toast('该 MOD 已下架或链接无效')
  if(key==='saved'||key==='browse'||!key){
    const changed=savedOnly!==(key==='saved')
    savedOnly=key==='saved'
    if(changed){category='全部';$('q').value=''}
    document.querySelector('nav a').classList.toggle('current',!savedOnly)
    $('favorites').classList.toggle('current',savedOnly)
    render()
  }
}
function closeModal(){
  document.querySelectorAll('dialog[open]').forEach(d=>d.close())
  history.replaceState(null,'',location.pathname+location.search+(savedOnly?'#saved':''))
}
for(const dlg of document.querySelectorAll('dialog')){
  dlg.querySelector('.close').onclick=closeModal
  dlg.oncancel=e=>{e.preventDefault();closeModal()}
  dlg.onclick=e=>{if(e.target===dlg)closeModal()}
}
window.addEventListener('hashchange',route)
async function load(){
  try{
    const response=await fetch('./catalog-v2.json',{cache:'no-cache'})
    if(!response.ok)throw Error('HTTP '+response.status)
    const data=await response.json()
    if(!Array.isArray(data)||data.some(m=>!validPackage(m)||!(m.apiVersion===undefined||m.apiVersion===1)||!validCredits(m)||!/^[a-z0-9][a-z0-9._-]{0,63}$/.test(m.id)||!/^\d+\.\d+\.\d+$/.test(m.version)||m.file!==m.id+'-'+m.version+'.zip'||!/^[a-z0-9_-]+$/.test(m.cover)||!/^[a-f0-9]{64}$/.test(m.sha256)||!Array.isArray(m.requires)||(m.issue!==null&&!Number.isInteger(m.issue))))throw Error('Invalid catalog')
    items=data;failed=false
  }catch{failed=true}
  ready=true;render();route()
}
let reading,needsLink=false
function configureDelivery(file){
  needsLink=file.size>ISSUE_LIMIT
  const link=$('releaseUrl')
  link.value='';link.required=needsLink;link.disabled=!needsLink
  link.setCustomValidity?.('')
  $('delivery').hidden=!needsLink
  $('linkCheck').textContent=''
  $('bigTitle').textContent=size(file.size)+' · 大文件投稿'
  $('submitLabel').textContent=needsLink?'前往 GitHub 链接投稿':'前往 GitHub 附件投稿'
  $('submitTip').textContent=needsLink?'下载链接和校验值将写入公开投稿单。无需再次上传 ZIP。':'每份投稿只附一个 ZIP，保留校验值和授权声明。请等附件上传完再点 Create。'
}
function checkRelease(){
  const link=$('releaseUrl')
  const ok=!needsLink||releaseZip(link.value.trim())
  const msg=ok?'':'请粘贴 github.com 上带 /releases/download/ 的 ZIP 直链，不能使用发布页地址、临时链接或网盘链接。'
  link.setCustomValidity?.(msg)
  $('linkCheck').className=ok?'':'error'
  $('linkCheck').textContent=msg||(needsLink?'链接格式正确。审核时会下载并比对 SHA-256。':'')
  return ok
}
$('releaseUrl').oninput=()=>{$('backup').hidden=true;checkRelease()}
async function prepare(file){
  if(!file)return
  const token=++request
  reading?.abort()
  reading=new AbortController()
  configureDelivery(file)
  mod=null;$('backup').hidden=true;$('submission').hidden=true;$('confirm').checked=false
  $('fileName').textContent=file.name
  $('validation').className='';$('validation').textContent='正在本机检查文件…'
  try{
    const result=await checkZip(file,{signal:reading.signal,progress:n=>{
      if(token===request)$('validation').textContent='正在本机检查 '+size(file.size)+' 的 ZIP… '+n+'%'
    }})
    if(token!==request)return
    const prev=items.find(m=>m.id===result.id)
    if(prev && result.version.localeCompare(prev.version,'en',{numeric:true})<=0)throw Error('已收录 v'+prev.version+'，更新请提高版本号，首次投稿请换一个 ID。')
    if(!prev && result.id.startsWith('road.'))throw Error('road. 为项目保留前缀，请使用自己的命名空间。')
    if(prev?.portedBy&&['author','portedBy','sourceUrl'].some(k=>prev[k]!==result[k]))throw Error('请保留原作者、移植者和原作链接。')
    mod=result
    $('validation').textContent='格式检查通过，尚未上传。'+mod.name+' · '+mod.id+' · v'+mod.version+(mod.apiVersion===1?' · API v1':'')+(mod.portedBy?' · 原作者：'+mod.author+' · 移植者：'+mod.portedBy:'')
    $('submission').hidden=false
    $('description').value=prev?.summary||''
    $('group').value=prev?.category||'其他'
  }catch(err){
    if(token!==request)return
    $('validation').className='error'
    $('validation').textContent=err instanceof RangeError||err instanceof TypeError?'读取失败，请使用新版浏览器和普通 UTF-8 ZIP。':err.message
  }
}
$('file').onchange=e=>prepare(e.target.files[0])
for(const action of ['dragover','dragleave','drop']){
  $('drop').addEventListener(action,e=>{
    e.preventDefault()
    $('drop').classList.toggle('drag',action==='dragover')
    if(action==='drop')prepare(e.dataTransfer.files[0])
  })
}
$('submission').onsubmit=e=>{
  e.preventDefault()
  if(!mod||!$('confirm').checked)return
  const desc=$('description').value.trim().replace(/\s+/g,' ')
  if(!desc){$('description').value='';$('description').reportValidity();return}
  if(!checkRelease()){$('releaseUrl').reportValidity?.();return}
  const {title,body}=submissionDraft(mod,$('group').value,desc,needsLink?$('releaseUrl').value.trim():'')
  $('backup').hidden=false
  $('body').value=body
  $('again').onclick=()=>window.open(repo+'/issues/new?title='+encodeURIComponent(title),'_blank','noopener,noreferrer')
  const url=repo+'/issues/new?'+new URLSearchParams({title,body}).toString().replaceAll('+','%20')
  window.open(url,'_blank','noopener,noreferrer')
}
route();load()
