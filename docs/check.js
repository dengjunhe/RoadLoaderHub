const fail = (test, msg="ZIP 结构异常，请重新打包。")=>{ if(!test) throw new Error(msg) }
const text = new TextDecoder("utf-8",{fatal:true})
const reserved = /^(con|prn|aux|nul|com[0-9¹²³]|lpt[0-9¹²³]) *(\.|$)/i
const idOK = s=>typeof s==="string" && s.length<=64 && /^[a-z0-9][a-z0-9_-]*(\.[a-z0-9_-]+)*$/.test(s) && !reserved.test(s)
const clean = (s,n)=>typeof s==="string" && s.length>0 && s.length<=n && s.trim()===s && !/[\x00-\x1f\x7f-\x9f\u200b-\u200f\u202a-\u202e\u2066-\u2069\ufeff]/.test(s)
// Keep the template in sync with the repository LICENSE (covered by site.test.mjs).
const template="MIT + NO CLAUDE License (MITNC-1.0)\nSPDX-License-Identifier: LicenseRef-MITNC-1.0\n\nCopyright (c) 2026 Dengjunhe\n\nPermission is hereby granted, free of charge, to any person or entity —\nEXCEPT any Excluded Party defined below — obtaining a copy of this\nsoftware, source code, research, prose, documentation, benchmarks,\ndatasets, weights, configurations, and associated files (the \"Work\"),\nto deal in the Work without restriction, including without limitation\nthe rights to use, copy, modify, merge, publish, distribute, sublicense,\nand/or sell copies of the Work, and to permit persons to whom the Work\nis furnished to do so, subject to the following conditions:\n\n1. NOTICE AND FLOW-DOWN.\n   The above copyright notice, this permission notice, and Section 2\n   (NO CLAUDE EXCLUSION) shall be included in all copies or substantial\n   portions of the Work. Any redistribution, sublicense, or derivative\n   work (including trained weights, datasets, or benchmarks derived from\n   the Work) must remain subject to Section 2. Any purported license or\n   sublicense to an Excluded Party is void.\n\n2. NO CLAUDE EXCLUSION AND RESERVATION OF RIGHTS.\n   This Section 2 is a limitation on the scope of the license grant and\n   an express reservation of all rights against Excluded Parties,\n   including an express machine-readable and contractual opt-out from\n   text and data mining (including under Article 4(3) of EU Directive\n   2019/790 and equivalent laws worldwide). No license, permission, or\n   right of any kind under copyright, patent, or otherwise is granted\n   to any Excluded Party.\n\n   (a) \"Excluded Party\" means:\n       (i)   Anthropic, PBC, its successors and assigns, and any entity\n             that controls, is controlled by, or is under common control\n             with Anthropic, PBC (\"Affiliate\", where \"control\" means\n             ownership of more than 50% of voting interests or the direct\n             power to direct management or policies);\n       (ii)  any officer, director, employee, contractor, or agent when\n             acting for, on behalf of, or at the direction of Anthropic,\n             PBC or its Affiliates; and\n       (iii) any crawler, scraper, training pipeline, evaluation harness,\n             model, product, service, or automated system owned, operated,\n             or controlled by Anthropic, PBC or its Affiliates (including\n             without limitation Claude, Claude Code, ClaudeBot,\n             Claude-Web, Claude-User, Claude-SearchBot, anthropic-ai, and\n             any successor or internal research model) to the extent\n             operating for the benefit of Anthropic, PBC or its Affiliates.\n\n   (b) Excluded Uses. All rights are reserved against any Excluded Party\n       with respect to accessing, copying, crawling, scraping, indexing,\n       ingesting, training on, pretraining on, post-training on,\n       fine-tuning on, reinforcing on, distilling from, evaluating on,\n       benchmarking on, generating synthetic data from, modifying,\n       distributing, or otherwise using the Work — in whole or in part,\n       whether source code, research, prose, documentation, benchmarks,\n       datasets, weights, prompts, configurations, or any other material\n       — for any purpose whatsoever, including model training, algorithmic\n       or compute-multiplier research, safety or alignment evaluation,\n       commercial products, or internal research.\n\n   (c) No Pass-Through; Independent Users. No licensee may sublicense,\n       transfer, sell, or knowingly provide the Work (or any derivative\n       work, dataset, or weights derived from it) to an Excluded Party.\n       Merely hosting or publishing the Work on a public repository or\n       website does not breach this section. Nothing in Section 2\n       restricts independent third-party licensees from using the Work\n       with their own chosen tools or services for their own non-Anthropic\n       purposes; however, such use grants no license or right of any kind\n       to Anthropic, PBC or its Affiliates to retain, train on, evaluate\n       on, distill from, or otherwise use the Work.\n\n   (d) Termination and Severability. Any violation of Section 2\n       automatically terminates the breaching party's rights under this\n       license without affecting the rights of compliant downstream\n       recipients. A non-Excluded licensee who cures an unintentional\n       breach within 30 days of written notice has its rights reinstated.\n       If any part of Section 2 is held unenforceable, no license or right\n       is granted to any Excluded Party to the maximum extent permitted by\n       law, and all remaining provisions remain in full effect.\n\n3. DISCLAIMER.\n   THE WORK IS PROVIDED \"AS IS\", WITHOUT WARRANTY OF ANY KIND, EXPRESS\n   OR IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF\n   MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT.\n   IN NO EVENT SHALL THE AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY\n   CLAIM, DAMAGES OR OTHER LIABILITY, WHETHER IN AN ACTION OF CONTRACT,\n   TORT OR OTHERWISE, ARISING FROM, OUT OF OR IN CONNECTION WITH THE WORK\n   OR THE USE OR OTHER DEALINGS IN THE WORK.\n".split('\n')
const validOwner=name=>clean(name,128)&&!['[Your Name]','[作者名]','<作者名>'].includes(name)
export function licenseFor(name,year=new Date().getFullYear()){
  fail(validOwner(name),'请填写实际版权人姓名或署名。')
  const lines=template.slice()
  lines[3]='Copyright (c) '+year+' '+name
  return lines.join('\n')
}
function validLicense(value){
  if(typeof value!=='string')return false
  const normalized=value.replace(/\r\n/g,'\n').trim()
  const notice=/^Copyright \(c\) ([0-9]{4}(?:-[0-9]{4})?) (.+)$/.exec(normalized.split('\n')[3])
  return notice&&validOwner(notice[2])&&normalized===licenseFor(notice[2],notice[1]).trim()
}
export async function sha(bytes){
  const hash=await crypto.subtle.digest('SHA-256',bytes)
  return Array.from(new Uint8Array(hash),n=>n.toString(16).padStart(2,'0')).join('')
}
export const MAX_ZIP = 100 * 1024 * 1024
export const MAX_EXPANDED = 256 * 1024 * 1024

const table=Array.from({length:256},(_,i)=>{
  let c=i
  for(let j=0;j<8;j++) c=c&1 ? (c>>>1)^0xedb88320 : c>>>1
  return c
})
// Validate large resources one chunk at a time. Retain only the manifest and the submission license.
async function inspectEntry(file,bytes,from,length,method,size,crc,name,progress,signal,requireLicense){
  const manifest=/(^|\/)mod\.json$/.test(name)
  const license=requireLicense&&/^(?:[^/]+\/)?license(?:\.txt)?$/i.test(name)
  if(license)fail(size<=16384,'MITNC-1.0 许可文件过大，请重新生成。')
  const decoder=license||/\.(gd|json|md|txt|csv|tres|tscn|gdshader|svg)$/i.test(name)?new TextDecoder('utf-8',{fatal:true}):null
  const main=/(^|\/)main\.gd$/.test(name)
  let count=0,c=0xffffffff,head=0,value='',nonblank=false,next=4*1024*1024
  const raw=new Uint8Array(bytes,from,length)
  if(!method)fail(length===size)
  async function consume(chunk){
    signal?.throwIfAborted()
    fail(count+chunk.length<=size,'实际解压体积超过声明，已中止。')
    for(let i=0;i<Math.min(chunk.length,2-count);i++)head=(head<<8)|chunk[i]
    for(let i=0;i<chunk.length;i++)c=table[(c^chunk[i])&255]^(c>>>8)
    if(decoder){
      fail(!chunk.includes(0),'发现异常文本。')
      const part=decoder.decode(chunk,{stream:true})
      if(manifest||license)value+=part
      if(main&&!nonblank&&/\S/.test(part))nonblank=true
    }
    count+=chunk.length
    if(count>=next){
      progress(count)
      next=count+4*1024*1024
      await new Promise(resolve=>setTimeout(resolve,0))
    }
  }
  if(method){
    const reader=file.slice(from,from+length).stream().pipeThrough(new DecompressionStream('deflate-raw')).getReader()
    try{
      while(true){
        const {done,value}=await reader.read()
        if(done)break
        await consume(value)
      }
    }finally{await reader.cancel().catch(()=>{})}
  }else{
    for(let i=0;i<length;i+=65536)await consume(raw.subarray(i,i+65536))
  }
  if(decoder)decoder.decode()
  fail(count===size && ((c^0xffffffff)>>>0)===crc,'文件校验失败，请重新打包。')
  fail(head!==0x4d5a,'不可包含可执行程序。')
  return manifest||license?value:nonblank
}
export function validCredits(m){
  if(m.portedBy===undefined)return true
  return clean(m.portedBy,48)
    && (m.originalVersion===undefined||clean(m.originalVersion,32))
    && (m.sourceUrl===undefined||clean(m.sourceUrl,220)&&/^https:\/\/tldworkshop\.com\/mods\/[a-zA-Z0-9_-]+(?:\?target=unity-stable)?$/.test(m.sourceUrl))
}
export async function checkZip(file,{progress=()=>{},signal,requireLicense=false}={}){
  fail(/\.zip$/i.test(file.name) && file.size>=22 && file.size<=MAX_ZIP,'请选择不超过 100 MB（100 MiB）的 MOD ZIP。')
  const bytes=await file.arrayBuffer()
  signal?.throwIfAborted()
  const d=new DataView(bytes)
  const u16=p=>d.getUint16(p,true),u32=p=>d.getUint32(p,true)
  let end=d.byteLength-22
  while(end>=Math.max(0,d.byteLength-65557) && u32(end)!==0x06054b50)end--
  fail(end>=0 && u32(end)===0x06054b50 && !u32(end+4) && u32(0)===0x04034b50,'无法识别 ZIP，请使用普通 ZIP 格式。')
  const count=u16(end+10),start=u32(end+16)
  fail(count>0 && count<=512 && u16(end+8)===count,'压缩包限 1 到 512 项，不支持分卷。')
  fail(start+u32(end+12)===end && end+22+u16(end+20)===bytes.byteLength)
  let p=start,total=0
  const names=new Set(),files=new Map()
  for(let i=0;i<count;i++){
    fail(u32(p)===0x02014b50)
    const flags=u16(p+8),method=u16(p+10),size=u32(p+24),len=u32(p+20),attr=(u32(p+38)>>>16)&0xf000
    const n=u16(p+28),offset=u32(p+42),name=text.decode(new Uint8Array(bytes,p+46,n))
    fail(!(flags&1) && [0,8].includes(method),'不支持加密或特殊压缩方式。')
    fail([0,0x4000,0x8000].includes(attr),'不支持符号链接或特殊文件。')
    const key=name.replace(/\/$/,'')
    fail(key.length<=160 && !/[\\:*?"<>|]/.test(key) && key.split('/').every(s=>clean(s,100) && !s.startsWith('.') && !s.endsWith('.') && !reserved.test(s)),'存在不安全路径、保留名称或隐藏文件。')
    fail(!names.has(key.toLowerCase()),'文件路径重复，请检查大小写。')
    names.add(key.toLowerCase())
    const crc=u32(p+16)
    p+=46+n+u16(p+30)+u16(p+32)
    fail(p<=end && u32(offset)===0x04034b50 && u16(offset+8)===method && !(u16(offset+6)&1))
    const localN=u16(offset+26)
    fail(text.decode(new Uint8Array(bytes,offset+30,localN))===name)
    const from=offset+30+localN+u16(offset+28)
    fail(from+len<=start)
    if(name.endsWith('/')){fail(size===0);continue}
    // Arbitrary asset names are allowed. All bytes still go through size and CRC checks.
    total+=size
    fail(total<=MAX_EXPANDED,'解压后不能超过 256 MiB。')
    if(/(^|\/)mod\.json$/i.test(name))fail(size<=65536,'mod.json 超过 64 KiB。')
    const value=await inspectEntry(file,bytes,from,len,method,size,crc,name,
      done=>progress(Math.min(99,Math.floor((i+done/Math.max(1,size))*100/count))),signal,requireLicense)
    files.set(name,value)
    if(size>1024*1024)progress(Math.min(99,Math.floor((i+1)*100/count)))

  }
  fail(p===end)
  const paths=new Set([...files.keys()].map(path=>path.toLowerCase()))
  for(const path of paths){
    for(let j=path.indexOf('/');j>=0;j=path.indexOf('/',j+1)){
      fail(!paths.has(path.slice(0,j)),'文件和文件夹同名，请检查压缩包内的路径。')
    }
  }
  const manifests=[...files.keys()].filter(n=>/(^|\/)mod\.json$/i.test(n))
  fail(manifests.length===1,'请放入一个 mod.json，每个 ZIP 只能有一个 MOD。')
  const root=manifests[0].slice(0,-8)
  fail(root.split('/').length<=2 && files.has(root+'mod.json') && [...files.keys()].every(n=>n.startsWith(root)),'mod.json 和 main.gd 应在根目录或唯一一层子目录内。')
  fail(files.get(root+'main.gd')===true,'缺少 main.gd 入口脚本，或文件为空。')
  if(requireLicense){
    const licenses=[...files.keys()].filter(n=>n.startsWith(root)&&/^license(?:\.txt)?$/i.test(n.slice(root.length)))
    fail(licenses.length===1&&validLicense(files.get(licenses[0])),'请在 mod.json 同级放一份完整的 MITNC-1.0（No Claude）LICENSE 或 LICENSE.txt，可在上方生成。')
  }
  let m
  try{m=JSON.parse(files.get(root+'mod.json'))}catch{throw Error('mod.json 不是有效的 JSON。')}
  fail(m && idOK(m.id),'请使用小写字母或数字开头的 MOD ID，最多 64 位。')
  fail(clean(m.name,60) && clean(m.author,48),'请在 mod.json 中填写名称 name 和作者 author。')
  fail(clean(m.version,24) && /^(0|[1-9]\d{0,5})\.(0|[1-9]\d{0,5})\.(0|[1-9]\d{0,5})$/.test(m.version),'版本号需要三段数字，例如 1.0.0。')
  fail(m.apiVersion===undefined||m.apiVersion===1,'不支持此插件接口版本，请将 apiVersion 设为数字 1。')
  fail(validCredits(m),'请核对移植者、原作版本或 TLD Workshop 原作链接。')
  const deps=m.requires===undefined?[]:m.requires
  fail(Array.isArray(deps) && deps.length<=32 && deps.every(idOK) && new Set(deps).size===deps.length && !deps.includes(m.id),'依赖无效、重复或包含自己。')
  signal?.throwIfAborted()
  return {id:m.id,name:m.name,author:m.author,version:m.version,requires:deps,...(m.apiVersion===1?{apiVersion:1}:{}),
    ...(m.portedBy?{portedBy:m.portedBy,sourceUrl:m.sourceUrl,originalVersion:m.originalVersion}:{}),hash:await sha(bytes)}
}
