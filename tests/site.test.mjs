import {test} from 'node:test'
import {createHash} from 'node:crypto'
import assert from 'node:assert/strict'
import {readFileSync} from 'node:fs'
import {execFileSync} from 'node:child_process'
import {licenseFor,checkZip,validCredits,MAX_ZIP,MAX_EXPANDED} from '../docs/check.js'
const files=name=>readFileSync(new URL('../docs/'+name,import.meta.url))
import {submissionDraft,releaseZip,ISSUE_LIMIT} from '../docs/submission.js'
const mods=JSON.parse(files('catalog-v2.json'))
const mock=extra=>new File([execFileSync(process.platform==='win32'?'python':'python3',['-c',
  'import sys;sys.path.insert(0,"tools");import hub,json;sys.stdout.buffer.write(hub.archive({"main.gd":b"extends Node","mod.json":json.dumps(dict(id="test.one",version="1.0.0",name="Test",author="Player")).encode()'+extra+'}))'])],'test.zip')
test('MITNC is mandatory on submission and the generator matches LICENSE',async()=>{
 const original=files('../LICENSE').toString().replace(/\r\n/g,'\n')
 assert.equal(licenseFor('Dengjunhe',2026),original)
 assert.throws(()=>licenseFor('[Your Name]'))
 assert.ok(licenseFor('夏天 $&').includes(' 夏天 $&\n'))
 const options={requireLicense:true}
 for(const extra of ['',',"LICENSE":b"MITNC-1.0"',',"nested/LICENSE":hub.MITNC_TEXT.encode()',',"LICENSE":hub.MITNC_TEXT.encode(),"LICENSE.txt":hub.MITNC_TEXT.encode()']){
   await assert.rejects(checkZip(mock(extra),options),/MITNC/)
 }
 assert.equal((await checkZip(mock(',"License.txt":hub.MITNC_TEXT.encode("utf-8-sig")'),options)).id,'test.one')
})
test('Catalog, hashes and archive compatibility',async()=>{
 for(const m of mods){
   if(m.releaseTag){
     assert.equal(m.releaseTag,'mods-'+Math.ceil(m.issue/100))
     assert.ok(m.size>8*1024*1024&&m.size<=MAX_ZIP)
     assert.ok(files('assets/'+m.cover+'.webp').length)
     continue
   }
   const file=new File([files('files/'+m.file)],m.file)
   const data=await checkZip(file)
   assert.equal(data.hash,m.sha256)
   assert.equal(data.id,m.id)
   assert.equal(data.version,m.version)
   for(const key of ['author','portedBy','sourceUrl','originalVersion'])assert.equal(data[key],m[key])
   assert.deepEqual(data.requires,m.requires)
   assert.equal(file.size,m.size)
   assert.ok(files('assets/'+m.cover+'.webp').length)
 }
})
test('In-game captures use content-addressed JPEGs and have separate hints',()=>{
  for(const m of mods.filter(row=>row.screenshot)){
    assert.match(m.screenshot,/^[a-f0-9]{64}$/)
    const raw=files('screenshots/'+m.screenshot+'.jpg')
    assert.ok(raw.length<=512*1024)
    assert.equal(raw.readUInt16BE(0),0xffd8)
    assert.equal(createHash('sha256').update(raw).digest('hex'),m.screenshot)
  }
})
test('Only allow supported source pages and readable port credits',()=>{
 assert.equal(validCredits({}),true)
 for(const sourceUrl of ['javascript:foo','https://tldworkshop.com.example/mods/foo','http://tldworkshop.com/mods/foo','https://tldworkshop.com/mods/foo?redirect=abc'])assert.equal(validCredits({portedBy:'X',sourceUrl}),false)
 for(const portedBy of ['',null,12,' A','a\nb'])assert.equal(validCredits({portedBy}),false)
})
test('Model, unknown extension and extensionless data are kept in the submission hash',async()=>{
 const f=mock(',"assets/model/173_2.b3d":b"BB3D"+bytes([4,0,0,0,1,0,0,0]),"assets/texture.NEW":bytes([0,255,128]),"assets/raw":bytes([0,128])')
 const checked=await checkZip(f)
 assert.equal(checked.id,'test.one')
 assert.equal(checked.hash,createHash('sha256').update(new Uint8Array(await f.arrayBuffer())).digest('hex'))
})
test('Reject over-limit ZIP, invalid paths, executable contents and corrupted archives',async()=>{
 await assert.rejects(checkZip(new File(['no'],'a.zip')))
 assert.equal(MAX_ZIP,104857600)
 assert.equal(MAX_EXPANDED,268435456)
 await assert.rejects(checkZip({name:'x.zip',size:MAX_ZIP+1,arrayBuffer(){assert.fail('read oversized file')}}),/100 MB/)
 await assert.rejects(checkZip({name:'x.zip',size:MAX_ZIP,arrayBuffer(){throw Error('Reading ZIP')}}),/Reading ZIP/)
 for(const extra of [',"../out.gd":b"x"',',"a.exe":b"MZ"',',"m.dll":b"MZ"',',"asset.b3d":b"MZ"',',"assets":b"x","assets/model/173_2.b3d":b"x"',',"MAIN.gd":b"bad"',',"x.png":b"MZ"']){
   await assert.rejects(checkZip(mock(extra)))
 }
 const buf=files('files/'+mods[0].file);buf[56]^=1
 await assert.rejects(checkZip(new File([buf],'x.zip')))
})
test('Large submissions require a direct public GitHub Release ZIP with a stable path',()=>{
 assert.equal(ISSUE_LIMIT,25_000_000)
 const link='https://github.com/Road-Team/demo/releases/download/v1.2.3/hello.zip'
 assert.ok(releaseZip(link))
 assert.ok(releaseZip(link.replace('hello.zip','%E4%B8%AD%E6%96%87.ZIP')))
 const m={id:'demo.world',version:'1.2.3',author:'Tester',name:'Hello',requires:[],hash:'a'.repeat(64)}
 const draft=submissionDraft(m,'界面显示','test',link)
 assert.ok(draft.body.includes(link)&&draft.body.includes(m.hash))
 assert.ok(!draft.body.includes('拖到下一行'))
 for(const bad of [link+'?v=12',link+'#x',link+'x',link.replace('github.com','github.com.example'),link.replace('/v1.2.3/','/../'),
    link.replace('https:','http:'),link.replace('hello','a%2Fb'),link.replace('hello','xx%00xx'),link.replace('hello','test%5Cdir')]){
   assert.equal(releaseZip(bad),false)
   assert.throws(()=>submissionDraft(m,'界面显示','test',bad))
 }
})
test('Search, filtering, bookmarking, details and submission draft without network',async()=>{
 const nodes=new Map()
 const get=id=>{
    if(!nodes.has(id))nodes.set(id,{value:'',hidden:false,dataset:{},focus(){},classList:{toggle(){}},addEventListener(){},
      setAttribute(k,v){this[k]=v},removeAttribute(k){delete this[k]},showModal(){this.open=true}})
    return nodes.get(id)
 }
 let draft
 const events={}
 globalThis.document={getElementById:get,querySelectorAll:()=>[],querySelector:s=>s==='dialog[open]'?null:get(s)}
 globalThis.window={addEventListener:(k,fn)=>events[k]=fn,open:u=>{draft=new URL(u)}}
 const settings=new Map()
 globalThis.location={hash:''};globalThis.localStorage={getItem:k=>settings.get(k),setItem:(k,v)=>settings.set(k,v)}
 const big={...mods.find(m=>m.id==='road.fps'),id:'large.file',file:'large.file-1.0.0.zip',
   version:'1.0.0',issue:101,releaseTag:'mods-2',title:'Large file',size:MAX_ZIP}
 delete big.screenshot
 delete big.hotkey
 delete big.caption
 globalThis.fetch=async url=>{
   assert.equal(url,'./catalog-v2.json')
   return {ok:true,json:async()=>[...mods,big]}
 }
 await import('../docs/site.js')
 await new Promise(r=>setImmediate(r))
 assert.match(get('cards').innerHTML,/road.clock/)
 assert.match(get('cards').innerHTML,/class="no-shot"/)
 assert.doesNotMatch(get('cards').innerHTML,/assets\/desert\.webp/)
 for(const m of mods.filter(r=>r.screenshot)){
   assert.ok(get('cards').innerHTML.includes('screenshots/'+m.screenshot+'.jpg'))
 }
 assert.equal(get('cards').dataset.view,'grid')
 get('views').onclick({target:{closest:()=>({dataset:{view:'list'}})}})
 assert.equal(get('cards').dataset.view,'list')
 assert.equal(settings.get('rl-hub-view'),'list')
 assert.doesNotMatch(get('cards').innerHTML,/<b>其他<\/b>/)
 get('q').value='Runden   Alt+J';get('q').oninput()
 assert.match(get('cards').innerHTML,/road.ai-traffic/)
 assert.doesNotMatch(get('cards').innerHTML,/road.fps/)
 assert.equal(get('result').textContent,'找到 1 个 MOD')
 events.keydown({target:get('q'),key:'Escape',preventDefault(){}})
 assert.equal(get('q').value,'')
 assert.match(get('cards').innerHTML,/road.fps/)
 const direct='https://github.com/dengjunhe/RoadLoaderHub/releases/download/mods-2/large.file-1.0.0.zip'
 assert.ok(get('cards').innerHTML.includes(direct))
 location.hash='#mod/large.file';events.hashchange()
 assert.ok(get('info').innerHTML.includes(direct))
 // Inline SVG symbols and live controls must not compete for the same DOM ID.
 const html=files('index.html').toString()+get('info').innerHTML
 const ids=[...html.matchAll(/\sid="([^"]+)"/g)].map(match=>match[1])
 assert.equal(ids.length,new Set(ids).size)
 assert.match(get('info').innerHTML,/<button id="copy"/)
 assert.ok(get('info').innerHTML.includes('100.0 MiB'))
 for(const [id,author] of [['road.multitool','M-'],['road.ai-traffic','runden'],['road.attach-everything','Kuri']]){
   get('q').value=id;get('q').oninput()
   assert.ok(get('cards').innerHTML.includes('原作者：'+author))
   assert.ok(get('cards').innerHTML.includes('移植者：Dengjunhe'))
   location.hash='#mod/'+id;events.hashchange()
   const page=get('info').innerHTML
   assert.ok(page.includes('<dt>原作者</dt><dd>'+author))
   assert.ok(page.includes('<dt>移植者</dt><dd>Dengjunhe'))
   assert.ok(page.includes(mods.find(m=>m.id===id).sourceUrl))
 }
 get('q').value='runden';get('q').oninput()
 assert.match(get('cards').innerHTML,/road.ai-traffic/)
 assert.doesNotMatch(get('cards').innerHTML,/road.fps/)
 get('q').value='road.fps';get('q').oninput()
 assert.doesNotMatch(get('cards').innerHTML,/移植者/)
 assert.doesNotMatch(get('cards').innerHTML,/road.clock/)
 get('q').value='';get('q').oninput()
 get('filters').onclick({target:{closest:()=>({dataset:{group:mods.find(m=>m.id==='road.clock').category}})}})
 assert.doesNotMatch(get('cards').innerHTML,/road.fps/)
 get('cards').onclick({target:{closest:()=>({dataset:{fav:'road.clock'}})}})
 location.hash='#saved';events.hashchange();assert.match(get('cards').innerHTML,/road.clock/);assert.doesNotMatch(get('cards').innerHTML,/road.reticle/)
 location.hash='#mod/road.clock';events.hashchange();assert.ok(get('detail').open);assert.ok(get('info').innerHTML.includes(mods.find(m=>m.id==='road.clock').sha256))
 assert.equal(get('show-shot').onclick instanceof Function,true)
 get('show-shot').onclick({preventDefault(){}})
 assert.equal(get('viewer').open,true)
 assert.equal(get('original').href,'screenshots/'+mods.find(m=>m.id==='road.clock').screenshot+'.jpg')
 get('info').onclick({target:{closest:()=>({dataset:{fav:'road.clock'}})}})
 assert.doesNotMatch(get('cards').innerHTML,/road.clock/)
 assert.equal(settings.get('rl-favorites'),'[]')
 settings.set('rl-favorites','["road.clock"]')
 events.storage({key:'rl-favorites'})
 assert.match(get('cards').innerHTML,/road.clock/)
 await get('file').onchange({target:{files:[mock('')]}})
 assert.equal(get('submission').hidden,true)
 assert.match(get('validation').textContent,/MITNC/)
 await get('file').onchange({target:{files:[mock(',"LICENSE":hub.MITNC_TEXT.encode()')]}})
 assert.equal(get('submission').hidden,false)
 get('description').value='test & note';get('confirm').checked=true
 get('submission').onsubmit({preventDefault(){}})
 assert.equal(draft.origin,'https://github.com')
 assert.equal(draft.pathname,'/dengjunhe/RoadLoaderHub/issues/new')
 assert.match(draft.searchParams.get('body'),/SHA-256: [0-9a-f]{64}/)
 assert.match(draft.searchParams.get('body'),/test & note/)
 assert.match(draft.searchParams.get('body'),/MITNC-1.0/)
 assert.match(draft.searchParams.get('body'),/我有权在本仓库公开分发这些文件/)
 assert.equal(get('body').value,draft.searchParams.get('body'))
 const title=draft.searchParams.get('title')
 get('again').onclick()
 assert.equal(draft.searchParams.get('title'),title)
 assert.equal(draft.searchParams.has('body'),false)
 await get('file').onchange({target:{files:[new File([files('files/'+mods[0].file)],'sample.zip')]}})
 assert.equal(get('submission').hidden,true)
})
