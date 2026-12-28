import {test} from 'node:test'
import assert from 'node:assert/strict'
import {readFileSync} from 'node:fs'
import {execFileSync} from 'node:child_process'
import {checkZip} from '../docs/check.js'
const files=name=>readFileSync(new URL('../docs/'+name,import.meta.url))
const mods=JSON.parse(files('catalog.json'))
const mock=extra=>new File([execFileSync(process.platform==='win32'?'python':'python3',['-c',
  'import sys;sys.path.insert(0,"tools");import hub,json;sys.stdout.buffer.write(hub.archive({"main.gd":b"extends Node","mod.json":json.dumps(dict(id="test.one",version="1.0.0",name="Test",author="Player")).encode()'+extra+'}))'])],'test.zip')
test('Catalog, hashes and archive compatibility',async()=>{
 for(const m of mods){
   const file=new File([files('files/'+m.file)],m.file)
   const data=await checkZip(file)
   assert.equal(data.hash,m.sha256)
   assert.equal(data.id,m.id)
   assert.equal(data.version,m.version)
   assert.deepEqual(data.requires,m.requires)
   assert.equal(file.size,m.size)
   assert.ok(files('assets/'+m.cover+'.webp').length)
 }
})
test('Reject over-limit ZIP, invalid paths, binary files and corrupted archives',async()=>{
 await assert.rejects(checkZip(new File(['no'],'a.zip')))
 await assert.rejects(checkZip(new File([new Uint8Array(8388609)],'a.zip')))
 for(const extra of [',"../out.gd":b"x"',',"a.exe":b"x"',',"m.dll":b"x"',',"MAIN.gd":b"bad"',',"x.png":b"MZ"']){
   await assert.rejects(checkZip(mock(extra)))
 }
 const buf=files('files/'+mods[0].file);buf[56]^=1
 await assert.rejects(checkZip(new File([buf],'x.zip')))
})
test('Search, filtering, bookmarking, details and submission draft without network',async()=>{
 const nodes=new Map()
 const get=id=>{
    if(!nodes.has(id))nodes.set(id,{value:'',hidden:false,focus(){},classList:{toggle(){}},addEventListener(){},showModal(){this.open=true}})
    return nodes.get(id)
 }
 let draft
 const events={}
 globalThis.document={getElementById:get,querySelectorAll:()=>[],querySelector:get}
 globalThis.window={addEventListener:(k,fn)=>events[k]=fn,open:u=>{draft=new URL(u)}}
 globalThis.location={hash:''};globalThis.localStorage={getItem(){},setItem(){}}
 globalThis.fetch=async()=>({ok:true,json:async()=>mods})
 await import('../docs/site.js')
 await new Promise(r=>setImmediate(r))
 assert.match(get('cards').innerHTML,/road.clock/)
 get('q').value='road.fps';get('q').oninput()
 assert.doesNotMatch(get('cards').innerHTML,/road.clock/)
 get('q').value='';get('q').oninput()
 get('filters').onclick({target:{closest:()=>({dataset:{group:mods[1].category}})}})
 assert.doesNotMatch(get('cards').innerHTML,/road.fps/)
 get('cards').onclick({target:{closest:()=>({dataset:{fav:'road.clock'}})}})
 location.hash='#saved';events.hashchange();assert.match(get('cards').innerHTML,/road.clock/);assert.doesNotMatch(get('cards').innerHTML,/road.reticle/)
 location.hash='#mod/road.clock';events.hashchange();assert.ok(get('detail').open);assert.ok(get('info').innerHTML.includes(mods[1].sha256))
 await get('file').onchange({target:{files:[mock('')]}})
 assert.equal(get('submission').hidden,false)
 get('description').value='test & note';get('confirm').checked=true
 get('submission').onsubmit({preventDefault(){}})
 assert.equal(draft.origin,'https://github.com')
 assert.equal(draft.pathname,'/dengjunhe/RoadLoaderHub/issues/new')
 assert.match(draft.searchParams.get('body'),/SHA-256: [0-9a-f]{64}/)
 assert.match(draft.searchParams.get('body'),/test & note/)
 assert.match(draft.searchParams.get('body'),/我有权在本仓库公开分发这些文件/)
 assert.equal(get('body').value,draft.searchParams.get('body'))
 const title=draft.searchParams.get('title')
 get('again').onclick()
 assert.equal(draft.searchParams.get('title'),title)
 assert.equal(draft.searchParams.has('body'),false)
 await get('file').onchange({target:{files:[new File([files('files/'+mods[0].file)],'sample.zip')]}})
 assert.equal(get('submission').hidden,true)
})
