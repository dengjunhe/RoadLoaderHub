// Keep the visible examples, the pre-built ZIPs and the browser generator in sync.
import {readFileSync,writeFileSync,mkdirSync} from 'node:fs'
import {fileURLToPath} from 'node:url'
import {resolve} from 'node:path'
import {deepStrictEqual} from 'node:assert'
import '../docs/develop/kit.js'
const root=fileURLToPath(new URL('..',import.meta.url))
const {templates,create,zip}=globalThis.RoadSDK
for(const t of templates){
  const id='demo.'+t.key
  const files=create(t,{id,author:'Dengjunhe',year:2026,name:t.name,version:'1.0.0',code:t.code})
  const output={...Object.fromEntries(Object.entries(files).map(([k,v])=>['examples/'+id+'/'+k,Buffer.from(v)])),
    ['docs/develop/samples/'+id+'.zip']:Buffer.from(zip(files))}
  for(const [name,bytes] of Object.entries(output)){
    const path=resolve(root,name)
    if(process.argv.includes('--write')){
      mkdirSync(resolve(path,'..'),{recursive:true})
      writeFileSync(path,bytes)
    }
    deepStrictEqual(readFileSync(path),bytes,name)
  }
  console.log(id,'OK')
}
