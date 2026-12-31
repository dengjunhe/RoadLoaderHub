'use strict'
;(() => {
  const $ = id => document.getElementById(id)
  const {templates,create,zip} = globalThis.RoadSDK
  const editor=$('editor'), tabs=Array.from(document.querySelectorAll('[data-t]'))
  const drafts=templates.map(t=>({id:'demo.'+t.key,name:t.name,author:'Player',version:'1.0.0',code:t.code}))
  let index=0, json=false, files=null
  const inputs={id:$('modID'),name:$('modName'),author:$('author'),version:$('version')}
  const current=()=>drafts[index]
  function message(s,state=''){
    $('status').textContent=s
    $('status').className=state
  }
  function validate(){
    try{
      files=create(templates[index],current())
      $("licenseText").textContent=files.LICENSE
      $('build').disabled=false
      message(current().author==='Player'||current().id.startsWith('demo.')?'可直接测试。投稿前请换成自己的 ID 和署名。':current().author.toLowerCase()==='dengjunhe'?'Dengjunhe 是项目保留署名，请仅在有权使用时填写。':'将生成 '+current().id+'-'+current().version+'.zip')
    }catch(error){
      $("licenseText").textContent=error.message
      files=null
      $('build').disabled=true
      message(error.message,'error')
    }
  }
  // The editable surface remains a native textarea. Render untrusted code only as text.
  const paint=$('paint')
  const tokens=/(#[^\n]*|"(?:[^"\\\n]|\\.)*"|'(?:[^'\\\n]|\\.)*'|\b(?:extends|var|if|else|elif|func|return|or|and|not|in|is|for|const|true|false|null|void)\b|\b(?:Node|CanvasLayer|Node3D|String|Vector2|Vector3|Color|Control|Label|float|int|bool)\b|\b(?:KEY|TYPE)_[A-Z0-9_]+\b|\b\d+(?:\.\d+)?\b|\b[A-Za-z_]\w*(?=\())/g
  function follow(){
    $('numbers').scrollTop=editor.scrollTop
    paint.scrollTop=editor.scrollTop
    paint.scrollLeft=editor.scrollLeft
  }
  function highlight(){
    editor.classList.remove('colored')
    paint.replaceChildren()
    const text=editor.value
    if(!text||text.length>32768)return
    let pos=0
    const spans=document.createDocumentFragment()
    for(const match of text.matchAll(tokens)){
      const token=match[0]
      if(match.index>pos)spans.append(document.createTextNode(text.slice(pos,match.index)))
      const span=document.createElement('span')
      pos=match.index+token.length
      span.className=token[0]==='#'?'comment':/^["']/.test(token)?'str':/^\d|^KEY_|^TYPE_/.test(token)?'num':text[pos]==='('?'fn':/^[A-Z]/.test(token)?'cls':'kw'
      span.textContent=token
      spans.appendChild(span)
    }
    spans.append(document.createTextNode(text.slice(pos)+'\n'))
    paint.replaceChildren(spans)
    editor.classList.add('colored')
    follow()
  }
  function numbers(){
    const n=editor.value.split('\n').length
    if($('numbers').dataset.n!==String(n)){
      $('numbers').textContent=Array.from({length:n},(_,i)=>i+1).join('\n')
      $('numbers').dataset.n=String(n)
    }
    highlight()
    $('length').textContent=n+' 行  ·  UTF-8'
  }
  function display(){
    editor.value=json?(files?files['mod.json']:'请先修正表单或脚本中的提示项。'):current().code
    editor.readOnly=json
    editor.setAttribute('aria-label',json?'mod.json 自动生成的清单':'main.gd 入口脚本')
    $('mainTab').setAttribute('aria-pressed',String(!json))
    $('jsonTab').setAttribute('aria-pressed',String(json))
    $('reset').disabled=json||current().code===templates[index].code
    $('copyCode').disabled=json&&!files
    $('mode').textContent=json?'JSON · 由表单生成':'GDScript · 可编辑'
    editor.scrollTop=0
    editor.scrollLeft=0
    numbers()
  }
  function select(i){
    index=i
    json=false
    const t=templates[i]
    for(const [k,input] of Object.entries(inputs))input.value=current()[k]
    tabs.forEach((b,j)=>b.setAttribute('aria-pressed',String(i===j)))
    $('about').textContent=t.about
    $('testText').textContent=current().code===t.code?t.test:'脚本已经修改。请在单机世界测试改动，按 F8 核对日志。'
    validate()
    display()
  }
  for(const [k,input] of Object.entries(inputs)){
    input.addEventListener('input',()=>{
      current()[k]=input.value
      validate()
      if(json)display()
    })
  }
  tabs.forEach((b,i)=>b.addEventListener('click',()=>select(i)))
  $('mainTab').addEventListener('click',()=>{if(json){json=false;display()}})
  $('jsonTab').addEventListener('click',()=>{if(!json){json=true;display()}})
  $('reset').addEventListener('click',()=>{
    if(json||!window.confirm('还原本模板的 main.gd？只会替换当前编辑器中的脚本。'))return
    current().code=templates[index].code
    $('testText').textContent=templates[index].test
    validate()
    display()
  })
  editor.addEventListener('scroll',follow)
  editor.addEventListener('input',()=>{
    if(json)return
    current().code=editor.value
    $('reset').disabled=current().code===templates[index].code
    $('testText').textContent=$('reset').disabled?templates[index].test:'脚本已经修改。请在单机世界测试改动，按 F8 核对日志。'
    validate()
    numbers()
  })
  editor.addEventListener('keydown',event=>{
    if(json||event.isComposing||event.defaultPrevented||event.ctrlKey||event.metaKey||event.altKey)return
    if(event.key==='Enter'){
      const line=editor.value.slice(0,editor.selectionStart).split('\n').pop()
      const indent=(line.match(/^[\t ]*/)||[''])[0]+(line.trimEnd().endsWith(':')?'    ':'')
      if(indent){
        event.preventDefault()
        editor.setRangeText('\n'+indent,editor.selectionStart,editor.selectionEnd,'end')
        editor.dispatchEvent(new Event('input'))
      }
    }
  })
  $('copyCode').addEventListener('click',async()=>{
    const name=json?'mod.json':'main.gd'
    try{
      await navigator.clipboard.writeText(editor.value)
    }catch{
      editor.focus()
      editor.select()
      if(!document.execCommand('copy')){message('代码已选中，请按 Ctrl+C 复制。');return}
    }
    message('已复制 '+name+'。','ok')
  })
  $('build').addEventListener('click',()=>{
    validate()
    if(!files)return
    const filename=current().id+'-'+current().version+'.zip'
    const url=URL.createObjectURL(new Blob([zip(files)],{type:'application/zip'}))
    const a=document.createElement('a')
    a.href=url
    a.download=filename
    document.body.appendChild(a)
    a.click()
    a.remove()
    setTimeout(()=>URL.revokeObjectURL(url),30000)
    message('已生成 '+filename+'。请导入管理器，在游戏中验证脚本。','ok')
  })
  function mark(){
    const y=window.scrollY+126
    const links=Array.from(document.querySelectorAll('nav a'))
    const active=links.filter(a=>$(a.hash.slice(1)).offsetTop<=y).pop()||links[0]
    for(const a of links){
      if(a===active)a.setAttribute('aria-current','location')
      else a.removeAttribute('aria-current')
    }
  }
  window.addEventListener('scroll',mark,{passive:true})
  select(0)
  mark()
})()
