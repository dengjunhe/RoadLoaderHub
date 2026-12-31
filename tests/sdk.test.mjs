import {test} from 'node:test'
import assert from 'node:assert/strict'
import {readFileSync} from 'node:fs'
import {checkZip} from '../docs/check.js'
import '../docs/develop/kit.js'

const {templates,create,zip}=globalThis.RoadSDK
const first=templates[0]
const starter=(t=first)=>({id:'demo.'+t.key,author:'Dengjunhe',year:2026,name:t.name,version:'1.0.0',code:t.code})
const upload=files=>checkZip(new File([zip(files)],'test.zip'),{requireLicense:true})
const read=name=>readFileSync(new URL('../'+name,import.meta.url))

test('Each template produces the published three-file sample, accepted by Hub preflight',async()=>{
  assert.deepEqual(templates.map(t=>t.key),['hello','position','fpslink'])
  for(const t of templates){
    const input=starter(t), files=create(t,input)
    assert.deepEqual(Object.keys(files),['mod.json','main.gd','LICENSE'])
    assert.match(files['main.gd'],/has_meta\("road_api"\)/)
    for(const [name,data] of Object.entries(files))
      assert.deepEqual(Buffer.from(data),read('examples/'+input.id+'/'+name))
    assert.deepEqual(Buffer.from(zip(files)),read('docs/develop/samples/'+input.id+'.zip'))
    const m=await upload(files)
    assert.equal(m.apiVersion,1)
    assert.equal(m.id,input.id)
    assert.deepEqual(m.requires,t.key==='fpslink'?['road.fps']:[])
    assert.equal(m.author,input.author)
  }
})

test('Custom Chinese script and manifest survive a reproducible UTF-8 round trip',async()=>{
  const edit={...starter(),id:'luna.hello',name:'山路问好',version:'1.0.1',author:'山路工作室',
    code:'\ufeff'+first.code.replace('旅途愉快','公路再见').replaceAll('\n','\r\n')}
  const files=create(first,edit)
  assert.ok(files.LICENSE.includes('Copyright (c) 2026 山路工作室'))
  assert.ok(create(first,{...edit,year:undefined}).LICENSE.includes('Copyright (c) '+new Date().getFullYear()+' 山路工作室'))
  assert.equal(files['main.gd'],first.code.replace('旅途愉快','公路再见'))
  assert.deepEqual(zip(files),zip(create(first,edit)))
  assert.match(first.code,/旅途愉快/)
  const meta=await upload(files)
  for(const key of ['id','name','author','version'])assert.equal(meta[key],edit[key])
})

test('Invalid or reserved input is caught before export',()=>{
  const invalid={id:['','road.tool','../bad','A.hello','con','nul.app','foo..bar','a'.repeat(65)],
    name:[' 缺少名称','\u200b','x'.repeat(61)],author:['','abc\nX','a'.repeat(49)],
    version:['1.2','01.1.0','1.0.1000000','v1.2.3'],code:['','  ','a\0b','啊'.repeat(90000)]}
  for(const [key,values] of Object.entries(invalid))
    for(const v of values)assert.throws(()=>create(first,{...starter(),[key]:v}))
  assert.throws(()=>create({},starter()))
})

test('Legacy ZIPs still pass and unknown API declarations fail before submission',async()=>{
  const files=create(first,starter())
  const m=JSON.parse(files['mod.json'])
  delete m.apiVersion
  files['mod.json']=JSON.stringify(m)
  assert.equal((await upload(files)).apiVersion,undefined)
  for(const apiVersion of [0,2,1.5,true,false,null,'1',[1],{}]){
    files['mod.json']=JSON.stringify({...m,apiVersion})
    await assert.rejects(upload(files),/apiVersion/)
  }
})
