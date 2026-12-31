import {checkZip,validCredits,MAX_ZIP,licenseFor} from './check.js?v=mitnc1'
import {submissionDraft,ISSUE_LIMIT,releaseZip} from './submission.js?v=mitnc1'
const $=id=>document.getElementById(id)
const owner=$('licenseOwner')
owner.oninput=()=>owner.setCustomValidity('')
$('licenseSave').onclick=()=>{
  let license
  try{license=licenseFor(owner.value.trim())}
  catch(error){owner.setCustomValidity(error.message);owner.reportValidity();return}
  const link=document.createElement('a')
  link.href=URL.createObjectURL(new Blob([license],{type:'text/plain;charset=utf-8'}))
  link.download='LICENSE'
  link.click()
  setTimeout(()=>URL.revokeObjectURL(link.href),30000)
}
const repo='https://github.com/dengjunhe/RoadLoaderHub'
const packageHref=m=>m.releaseTag?repo+'/releases/download/'+m.releaseTag+'/'+m.file:'files/'+m.file
function validPackage(m){
  if(!Number.isInteger(m.size)||m.size<1||m.size>MAX_ZIP)return false
  if(m.releaseTag===undefined)return m.size<=8*1024*1024
  return Number.isSafeInteger(m.issue)&&m.issue>0&&m.releaseTag==='mods-'+Math.ceil(m.issue/100)
}
const validID=id=>typeof id==='string'&&/^[a-z0-9][a-z0-9._-]{0,63}$/.test(id)
function validEntry(m){
  return m&&validPackage(m)&&validCredits(m)&&validID(m.id)
    &&['title','category','author','summary','date'].every(k=>typeof m[k]==='string')
    &&(m.apiVersion===undefined||m.apiVersion===1)
    &&/^\d+\.\d+\.\d+$/.test(m.version)&&m.file===m.id+'-'+m.version+'.zip'
    &&/^[a-z0-9_-]+$/.test(m.cover)&&/^[a-f0-9]{64}$/.test(m.sha256)
    &&Array.isArray(m.requires)&&m.requires.every(validID)
    &&(m.issue===null||Number.isSafeInteger(m.issue))
}
const esc=s=>String(s).replace(/[<>&"']/g,c=>({'<':'&lt;','>':'&gt;','&':'&amp;','"':'&quot;',"'":'&#39;'}[c]))
const icon=id=>'<svg aria-hidden="true"><use href="#'+id+'"/></svg>'
const size=n=>n<1024?n+' B':n<1048576?(n/1024).toFixed(1)+' KiB':(n/1048576).toFixed(1)+' MiB'
let items=[],category='全部',savedOnly=false,failed=false,ready=false,mod=null,request=0
const favoritesKey='rl-favorites'
const viewKey='rl-hub-view'
const readSetting=key=>{
  try{return localStorage.getItem(key)}catch{return null}
}
function savedMods(){
  try{
    const data=JSON.parse(readSetting(favoritesKey))
    if(Array.isArray(data))return new Set(data.filter(id=>typeof id==='string'))
  }catch{}
  return new Set()
}
let likes=savedMods()
let timer
function toast(message){
  clearTimeout(timer)
  $('toast').textContent=message
  $('toast').hidden=false
  timer=setTimeout(()=>{$('toast').hidden=true},2500)
}
function favoriteButton(m,withText=false){
  const active=likes.has(m.id)
  const name=active?'取消收藏':'收藏'
  return `<button class="fav" data-fav="${m.id}" data-title="${esc(m.title)}" title="${name}" aria-label="${name} ${esc(m.title)}" aria-pressed="${active}">${icon('heart')}${withText?'<span>'+(active?'已收藏':'收藏')+'</span>':''}</button>`
}
function refreshFavorites(){
  if(savedOnly)render()
  for(const btn of document.querySelectorAll('[data-fav]')){
    const active=likes.has(btn.dataset.fav)
    btn.title=active?'取消收藏':'收藏'
    btn.setAttribute('aria-pressed',String(active))
    btn.setAttribute('aria-label',btn.title+' '+btn.dataset.title)
    const label=btn.querySelector('span')
    if(label)label.textContent=active?'已收藏':'收藏'
  }
}
function favorite(id){
  if(likes.has(id))likes.delete(id);else likes.add(id)
  try{
    localStorage.setItem(favoritesKey,JSON.stringify([...likes]))
    if(!$('detail').open)toast(likes.has(id)?'已收藏到本浏览器':'已取消收藏')
  }catch{
    if($('detail').open)$('storage-notice').hidden=false
    else toast('浏览器未允许保存，仅本次有效')
  }
  refreshFavorites()
}
window.addEventListener('storage',e=>{
  if(e.key===favoritesKey||e.key===null){likes=savedMods();refreshFavorites()}
})
function setView(view){
  $('cards').dataset.view=view
  for(const button of document.querySelectorAll('#views button')){
    button.setAttribute('aria-pressed',String(button.dataset.view===view))
  }
}
setView(readSetting(viewKey)==='list'?'list':'grid')
$('views').onclick=e=>{
  const button=e.target.closest('[data-view]')
  if(!button)return
  setView(button.dataset.view)
  try{localStorage.setItem(viewKey,button.dataset.view)}catch{}
}
function reset(){
  category='全部'
  $('q').value=''
  render()
}
$('reset').onclick=()=>{reset();$('q').focus({preventScroll:true})}

// Only use reviewed in-game captures. Hints are optional and independent of the category.
function photoFor(m){
  return typeof m.screenshot==='string'&&/^[0-9a-f]{64}$/.test(m.screenshot)?'screenshots/'+m.screenshot+'.jpg':null
}
function coverFor(m){
  const photo=photoFor(m)
  if(!photo)return '<span class="no-shot">暂无实机截图</span>'
  const label=m.caption?'<b>'+esc(m.caption)+'</b>':''
  const key=m.hotkey?'<kbd>'+esc(m.hotkey)+'</kbd>':''
  return '<img loading="lazy" src="'+photo+'" alt="'+esc(m.title)+'实机截图" width="960" height="540">'+
    (label||key?'<span class="caption">'+label+key+'</span>':'')
}
window.addEventListener('error',e=>{
  const img=e.target
  if(img.tagName!=='IMG')return
  const tile=img.closest('.cover')
  if(tile)tile.innerHTML='<span class="no-shot">实机图暂时无法显示</span>'
  if(img.closest('.shot-link'))img.closest('.shot-link').hidden=true
},true)
function card(m){
  const name=esc(m.title)
  const credits=m.portedBy?
    '<span>原作者：'+esc(m.author)+'</span><span class="porter">移植者：'+esc(m.portedBy)+'</span>':
    '<span>'+esc(m.author)+'</span>'
  return `<article class="card">
    <a class="cover" href="#mod/${m.id}" aria-label="查看 ${name} 详情">${coverFor(m)}</a>
    <div class="pad">
      <div class="headline">
        <h3><a class="title" href="#mod/${m.id}" title="${name}">${name}</a></h3>
        ${favoriteButton(m)}
      </div>
      <div class="subline"><span>${esc(m.category)}</span><span class="version">v${esc(m.version)}</span><span>${size(m.size)}</span><time>${esc(m.date)}</time></div>
      <p>${esc(m.summary)}</p>
      <div class="meta">
        <div class="author">${icon('user')}<div class="credits">${credits}</div></div>
        <a class="button download" aria-label="下载 ${name} ZIP" download href="${packageHref(m)}">${icon('down')}下载 ZIP</a>
      </div>
    </div>
  </article>`
}
function render(){
  if(!ready)return
  const cards=$('cards')
  cards.setAttribute('aria-busy','false')
  if(failed){
    cards.innerHTML='<div class="notice">目录暂时无法读取。<button id="retry">重新加载</button> 或 <a href="'+repo+'/tree/main/docs/files">打开 GitHub 文件目录</a></div>'
    $('retry').onclick=load
    return
  }
  const selected=savedOnly?items.filter(m=>likes.has(m.id)):items
  const categories=['全部',...new Set(selected.map(m=>m.category))]
  if(!categories.includes(category))category='全部'
  $('filters').innerHTML=categories.map(c=>
    '<button aria-pressed="'+(c===category)+'" data-group="'+esc(c)+'">'+
    (c==='全部'?(savedOnly?'我的收藏':'全部')+' <span>'+selected.length+'</span>':esc(c))+'</button>'
  ).join('')
  const q=$('q').value.trim().toLowerCase()
  const words=q.split(/\s+/)
  const list=selected.filter(m=>{
    if(category!=='全部'&&category!==m.category)return false
    if(!q)return true
    const text=[m.title,m.id,m.summary,m.author,m.portedBy,m.category,m.login,m.caption,m.hotkey].join(' ').toLowerCase()
    return words.every(word=>text.includes(word))
  })
  const order=$('order').value
  list.sort((a,b)=>order==='size'?a.size-b.size:order==='title'?a.title.localeCompare(b.title,'zh-CN'):
    b.date.localeCompare(a.date)||(b.issue||0)-(a.issue||0))
  $('match').hidden=!q&&category==='全部'
  $('result').textContent='找到 '+list.length+' 个 MOD'
  if(list.length){cards.innerHTML=list.map(card).join('');return}
  const message=savedOnly&&!selected.length?
    '还没有收藏。点击 MOD 旁的心形，收藏会保存在本浏览器。 <a href="#browse">浏览 MOD</a>':
    '没有匹配的 MOD，请换个关键词或分类。'
  cards.innerHTML='<div class="notice">'+message+'</div>'
}
$('filters').onclick=e=>{
  const btn=e.target.closest('[data-group]')
  if(!btn)return
  category=btn.dataset.group
  render()
  document.querySelector('#filters [aria-pressed=true]')?.focus({preventScroll:true})
}
$('cards').onclick=e=>{
  const btn=e.target.closest('[data-fav]')
  if(!btn)return
  const index=[...document.querySelectorAll('#cards [data-fav]')].indexOf(btn)
  favorite(btn.dataset.fav)
  if(savedOnly){
    const left=document.querySelectorAll('#cards [data-fav]')
    const next=left[Math.min(index,left.length-1)]||$('q')
    next.focus({preventScroll:true})
  }
}
$('q').oninput=render
$('order').onchange=render
window.addEventListener('keydown',e=>{
  if(e.defaultPrevented||e.isComposing||e.altKey||document.querySelector('dialog[open]'))return
  if(e.target===$('q')&&e.key==='Escape'){
    e.preventDefault()
    if($('q').value){$('q').value='';render()}else $('q').blur()
    return
  }
  const command=e.ctrlKey||e.metaKey
  if(command?e.key.toLowerCase()==='k':e.key==='/'&&e.target!==$('q')){
    e.preventDefault()
    $('q').focus()
    $('q').select()
  }
})
async function copyText(button,value){
  try{
    await navigator.clipboard.writeText(value)
    if(!button.isConnected)return
    const old=button.innerHTML
    button.disabled=true
    button.innerHTML=button.id==='copy'?icon('check'):'已复制'
    setTimeout(()=>{button.innerHTML=old;button.disabled=false},1800)
  }catch{window.prompt('请手动复制',value)}
}
function detail(m){
  const deps=m.requires.map(k=>'<a href="#mod/'+esc(k)+'">'+esc(k)+'</a>').join('、')||'无'
  const url=m.issue?repo+'/issues/'+m.issue:repo+'/tree/main/examples/'+m.id
  const photo=photoFor(m)
  const shot=photo?`<a class="shot-link" href="${photo}" id="show-shot" aria-label="放大实机截图">
    <img class="poster" src="${photo}" alt="${esc(m.title)}实机截图"><span>${icon('expand')}放大</span>
  </a>`:''
  const hint=m.hotkey||m.caption?`<div class="hint">${m.hotkey?'<kbd>'+esc(m.hotkey)+'</kbd>':''}${esc(m.caption||'')}</div>`:''
  $('info').innerHTML=`
    <h2 id="mod-title">${esc(m.title)}</h2>
    <div class="subline"><span>${esc(m.category)}</span><span class="version">v${esc(m.version)}</span><span>${size(m.size)}</span><time>${esc(m.date)}</time></div>
    <div class="detail-columns">
      <div>${shot}${hint}<p>${esc(m.summary)}</p></div>
      <div>
        <dl>
          <dt>${m.portedBy?'原作者':'作者'}</dt><dd>${esc(m.author)}${m.portedBy&&m.sourceUrl?' · <a href="'+esc(m.sourceUrl)+'" target="_blank" rel="noopener noreferrer">原作'+(m.originalVersion?' v'+esc(m.originalVersion):'')+'</a>':''}</dd>
          ${m.portedBy?'<dt>移植者</dt><dd>'+esc(m.portedBy)+'</dd>':''}
          <dt>${m.portedBy?'移植版本':'项目'}</dt><dd><a href="${url}" target="_blank" rel="noopener">${m.issue?'查看投稿':m.portedBy?'使用说明与源码':'查看源码'}</a></dd>
          <dt>MOD ID</dt><dd><code>${m.id}</code></dd>
          <dt>依赖</dt><dd>${deps}</dd>
          <dt>适用版本</dt><dd>new-test · Godot 4.8</dd>
          ${m.apiVersion===1?'<dt>插件接口</dt><dd><a href="develop/#api">API v1</a> · RoadLoader 1.3.0 及以上</dd>':''}
        </dl>
        <div class="hash"><code>SHA-256 &nbsp; ${m.sha256}</code><button id="copy" title="复制 SHA-256" aria-label="复制校验值">${icon('copy-icon')}</button></div>
      </div>
    </div>
    <p class="warning">${m.portedBy&&m.id.startsWith('road.')?'非官方玩法移植，仅供单机使用，功能与旧版有差异。':''}${m.id==='road.fps'?'此 MOD 已随加载器附送。':''}把 ZIP 拖入启动器的「我的 MOD」，也可以从「在线仓库」安装。仅启用可信脚本。</p>
    <div class="bottom">
      <a class="button hot" href="${packageHref(m)}" download>${icon('down')}下载 ZIP</a>
      ${favoriteButton(m,true)}
      <button id="share" class="subtle">${icon('link')}复制链接</button>
      <a href="#guide" class="subtle">安装指南</a>
    </div>
    <p id="storage-notice" class="small" role="status" hidden>浏览器未允许保存，收藏仅本次有效。</p>`
  $('copy').onclick=e=>copyText(e.currentTarget,m.sha256)
  $('share').onclick=e=>copyText(e.currentTarget,location.href)
  if(photo)$('show-shot').onclick=e=>{
    if(e.ctrlKey||e.shiftKey||e.metaKey||e.altKey)return
    e.preventDefault()
    $('full-shot').src=photo
    $('full-shot').alt=m.title+'实机截图'
    $('shot-name').textContent=m.title
    $('original').href=photo
    $('viewer').showModal()
  }
}
$('info').onclick=e=>{
  const button=e.target.closest('[data-fav]')
  if(button)favorite(button.dataset.fav)
}
function route(){
  const key=location.hash.slice(1)
  const match=key.startsWith('mod/')?items.find(m=>m.id===key.slice(4)):null
  const dlg=key==='guide'||key==='upload'?$(key):match?$('detail'):null
  for(const d of document.querySelectorAll('dialog[open]'))if(d!==dlg)d.close()
  if(match)detail(match)
  if(dlg){
    if(!dlg.open)dlg.showModal()
    dlg.scrollTop=0
    return
  }
  if(key.startsWith('mod/')&&ready&&!failed)toast('该 MOD 已下架或链接无效')
  if(key==='saved'||key==='browse'||!key){
    const changed=savedOnly!==(key==='saved')
    savedOnly=key==='saved'
    for(const link of [$('all-mods'),$('favorites')]){
      const active=(link===$('favorites'))===savedOnly
      link.classList.toggle('current',active)
      if(active)link.setAttribute('aria-current','page')
      else link.removeAttribute('aria-current')
    }
    if(changed)reset()
  }
}
function closeModal(dlg){
  dlg.close()
  if(dlg!==$('viewer'))history.replaceState(null,'',location.pathname+location.search+(savedOnly?'#saved':''))
}
for(const dlg of document.querySelectorAll('dialog')){
  dlg.querySelector('.close').onclick=()=>closeModal(dlg)
  dlg.oncancel=e=>{e.preventDefault();closeModal(dlg)}
  dlg.onclick=e=>{if(e.target===dlg)closeModal(dlg)}
}
window.addEventListener('hashchange',route)
async function load(){
  $('cards').setAttribute('aria-busy','true')
  if(failed)$('cards').textContent='正在重新读取仓库…'
  try{
    const response=await fetch('./catalog-v2.json',{cache:'no-cache'})
    if(!response.ok)throw Error('HTTP '+response.status)
    const data=await response.json()
    if(!Array.isArray(data)||!data.every(validEntry))throw Error('Invalid catalog')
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
  $('fileTip').hidden=false
  $('validation').className='';$('validation').textContent='正在本机检查文件…'
  try{
    const result=await checkZip(file,{requireLicense:true,signal:reading.signal,progress:n=>{
      if(token===request)$('validation').textContent='正在本机检查 '+size(file.size)+' 的 ZIP… '+n+'%'
    }})
    if(token!==request)return
    const prev=items.find(m=>m.id===result.id)
    if(prev && result.version.localeCompare(prev.version,'en',{numeric:true})<=0)throw Error('已收录 v'+prev.version+'，更新请提高版本号，首次投稿请换一个 ID。')
    if(!prev && result.id.startsWith('road.'))throw Error('road. 为项目保留前缀，请使用自己的命名空间。')
    if(prev?.portedBy&&['author','portedBy','sourceUrl'].some(k=>prev[k]!==result[k]))throw Error('请保留原作者、移植者和原作链接。')
    mod=result
    $('validation').textContent='格式和 MITNC-1.0 文本检查通过，尚未上传。'+mod.name+' · '+mod.id+' · v'+mod.version+(mod.apiVersion===1?' · API v1':'')+(mod.portedBy?' · 原作者：'+mod.author+' · 移植者：'+mod.portedBy:'')
    $('submission').hidden=false
    $('fileTip').hidden=true
    $('description').value=prev?.summary||''
    $('group').value=prev?.category||'其他'
  }catch(err){
    if(token!==request)return
    $('validation').className='error'
    $('validation').textContent=err instanceof RangeError||err instanceof TypeError?'读取失败，请使用新版浏览器和普通 UTF-8 ZIP。':err.message
  }
}
$('file').onchange=e=>{
  const file=e.target.files[0]
  e.target.value=''
  return prepare(file)
}
$('copy-draft').onclick=e=>copyText(e.currentTarget,$('body').value)
$('submission').oninput=()=>{$('backup').hidden=true}
for(const action of ['dragover','drop']){
  window.addEventListener(action,e=>{
    if($('upload').open&&e.dataTransfer.types.includes('Files'))e.preventDefault()
  })
}
for(const action of ['dragover','dragleave','drop']){
  $('drop').addEventListener(action,e=>{
    e.preventDefault()
    $('drop').classList.toggle('drag',action==='dragover')
    if(action==='drop'){
      if(e.dataTransfer.files.length>1){
        ++request
        reading?.abort()
        mod=null
        $('submission').hidden=true
        $('fileName').textContent='拖入 ZIP，或点击选择文件'
        $('fileTip').hidden=false
        $('validation').className='error'
        $('validation').textContent='一次只能检查一个 ZIP，请单独拖入。'
      }else prepare(e.dataTransfer.files[0])
    }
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
